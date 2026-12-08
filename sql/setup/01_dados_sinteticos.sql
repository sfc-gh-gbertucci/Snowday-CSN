-- ============================================================================
-- HOL CSN - Siderurgia (UPV) | Setup de dados sinteticos
-- Fonte unica: este arquivo e' inserido no template DataOps pelo
-- dev/build_templates.py. Pode ser rodado sozinho em qualquer conta de teste.
-- Dados 100% ficticios, gerados para fins de demonstracao.
-- ============================================================================
USE ROLE ACCOUNTADMIN;

CREATE WAREHOUSE IF NOT EXISTS CSN_WH
    WAREHOUSE_SIZE = 'SMALL' AUTO_SUSPEND = 60 AUTO_RESUME = TRUE
    COMMENT = 'Warehouse do Hands-on Lab CSN';
USE WAREHOUSE CSN_WH;

CREATE OR REPLACE DATABASE CSN_HOL
    COMMENT = 'Hands-on Lab CSN - dados sinteticos de uma usina siderurgica integrada (UPV): MES, SAP e questionarios.';

CREATE SCHEMA CSN_HOL.RAW_MES  COMMENT = 'Camada bruta (bronze): dados do MES - sistema de execucao da producao (chao de fabrica).';
CREATE SCHEMA CSN_HOL.RAW_SAP  COMMENT = 'Camada bruta (bronze): dados do SAP - ordens de producao (PP) e consumo de materiais (MM).';
CREATE SCHEMA CSN_HOL.ARQUIVOS COMMENT = 'Arquivos e planilhas enviados pelas areas (ex.: questionarios de seguranca em Excel).';
CREATE SCHEMA CSN_HOL.PRATA    COMMENT = 'Camada prata: dados limpos e integrados entre MES e SAP.';
CREATE SCHEMA CSN_HOL.OURO     COMMENT = 'Camada ouro: indicadores prontos para dashboards, camada semantica e agentes de IA.';

USE SCHEMA CSN_HOL.RAW_MES;

-- ----------------------------------------------------------------------------
-- RAW_MES.EQUIPAMENTOS
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TABLE EQUIPAMENTOS (
    EQUIPAMENTO_ID          VARCHAR  COMMENT 'Codigo do equipamento no MES (ex.: LTQ-02).',
    NOME_EQUIPAMENTO        VARCHAR  COMMENT 'Nome descritivo do equipamento.',
    AREA                    VARCHAR  COMMENT 'Area da usina: Reducao, Aciaria, Laminacao a Quente, Laminacao a Frio, Galvanizacao.',
    PRODUTO_SAIDA           VARCHAR  COMMENT 'Produto gerado pelo equipamento (ex.: Gusa, Placa, Bobina a Quente).',
    CAPACIDADE_NOMINAL_T_H  NUMBER(8,1) COMMENT 'Capacidade nominal de producao em toneladas por hora (base do indicador de performance do OEE).',
    CENTRO_TRABALHO_SAP     VARCHAR  COMMENT 'Centro de trabalho correspondente no SAP PP. Chave de integracao MES x SAP.'
) COMMENT = 'Cadastro dos equipamentos produtivos da usina (MES). 1 linha por equipamento.';

