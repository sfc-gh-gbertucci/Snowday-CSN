-- ============================================================================
-- HOL 1 - "Um prompt, um AI Dashboard" | SOLUCAO
-- Use se o CoCo gerar algo diferente ou se quiser pular um passo.
-- ============================================================================
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE CSN_WH;
USE DATABASE CSN_HOL;

-- ----------------------------------------------------------------------------
-- Passo 2 - Explorar os dados
-- ----------------------------------------------------------------------------
SELECT TABLE_SCHEMA, TABLE_NAME, ROW_COUNT, COMMENT
FROM CSN_HOL.INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA IN ('RAW_MES', 'RAW_SAP', 'ARQUIVOS')
ORDER BY 1, 2;

-- ----------------------------------------------------------------------------
-- Passo 2 (parte 2) - Pipeline com Tasks: bronze -> prata -> ouro (SCD tipo 2)
-- ----------------------------------------------------------------------------
-- BRONZE: dado como chega, com sujeira
CREATE OR REPLACE TABLE CSN_HOL.RAW_MES.STATUS_EQUIPAMENTO_RAW (
    EQUIPAMENTO_ID VARCHAR COMMENT 'Codigo do equipamento como veio da fonte (pode ter espacos e variacao de caixa).',
    STATUS         VARCHAR COMMENT 'Status operacional informado pela area (texto livre, sem padrao).',
    RESPONSAVEL    VARCHAR COMMENT 'Responsavel pelo equipamento no turno (texto livre).',
    DATA_CARGA     TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP() COMMENT 'Momento em que a linha chegou ao Snowflake.'
) COMMENT = 'BRONZE: status dos equipamentos exatamente como chegam, com sujeira. Pratica do HOL 1.';

-- PRATA: ultimo status valido por equipamento, ja limpo
CREATE OR REPLACE TABLE CSN_HOL.PRATA.STATUS_EQUIPAMENTO (
    EQUIPAMENTO_ID VARCHAR COMMENT 'Codigo do equipamento, em maiusculas e sem espacos.',
    STATUS         VARCHAR COMMENT 'Status padronizado: OPERANDO, EM MANUTENCAO ou PARADO.',
    RESPONSAVEL    VARCHAR COMMENT 'Responsavel com nome padronizado (iniciais maiusculas).',
    DATA_CARGA     TIMESTAMP_NTZ COMMENT 'Momento em que a linha chegou ao Snowflake (bronze).'
) COMMENT = 'PRATA: ultimo status valido por equipamento, ja limpo e sem duplicidade.';

-- OURO: historico completo (SCD tipo 2)
CREATE OR REPLACE TABLE CSN_HOL.OURO.DIM_STATUS_EQUIPAMENTO (
    EQUIPAMENTO_ID VARCHAR COMMENT 'Codigo do equipamento.',
    STATUS         VARCHAR COMMENT 'Status naquela versao.',
    RESPONSAVEL    VARCHAR COMMENT 'Responsavel naquela versao.',
    VALID_FROM     TIMESTAMP_NTZ COMMENT 'Inicio da validade desta versao.',
    VALID_TO       TIMESTAMP_NTZ COMMENT 'Fim da validade desta versao. Nulo na versao atual.',
    IS_CURRENT     BOOLEAN COMMENT 'TRUE somente na versao vigente do equipamento.'
) COMMENT = 'OURO: historico completo de status por equipamento (SCD tipo 2). Cada mudanca gera uma nova linha.';

-- Task 1 (raiz): bronze -> prata (limpeza e deduplicacao)
CREATE OR REPLACE TASK CSN_HOL.PRATA.T_BRONZE_PARA_PRATA
  WAREHOUSE = CSN_WH
  SCHEDULE = '1440 MINUTE'
  COMMENT = 'Limpa o status dos equipamentos: padroniza texto, remove nulos e duplicados e mantem o ultimo registro de cada equipamento.'
