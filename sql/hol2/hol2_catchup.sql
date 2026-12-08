-- ARQUIVO GERADO por dev/build_templates.py - edite as fontes em dataops/event/csn/
-- HOL 2 | Recuperacao: cria a view de OEE do HOL 1 para quem nao fez o HOL 1.
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE CSN_WH;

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