INSERT INTO EQUIPAMENTOS VALUES
 ('SINT-04','Sinterizacao 4','Reducao','Sinter',520,'CT-RED-SI4'),
 ('AF-02','Alto-Forno 2','Reducao','Gusa',260,'CT-RED-AF2'),
 ('AF-03','Alto-Forno 3','Reducao','Gusa',420,'CT-RED-AF3'),
 ('CV-01','Convertedor LD 1','Aciaria','Aco Liquido',300,'CT-ACI-CV1'),
 ('CV-02','Convertedor LD 2','Aciaria','Aco Liquido',300,'CT-ACI-CV2'),
 ('CV-03','Convertedor LD 3','Aciaria','Aco Liquido',300,'CT-ACI-CV3'),
 ('LC-01','Lingotamento Continuo 1','Aciaria','Placa',240,'CT-ACI-LC1'),
 ('LC-02','Lingotamento Continuo 2','Aciaria','Placa',240,'CT-ACI-LC2'),
 ('LC-03','Lingotamento Continuo 3','Aciaria','Placa',240,'CT-ACI-LC3'),
 ('LTQ-01','Laminador de Tiras a Quente 1','Laminacao a Quente','Bobina a Quente',380,'CT-LAQ-LT1'),
 ('LTQ-02','Laminador de Tiras a Quente 2','Laminacao a Quente','Bobina a Quente',420,'CT-LAQ-LT2'),
 ('DEC-01','Linha de Decapagem 1','Laminacao a Frio','Bobina Decapada',250,'CT-LAF-DE1'),
 ('LTF-01','Laminador Tandem a Frio 1','Laminacao a Frio','Bobina a Frio',220,'CT-LAF-TA1'),
 ('REC-01','Recozimento Continuo 1','Laminacao a Frio','Bobina Recozida',150,'CT-LAF-RC1'),
 ('GALV-01','Linha de Galvanizacao 1','Galvanizacao','Bobina Galvanizada',90,'CT-GAL-GA1'),
 ('GALV-02','Linha de Galvanizacao 2','Galvanizacao','Bobina Galvanizada',110,'CT-GAL-GA2');

-- Grade de turnos: 1 linha por equipamento x dia x turno (jan a nov/2026)
CREATE OR REPLACE TEMPORARY TABLE _TURNOS AS
SELECT E.EQUIPAMENTO_ID, E.CAPACIDADE_NOMINAL_T_H, E.CENTRO_TRABALHO_SAP, E.AREA,
       D.DATA_PRODUCAO, T.TURNO
FROM EQUIPAMENTOS E
CROSS JOIN (SELECT DATEADD(DAY, SEQ4(), '2026-01-01'::DATE) AS DATA_PRODUCAO
            FROM TABLE(GENERATOR(ROWCOUNT => 334))) D
CROSS JOIN (SELECT COLUMN1 AS TURNO FROM VALUES ('A'),('B'),('C')) T;

-- ----------------------------------------------------------------------------
-- RAW_MES.EVENTOS_PARADA
-- Historia plantada: a partir de 15/08/2026 o LTQ-02 passa a ter paradas
-- mecanicas longas com relatos de vibracao no cilindro de trabalho.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TABLE EVENTOS_PARADA (
    PARADA_ID         VARCHAR       COMMENT 'Identificador unico do evento de parada.',
    EQUIPAMENTO_ID    VARCHAR       COMMENT 'Equipamento que parou. Liga com RAW_MES.EQUIPAMENTOS.',
    DATA_PRODUCAO     DATE          COMMENT 'Dia de producao em que a parada ocorreu.',
    TURNO             VARCHAR(1)    COMMENT 'Turno (A = 06-14h, B = 14-22h, C = 22-06h).',
    INICIO_PARADA     TIMESTAMP_NTZ COMMENT 'Data e hora de inicio da parada.',
    DURACAO_MIN       NUMBER(6,0)   COMMENT 'Duracao da parada em minutos. Reduz a disponibilidade no calculo do OEE.',
    CATEGORIA         VARCHAR       COMMENT 'Categoria da parada: Mecanica, Eletrica, Operacional, Falta de Material, Qualidade ou Programada.',
    PLANEJADA         BOOLEAN       COMMENT 'TRUE quando a parada foi programada (manutencao preventiva). Paradas programadas nao contam no OEE.',
    DESCRICAO_OPERADOR VARCHAR      COMMENT 'Texto livre digitado pelo operador no MES descrevendo o que aconteceu.'
) COMMENT = 'Eventos de parada de equipamentos registrados no MES. 1 linha por parada.';