AS
  INSERT OVERWRITE INTO CSN_HOL.PRATA.STATUS_EQUIPAMENTO
  SELECT UPPER(TRIM(EQUIPAMENTO_ID)), UPPER(TRIM(STATUS)), INITCAP(TRIM(RESPONSAVEL)), DATA_CARGA
  FROM CSN_HOL.RAW_MES.STATUS_EQUIPAMENTO_RAW
  WHERE EQUIPAMENTO_ID IS NOT NULL AND TRIM(EQUIPAMENTO_ID) <> ''
  QUALIFY ROW_NUMBER() OVER (PARTITION BY UPPER(TRIM(EQUIPAMENTO_ID)) ORDER BY DATA_CARGA DESC) = 1;

-- Task 2 (filha): prata -> ouro (SCD tipo 2)
CREATE OR REPLACE TASK CSN_HOL.PRATA.T_PRATA_PARA_OURO
  WAREHOUSE = CSN_WH
  COMMENT = 'SCD tipo 2: fecha a versao antiga quando o status ou o responsavel muda e abre uma nova versao.'
  AFTER CSN_HOL.PRATA.T_BRONZE_PARA_PRATA
AS
EXECUTE IMMEDIATE $$
BEGIN
  UPDATE CSN_HOL.OURO.DIM_STATUS_EQUIPAMENTO G
     SET VALID_TO = CURRENT_TIMESTAMP(), IS_CURRENT = FALSE
    FROM CSN_HOL.PRATA.STATUS_EQUIPAMENTO S
   WHERE G.EQUIPAMENTO_ID = S.EQUIPAMENTO_ID AND G.IS_CURRENT
     AND (G.STATUS <> S.STATUS OR G.RESPONSAVEL <> S.RESPONSAVEL);

  INSERT INTO CSN_HOL.OURO.DIM_STATUS_EQUIPAMENTO
  SELECT S.EQUIPAMENTO_ID, S.STATUS, S.RESPONSAVEL, CURRENT_TIMESTAMP(), NULL, TRUE
    FROM CSN_HOL.PRATA.STATUS_EQUIPAMENTO S
   WHERE NOT EXISTS (SELECT 1 FROM CSN_HOL.OURO.DIM_STATUS_EQUIPAMENTO G
                      WHERE G.EQUIPAMENTO_ID = S.EQUIPAMENTO_ID AND G.IS_CURRENT);
END;
$$;

-- A filha precisa estar ativa para o grafo rodar (a raiz pode ficar suspensa)
ALTER TASK CSN_HOL.PRATA.T_PRATA_PARA_OURO RESUME;

INSERT INTO CSN_HOL.RAW_MES.STATUS_EQUIPAMENTO_RAW (EQUIPAMENTO_ID, STATUS, RESPONSAVEL) VALUES
 (' ltq-02 ', 'Operando ', 'ana souza'),
 ('LTQ-02',   'Operando',  'Ana Souza'),
 ('lc-02',    'operando',  'CARLOS LIMA'),
 (NULL,       'operando',  'Mariana Rocha'),
 ('CV-01',    'OPERANDO ', 'mariana rocha'),
 ('GALV-01',  'em manutencao', 'Carlos Lima');

EXECUTE TASK CSN_HOL.PRATA.T_BRONZE_PARA_PRATA AWAIT;

SELECT * FROM CSN_HOL.RAW_MES.STATUS_EQUIPAMENTO_RAW;      -- 6 linhas sujas
SELECT * FROM CSN_HOL.PRATA.STATUS_EQUIPAMENTO;            -- 4 equipamentos limpos
SELECT * FROM CSN_HOL.OURO.DIM_STATUS_EQUIPAMENTO;         -- 4 versoes, todas vigentes