INSERT INTO EVENTOS_PARADA
WITH CANDIDATOS AS (
    SELECT T.*, S.SLOT,
           MOD(ABS(HASH(T.EQUIPAMENTO_ID, T.DATA_PRODUCAO, T.TURNO, S.SLOT, 'p')), 100) AS R_OCORRE,
           MOD(ABS(HASH(T.EQUIPAMENTO_ID, T.DATA_PRODUCAO, T.TURNO, S.SLOT, 'c')), 100) AS R_CAT,
           MOD(ABS(HASH(T.EQUIPAMENTO_ID, T.DATA_PRODUCAO, T.TURNO, S.SLOT, 'd')), 1000) / 1000 AS R_DUR,
           MOD(ABS(HASH(T.EQUIPAMENTO_ID, T.DATA_PRODUCAO, T.TURNO, S.SLOT, 't')), 6) AS R_TXT,
           (T.EQUIPAMENTO_ID = 'LTQ-02' AND T.DATA_PRODUCAO >= '2026-08-15') AS PROBLEMA_LTQ2
    FROM _TURNOS T
    CROSS JOIN (SELECT COLUMN1 AS SLOT FROM VALUES (1),(2),(3)) S
), FILTRADOS AS (
    SELECT *,
        CASE
            WHEN PROBLEMA_LTQ2 AND R_CAT < 70 THEN 'Mecanica'
            WHEN R_CAT < 30 THEN 'Mecanica'
            WHEN R_CAT < 48 THEN 'Eletrica'
            WHEN R_CAT < 70 THEN 'Operacional'
            WHEN R_CAT < 82 THEN 'Falta de Material'
            WHEN R_CAT < 92 THEN 'Qualidade'
            ELSE 'Programada'
        END AS CATEGORIA
    FROM CANDIDATOS
    WHERE R_OCORRE < IFF(PROBLEMA_LTQ2, 75, 28)
)
SELECT
    'PRD-' || LPAD(ROW_NUMBER() OVER (ORDER BY DATA_PRODUCAO, EQUIPAMENTO_ID, TURNO, SLOT), 7, '0'),
    EQUIPAMENTO_ID, DATA_PRODUCAO, TURNO,
    DATEADD(MINUTE, (SLOT - 1) * 150 + ROUND(R_DUR * 100),
            DATEADD(HOUR, DECODE(TURNO, 'A', 6, 'B', 14, 22), DATA_PRODUCAO::TIMESTAMP_NTZ)),
    CASE
        WHEN PROBLEMA_LTQ2 AND CATEGORIA = 'Mecanica' THEN 70 + ROUND(R_DUR * 110)
        WHEN CATEGORIA = 'Programada' THEN 60 + ROUND(R_DUR * 60)
        WHEN CATEGORIA = 'Mecanica'   THEN 15 + ROUND(R_DUR * 55)
        ELSE 8 + ROUND(R_DUR * 37)
    END,
    CATEGORIA,
    CATEGORIA = 'Programada',
    CASE
        WHEN PROBLEMA_LTQ2 AND CATEGORIA = 'Mecanica' THEN GET(ARRAY_CONSTRUCT(
            'Vibracao excessiva no cilindro de trabalho da cadeira F3, linha parada para inspecao.',
            'Alarme de vibracao no mancal do cilindro de trabalho F4. Troca de cilindro antecipada.',
            'Ruido anormal e vibracao no cilindro de encosto F3. Manutencao mecanica acionada.',
            'Marca de vibracao (chatter) na tira, parada para verificar cilindros de trabalho.',
            'Temperatura alta no mancal do cilindro F3 apos vibracao. Aguardando mecanico.',
            'Quebra de rolamento no cilindro de trabalho da cadeira F4 por vibracao recorrente.'), R_TXT)::VARCHAR
        WHEN CATEGORIA = 'Mecanica' THEN GET(ARRAY_CONSTRUCT(
            'Vazamento hidraulico no sistema de acionamento.',
            'Troca de rolete da mesa de rolos.',
            'Falha na bomba de lubrificacao, reparo realizado.',
            'Desalinhamento de guia lateral, ajuste mecanico.',
            'Quebra de correia transportadora.',
            'Troca de selo mecanico da bomba de agua de refrigeracao.'), R_TXT)::VARCHAR
        WHEN CATEGORIA = 'Eletrica' THEN GET(ARRAY_CONSTRUCT(
            'Desarme do inversor de frequencia do motor principal.',
            'Falha de sensor de posicao, substituido.',
            'Queda de energia na subestacao, retorno apos 20 min.',
            'Falha de comunicacao do CLP com supervisorio.',
            'Sobreaquecimento do painel eletrico.',
            'Sensor de temperatura com leitura instavel.'), R_TXT)::VARCHAR
        WHEN CATEGORIA = 'Operacional' THEN GET(ARRAY_CONSTRUCT(
            'Setup para troca de bitola/largura.',
            'Troca de turno com atraso na passagem de servico.',
            'Ajuste de parametros de processo.',
            'Limpeza de area por acumulo de carepa.',
            'Aguardando liberacao de ponte rolante.',
            'Treinamento rapido de seguranca (DDS) estendido.'), R_TXT)::VARCHAR
        WHEN CATEGORIA = 'Falta de Material' THEN GET(ARRAY_CONSTRUCT(
            'Aguardando placas do lingotamento.',
            'Falta de bobinas no estoque intermediario.',
            'Atraso na chegada de gusa da reducao.',
            'Aguardando carro torpedo.',
            'Falta de zinco no pote.',
            'Estoque de materia-prima abaixo do minimo.'), R_TXT)::VARCHAR
        WHEN CATEGORIA = 'Qualidade' THEN GET(ARRAY_CONSTRUCT(
            'Espessura fora de tolerancia, ajuste de laminacao.',
            'Defeito superficial detectado pela inspecao automatica.',
            'Composicao quimica fora da especificacao, aguardando analise.',
            'Bobina com telescopamento, retrabalho.',
            'Retencao de lote pela qualidade.',
            'Temperatura de acabamento fora da faixa.'), R_TXT)::VARCHAR
        ELSE 'Manutencao preventiva programada.'
    END