INSERT INTO CSN_HOL.RAW_MES.STATUS_EQUIPAMENTO_RAW (EQUIPAMENTO_ID, STATUS, RESPONSAVEL) VALUES
 ('LTQ-02',  'Em manutencao', 'Carlos Lima'),
 ('galv-01', ' operando',     'Carlos Lima'),
 ('CV-01',   'Operando',      'Mariana Rocha'),
 ('SINT-04', 'Operando',      'Ana Souza');

EXECUTE TASK CSN_HOL.PRATA.T_BRONZE_PARA_PRATA AWAIT;

SELECT EQUIPAMENTO_ID, STATUS, RESPONSAVEL, VALID_FROM, VALID_TO, IS_CURRENT
FROM CSN_HOL.OURO.DIM_STATUS_EQUIPAMENTO
ORDER BY EQUIPAMENTO_ID, VALID_FROM;                       -- 7 linhas: LTQ-02 e GALV-01 com 2 versoes

-- ----------------------------------------------------------------------------
-- Passo 3 - OEE centralizado (view na camada OURO)
-- OEE = Disponibilidade x Performance x Qualidade
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW CSN_HOL.OURO.VW_OEE (
    EQUIPAMENTO_ID       COMMENT 'Codigo do equipamento no MES (ex.: LTQ-02).',
    NOME_EQUIPAMENTO     COMMENT 'Nome descritivo do equipamento.',
    AREA                 COMMENT 'Area da usina (Reducao, Aciaria, Laminacao a Quente, Laminacao a Frio, Galvanizacao).',
    DATA_PRODUCAO        COMMENT 'Dia de producao.',
    MES                  COMMENT 'Primeiro dia do mes de producao.',
    TURNO                COMMENT 'Turno (A, B ou C).',
    TEMPO_PLANEJADO_MIN  COMMENT 'Minutos planejados para produzir no turno.',
    TEMPO_PARADO_MIN     COMMENT 'Minutos de paradas nao programadas.',
    TEMPO_OPERANDO_MIN   COMMENT 'Minutos efetivamente operando (planejado - parado).',
    TONELADAS_PRODUZIDAS COMMENT 'Toneladas totais produzidas (boas + refugo).',
    TONELADAS_BOAS       COMMENT 'Toneladas dentro da especificacao.',
    TONELADAS_TEORICAS   COMMENT 'Toneladas que seriam produzidas na capacidade nominal durante o tempo operando.',
    DISPONIBILIDADE      COMMENT 'Tempo operando / tempo planejado (0 a 1).',
    PERFORMANCE          COMMENT 'Toneladas produzidas / toneladas teoricas na capacidade nominal (0 a 1).',
    QUALIDADE            COMMENT 'Toneladas boas / toneladas produzidas (0 a 1).',
    OEE                  COMMENT 'Overall Equipment Effectiveness = Disponibilidade x Performance x Qualidade (0 a 1).'
)
COMMENT = 'OEE por equipamento, dia e turno, calculado a partir dos apontamentos do MES. Fonte unica do indicador para toda a usina.'
AS
SELECT
    A.EQUIPAMENTO_ID, E.NOME_EQUIPAMENTO, E.AREA, A.DATA_PRODUCAO,
    DATE_TRUNC('MONTH', A.DATA_PRODUCAO)                          AS MES,
    A.TURNO, A.TEMPO_PLANEJADO_MIN, A.TEMPO_PARADO_MIN,
    A.TEMPO_PLANEJADO_MIN - A.TEMPO_PARADO_MIN                    AS TEMPO_OPERANDO_MIN,
    A.TONELADAS_PRODUZIDAS,
    A.TONELADAS_PRODUZIDAS - A.TONELADAS_REFUGO                   AS TONELADAS_BOAS,
    (A.TEMPO_PLANEJADO_MIN - A.TEMPO_PARADO_MIN) / 60 * E.CAPACIDADE_NOMINAL_T_H AS TONELADAS_TEORICAS,
    (A.TEMPO_PLANEJADO_MIN - A.TEMPO_PARADO_MIN) / NULLIF(A.TEMPO_PLANEJADO_MIN, 0) AS DISPONIBILIDADE,
    A.TONELADAS_PRODUZIDAS / NULLIF(TONELADAS_TEORICAS, 0)        AS PERFORMANCE,
    TONELADAS_BOAS / NULLIF(A.TONELADAS_PRODUZIDAS, 0)            AS QUALIDADE,
    DISPONIBILIDADE * PERFORMANCE * QUALIDADE                     AS OEE