FROM FILTRADOS;

-- ----------------------------------------------------------------------------
-- RAW_SAP.ORDENS_PRODUCAO  (1 ordem por equipamento por dia)
-- ----------------------------------------------------------------------------
USE SCHEMA CSN_HOL.RAW_SAP;

CREATE OR REPLACE TABLE ORDENS_PRODUCAO (
    ORDEM_ID                  VARCHAR      COMMENT 'Numero da ordem de producao no SAP PP.',
    CENTRO_TRABALHO_SAP       VARCHAR      COMMENT 'Centro de trabalho SAP. Liga com RAW_MES.EQUIPAMENTOS.CENTRO_TRABALHO_SAP.',
    MATERIAL_PRODUZIDO        VARCHAR      COMMENT 'Material (produto) que a ordem deve produzir.',
    DATA_ORDEM                DATE         COMMENT 'Data de producao da ordem.',
    TONELADAS_PLANEJADAS      NUMBER(12,1) COMMENT 'Quantidade planejada da ordem em toneladas.',
    TONELADAS_CONFIRMADAS_SAP NUMBER(12,1) COMMENT 'Quantidade confirmada (apontada) no SAP em toneladas. Deveria bater com o MES.',
    STATUS_ORDEM              VARCHAR      COMMENT 'Status da ordem no SAP: ENCERRADA, CONFIRMADA ou ABERTA.'
) COMMENT = 'Ordens de producao do SAP PP. 1 linha por ordem (1 ordem por centro de trabalho por dia).';