FROM CSN_HOL.RAW_MES.APONTAMENTOS_PRODUCAO A
JOIN CSN_HOL.RAW_MES.EQUIPAMENTOS E USING (EQUIPAMENTO_ID);

-- ----------------------------------------------------------------------------
-- Passo 4 - Tiles do AI Dashboard (Projects > Dashboards > + Dashboard)
-- ----------------------------------------------------------------------------

-- Tile 1 | Scorecard: OEE da usina no ultimo mes x mes anterior
SELECT
    ROUND(AVG(IFF(MES = '2026-11-01', OEE, NULL)) * 100, 1) AS "OEE nov/26 %",
    ROUND(AVG(IFF(MES = '2026-10-01', OEE, NULL)) * 100, 1) AS "OEE out/26 %",
    ROUND(AVG(IFF(MES = '2026-11-01', DISPONIBILIDADE, NULL)) * 100, 1) AS "Disponibilidade nov/26 %"
FROM CSN_HOL.OURO.VW_OEE;

-- Tile 2 | Linha: OEE mensal por area (X = MES, Y = OEE_PCT, Series = AREA)
SELECT MES, AREA, ROUND(AVG(OEE) * 100, 1) AS OEE_PCT
FROM CSN_HOL.OURO.VW_OEE
GROUP BY ALL ORDER BY MES, AREA;

-- Tile 3 | Barra: ranking de OEE por equipamento no ultimo mes
SELECT EQUIPAMENTO_ID,
       ROUND(AVG(DISPONIBILIDADE) * 100, 1) AS DISPONIBILIDADE_PCT,
       ROUND(AVG(PERFORMANCE) * 100, 1)     AS PERFORMANCE_PCT,
       ROUND(AVG(QUALIDADE) * 100, 1)       AS QUALIDADE_PCT,
       ROUND(AVG(OEE) * 100, 1)             AS OEE_PCT
FROM CSN_HOL.OURO.VW_OEE
WHERE MES = '2026-11-01'
GROUP BY 1 ORDER BY OEE_PCT;

-- Tile 4 | Barra: Pareto de horas paradas por categoria (ultimos 3 meses)
SELECT CATEGORIA, ROUND(SUM(DURACAO_MIN) / 60, 0) AS HORAS_PARADAS
FROM CSN_HOL.RAW_MES.EVENTOS_PARADA
WHERE NOT PLANEJADA AND DATA_PRODUCAO >= '2026-09-01'
GROUP BY 1 ORDER BY 2 DESC;

-- Tile 5 | IA: o que os operadores relatam no equipamento com pior OEE?
WITH PIOR AS (
    SELECT EQUIPAMENTO_ID FROM CSN_HOL.OURO.VW_OEE
    WHERE MES = '2026-11-01' GROUP BY 1 ORDER BY AVG(OEE) LIMIT 1
)
SELECT P.EQUIPAMENTO_ID,
       AI_AGG(P.DESCRICAO_OPERADOR,
              'Voce e um engenheiro de confiabilidade. Resuma em portugues, em ate 3 topicos curtos, a causa principal das paradas e uma recomendacao.') AS DIAGNOSTICO_IA
FROM CSN_HOL.RAW_MES.EVENTOS_PARADA P
WHERE P.EQUIPAMENTO_ID = (SELECT EQUIPAMENTO_ID FROM PIOR)
  AND NOT P.PLANEJADA AND P.DATA_PRODUCAO >= '2026-09-01'
GROUP BY 1;