-- ----------------------------------------------------------------------------
-- RAW_MES.APONTAMENTOS_PRODUCAO  (1 apontamento por equipamento x dia x turno)
-- ----------------------------------------------------------------------------
USE SCHEMA CSN_HOL.RAW_MES;

CREATE OR REPLACE TABLE APONTAMENTOS_PRODUCAO (
    APONTAMENTO_ID        VARCHAR      COMMENT 'Identificador unico do apontamento de producao no MES.',
    EQUIPAMENTO_ID        VARCHAR      COMMENT 'Equipamento. Liga com RAW_MES.EQUIPAMENTOS.',
    ORDEM_ID              VARCHAR      COMMENT 'Ordem de producao SAP a que o apontamento pertence. Liga com RAW_SAP.ORDENS_PRODUCAO.',
    DATA_PRODUCAO         DATE         COMMENT 'Dia de producao.',
    TURNO                 VARCHAR(1)   COMMENT 'Turno (A = 06-14h, B = 14-22h, C = 22-06h).',
    TEMPO_PLANEJADO_MIN   NUMBER(6,0)  COMMENT 'Tempo disponivel planejado do turno em minutos (480), ja descontadas as paradas programadas.',
    TEMPO_PARADO_MIN      NUMBER(6,0)  COMMENT 'Minutos de paradas NAO programadas no turno (soma de RAW_MES.EVENTOS_PARADA).',
    TONELADAS_PRODUZIDAS  NUMBER(12,2) COMMENT 'Toneladas totais produzidas no turno (boas + refugo).',
    TONELADAS_REFUGO      NUMBER(12,2) COMMENT 'Toneladas fora de especificacao (sucateadas ou desclassificadas) no turno.'
) COMMENT = 'Apontamentos de producao por turno do MES: tempos, toneladas e refugo. Base para o calculo do OEE.';

INSERT INTO APONTAMENTOS_PRODUCAO
WITH PARADAS AS (
    SELECT EQUIPAMENTO_ID, DATA_PRODUCAO, TURNO,
           SUM(IFF(PLANEJADA, DURACAO_MIN, 0))     AS MIN_PROGRAMADA,
           SUM(IFF(PLANEJADA, 0, DURACAO_MIN))     AS MIN_NAO_PROGRAMADA
    FROM EVENTOS_PARADA GROUP BY ALL
), BASE AS (
    SELECT T.*,
           480 - LEAST(COALESCE(P.MIN_PROGRAMADA, 0), 300)                     AS TEMPO_PLANEJADO_MIN,
           LEAST(COALESCE(P.MIN_NAO_PROGRAMADA, 0), 400)                        AS TEMPO_PARADO_RAW,
           0.86 + MOD(ABS(HASH(T.EQUIPAMENTO_ID, T.DATA_PRODUCAO, T.TURNO, 'perf')), 110) / 1000 AS PERFORMANCE,
           IFF(T.EQUIPAMENTO_ID = 'LTQ-02' AND T.DATA_PRODUCAO >= '2026-08-15',
               0.035 + MOD(ABS(HASH(T.EQUIPAMENTO_ID, T.DATA_PRODUCAO, T.TURNO, 'q')), 30) / 1000,
               0.008 + MOD(ABS(HASH(T.EQUIPAMENTO_ID, T.DATA_PRODUCAO, T.TURNO, 'q')), 20) / 1000) AS PCT_REFUGO
    FROM CSN_HOL.RAW_MES._TURNOS T
    LEFT JOIN PARADAS P USING (EQUIPAMENTO_ID, DATA_PRODUCAO, TURNO)
)
SELECT
    'APT-' || LPAD(ROW_NUMBER() OVER (ORDER BY DATA_PRODUCAO, EQUIPAMENTO_ID, TURNO), 7, '0'),
    EQUIPAMENTO_ID,
    'OP' || TO_CHAR(DATA_PRODUCAO, 'YYMMDD') || '-' || REPLACE(EQUIPAMENTO_ID, '-', ''),
    DATA_PRODUCAO, TURNO,
    TEMPO_PLANEJADO_MIN,
    LEAST(TEMPO_PARADO_RAW, TEMPO_PLANEJADO_MIN - 30),
    ROUND((TEMPO_PLANEJADO_MIN - LEAST(TEMPO_PARADO_RAW, TEMPO_PLANEJADO_MIN - 30)) / 60 * CAPACIDADE_NOMINAL_T_H * PERFORMANCE, 2),
    ROUND((TEMPO_PLANEJADO_MIN - LEAST(TEMPO_PARADO_RAW, TEMPO_PLANEJADO_MIN - 30)) / 60 * CAPACIDADE_NOMINAL_T_H * PERFORMANCE * PCT_REFUGO, 2)
FROM BASE;

-- ----------------------------------------------------------------------------
-- RAW_SAP.ORDENS_PRODUCAO - carga
-- Historia plantada: ~6% das ordens tem divergencia entre o MES e o SAP
-- (mais frequente no LC-02 e na GALV-01) e algumas ficam ABERTAS sem confirmacao.
-- ----------------------------------------------------------------------------
INSERT INTO CSN_HOL.RAW_SAP.ORDENS_PRODUCAO
WITH MES AS (
    SELECT A.ORDEM_ID, E.CENTRO_TRABALHO_SAP, E.PRODUTO_SAIDA, E.EQUIPAMENTO_ID, A.DATA_PRODUCAO,
           SUM(A.TONELADAS_PRODUZIDAS - A.TONELADAS_REFUGO) AS TON_BOAS_MES,
           SUM(E.CAPACIDADE_NOMINAL_T_H * 8 * 0.88)          AS TON_PLANO,
           MOD(ABS(HASH(A.ORDEM_ID, 'div')), 1000)          AS R_DIV,
           MOD(ABS(HASH(A.ORDEM_ID, 'mag')), 1000) / 1000   AS R_MAG
    FROM APONTAMENTOS_PRODUCAO A JOIN EQUIPAMENTOS E USING (EQUIPAMENTO_ID)
    GROUP BY ALL
)
SELECT ORDEM_ID, CENTRO_TRABALHO_SAP, PRODUTO_SAIDA, DATA_PRODUCAO,
       ROUND(TON_PLANO, 1),
       CASE
           WHEN R_DIV < 8 THEN NULL
           WHEN R_DIV < IFF(EQUIPAMENTO_ID IN ('LC-02', 'GALV-01'), 200, 50)
                THEN ROUND(TON_BOAS_MES * (1 + IFF(R_MAG < 0.5, -1, 1) * (0.03 + R_MAG * 0.10)), 1)
           ELSE ROUND(TON_BOAS_MES, 1)
       END,
       CASE WHEN R_DIV < 8 THEN 'ABERTA'
            WHEN DATA_PRODUCAO >= '2026-11-25' THEN 'CONFIRMADA'
            ELSE 'ENCERRADA' END
FROM MES;

-- ----------------------------------------------------------------------------
-- RAW_SAP.CONSUMO_MATERIAIS  (baixas de material por ordem - SAP MM)
-- Historia plantada: o rendimento metalico do LTQ-02 piora apos 15/08/2026.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TABLE CSN_HOL.RAW_SAP.CONSUMO_MATERIAIS (
    MOVIMENTO_ID        VARCHAR      COMMENT 'Identificador do movimento de baixa de material no SAP MM.',
    ORDEM_ID            VARCHAR      COMMENT 'Ordem de producao que consumiu o material. Liga com RAW_SAP.ORDENS_PRODUCAO.',
    MATERIAL            VARCHAR      COMMENT 'Material consumido (ex.: Minerio de Ferro, Coque, Placa, Zinco).',
    TIPO_MATERIAL       VARCHAR      COMMENT 'CARGA_METALICA = entra no calculo do rendimento metalico; INSUMO = combustiveis e revestimentos.',
    QUANTIDADE_T        NUMBER(12,2) COMMENT 'Quantidade consumida em toneladas.',
    CUSTO_UNITARIO_BRL  NUMBER(10,2) COMMENT 'Custo do material em reais (BRL) por tonelada.',
    VALOR_TOTAL_BRL     NUMBER(14,2) COMMENT 'Valor total do consumo em reais (quantidade x custo unitario).'
) COMMENT = 'Consumo de materiais por ordem de producao (SAP MM). Base do relatorio de rendimento metalico e de custo.';

INSERT INTO CSN_HOL.RAW_SAP.CONSUMO_MATERIAIS
WITH RECEITA (EQUIPAMENTO_ID, MATERIAL, TIPO_MATERIAL, CONSUMO_T_POR_T, CUSTO_BRL) AS (
    SELECT * FROM VALUES
     ('SINT-04','Minerio de Ferro Fino','CARGA_METALICA',1.08,  310),
     ('SINT-04','Coque Fino (Breeze)',  'INSUMO',        0.05,  900),
     ('AF-02',  'Sinter',               'CARGA_METALICA',1.25,  420),
     ('AF-02',  'Pelota',               'CARGA_METALICA',0.32,  650),
     ('AF-02',  'Coque',                'INSUMO',        0.36, 1650),
     ('AF-03',  'Sinter',               'CARGA_METALICA',1.22,  420),
     ('AF-03',  'Pelota',               'CARGA_METALICA',0.33,  650),
     ('AF-03',  'Coque',                'INSUMO',        0.35, 1650),
     ('CV-01',  'Gusa Liquido',         'CARGA_METALICA',0.89, 1900),
     ('CV-01',  'Sucata',               'CARGA_METALICA',0.21, 1500),
     ('CV-02',  'Gusa Liquido',         'CARGA_METALICA',0.89, 1900),
     ('CV-02',  'Sucata',               'CARGA_METALICA',0.21, 1500),
     ('CV-03',  'Gusa Liquido',         'CARGA_METALICA',0.89, 1900),
     ('CV-03',  'Sucata',               'CARGA_METALICA',0.21, 1500),
     ('LC-01',  'Aco Liquido',          'CARGA_METALICA',1.03, 2600),
     ('LC-02',  'Aco Liquido',          'CARGA_METALICA',1.03, 2600),
     ('LC-03',  'Aco Liquido',          'CARGA_METALICA',1.03, 2600),
     ('LTQ-01', 'Placa',                'CARGA_METALICA',1.025,3100),
     ('LTQ-02', 'Placa',                'CARGA_METALICA',1.025,3100),
     ('DEC-01', 'Bobina a Quente',      'CARGA_METALICA',1.02, 3700),
     ('LTF-01', 'Bobina Decapada',      'CARGA_METALICA',1.03, 3900),
     ('REC-01', 'Bobina a Frio',        'CARGA_METALICA',1.005,4300),
     ('GALV-01','Bobina a Frio',        'CARGA_METALICA',1.02, 4300),
     ('GALV-01','Zinco',                'INSUMO',        0.008,16000),
     ('GALV-02','Bobina a Frio',        'CARGA_METALICA',1.02, 4300),
     ('GALV-02','Zinco',                'INSUMO',        0.008,16000)
), PRODUCAO AS (
    SELECT ORDEM_ID, EQUIPAMENTO_ID, DATA_PRODUCAO, SUM(TONELADAS_PRODUZIDAS) AS TON_TOTAL
    FROM APONTAMENTOS_PRODUCAO GROUP BY ALL
), CONSUMO AS (
    SELECT P.ORDEM_ID, R.MATERIAL, R.TIPO_MATERIAL, R.CUSTO_BRL,
           P.TON_TOTAL * R.CONSUMO_T_POR_T
             * IFF(P.EQUIPAMENTO_ID = 'LTQ-02' AND P.DATA_PRODUCAO >= '2026-08-15' AND R.TIPO_MATERIAL = 'CARGA_METALICA', 1.035, 1)
             * (0.99 + MOD(ABS(HASH(P.ORDEM_ID, R.MATERIAL)), 200) / 10000) AS QTD
    FROM PRODUCAO P JOIN RECEITA R USING (EQUIPAMENTO_ID)
)
SELECT 'MOV-' || LPAD(ROW_NUMBER() OVER (ORDER BY ORDEM_ID, MATERIAL), 8, '0'),
       ORDEM_ID, MATERIAL, TIPO_MATERIAL,
       ROUND(QTD, 2), CUSTO_BRL, ROUND(QTD * CUSTO_BRL, 2)
FROM CONSUMO;

DROP TABLE IF EXISTS CSN_HOL.RAW_MES._TURNOS;

-- ----------------------------------------------------------------------------
-- ARQUIVOS.QUESTIONARIOS_SEGURANCA - tabela vazia (o participante carrega a
-- planilha Excel no HOL 2). Criada aqui para manter os comentarios do catalogo.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TABLE CSN_HOL.ARQUIVOS.QUESTIONARIOS_SEGURANCA (
    RESPOSTA_ID      VARCHAR     COMMENT 'Identificador unico da resposta ao questionario.',
    DATA_RESPOSTA    DATE        COMMENT 'Data em que o questionario foi respondido.',
    AREA             VARCHAR     COMMENT 'Area da usina do respondente (Reducao, Aciaria, Laminacao a Quente, Laminacao a Frio, Galvanizacao).',
    EQUIPAMENTO_ID   VARCHAR     COMMENT 'Equipamento ao qual a resposta se refere. Liga com RAW_MES.EQUIPAMENTOS.',
    TIPO_QUESTIONARIO VARCHAR    COMMENT 'Tipo: Inspecao de Seguranca, DDS (Dialogo Diario de Seguranca) ou Pesquisa de Clima.',
    FUNCAO_RESPONDENTE VARCHAR   COMMENT 'Funcao de quem respondeu (Operador, Tecnico de Manutencao, Supervisor, Tecnico de Seguranca).',
    NOTA_SEGURANCA   NUMBER(1,0) COMMENT 'Nota de 1 (muito inseguro) a 5 (muito seguro) dada pelo respondente.',
    RESPOSTA_ABERTA  VARCHAR     COMMENT 'Comentario livre do respondente. Analisado com funcoes de IA (classificacao, sentimento, extracao).'
) COMMENT = 'Respostas de questionarios de seguranca e clima, enviadas pelas areas em planilha Excel. 1 linha por resposta.';

GRANT USAGE ON DATABASE CSN_HOL TO ROLE PUBLIC;
GRANT USAGE ON WAREHOUSE CSN_WH TO ROLE PUBLIC;

-- Conferencia
SELECT 'EQUIPAMENTOS' AS TABELA, COUNT(*) AS LINHAS FROM CSN_HOL.RAW_MES.EQUIPAMENTOS
UNION ALL SELECT 'APONTAMENTOS_PRODUCAO', COUNT(*) FROM CSN_HOL.RAW_MES.APONTAMENTOS_PRODUCAO
UNION ALL SELECT 'EVENTOS_PARADA', COUNT(*) FROM CSN_HOL.RAW_MES.EVENTOS_PARADA
UNION ALL SELECT 'ORDENS_PRODUCAO', COUNT(*) FROM CSN_HOL.RAW_SAP.ORDENS_PRODUCAO
UNION ALL SELECT 'CONSUMO_MATERIAIS', COUNT(*) FROM CSN_HOL.RAW_SAP.CONSUMO_MATERIAIS;
