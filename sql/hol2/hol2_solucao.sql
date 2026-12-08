-- ============================================================================
-- HOL 2 - "Do arquivo ao agente" | SOLUCAO
-- Use se o CoCo gerar algo diferente ou se quiser pular um passo.
-- Pre-requisito: OURO.VW_OEE do HOL 1 (ou rode hol2_catchup.sql).
-- ============================================================================
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE CSN_WH;
USE DATABASE CSN_HOL;

-- ----------------------------------------------------------------------------
-- Passo 1 - Ingestao da planilha de questionarios
-- Caminho principal: Snowsight > Ingestion > Add Data > Load data into a Table
--   tabela CSN_HOL.ARQUIVOS.QUESTIONARIOS_SEGURANCA, arquivo questionarios_seguranca.csv
-- Plano B (arquivo ja esta no stage):
-- ----------------------------------------------------------------------------
COPY INTO CSN_HOL.ARQUIVOS.QUESTIONARIOS_SEGURANCA
FROM @CSN_HOL.ARQUIVOS.STG_PLANILHAS/questionarios_seguranca.csv
FILE_FORMAT = (FORMAT_NAME = 'CSN_HOL.ARQUIVOS.FF_CSV');

SELECT COUNT(*) AS RESPOSTAS FROM CSN_HOL.ARQUIVOS.QUESTIONARIOS_SEGURANCA;  -- esperado: 1800

-- ----------------------------------------------------------------------------
-- Passo 2 - IA nos textos: classificar o tema e o sentimento de cada resposta
-- ----------------------------------------------------------------------------
CREATE OR REPLACE TABLE CSN_HOL.PRATA.QUESTIONARIOS_IA (
    RESPOSTA_ID        COMMENT 'Identificador unico da resposta ao questionario.',
    DATA_RESPOSTA      COMMENT 'Data em que o questionario foi respondido.',
    AREA               COMMENT 'Area da usina do respondente.',
    EQUIPAMENTO_ID     COMMENT 'Equipamento ao qual a resposta se refere. Liga com RAW_MES.EQUIPAMENTOS.',
    TIPO_QUESTIONARIO  COMMENT 'Inspecao de Seguranca, DDS ou Pesquisa de Clima.',
    FUNCAO_RESPONDENTE COMMENT 'Funcao de quem respondeu.',
    NOTA_SEGURANCA     COMMENT 'Nota de 1 (muito inseguro) a 5 (muito seguro).',
    RESPOSTA_ABERTA    COMMENT 'Comentario livre do respondente.',
    TEMA               COMMENT 'Tema principal da resposta, classificado por IA (AI_CLASSIFY).',
    SENTIMENTO         COMMENT 'Sentimento da resposta classificado por IA: positive, neutral, negative ou mixed (AI_SENTIMENT).'
)
COMMENT = 'Respostas dos questionarios de seguranca enriquecidas com IA: tema (AI_CLASSIFY) e sentimento (AI_SENTIMENT).'
AS
SELECT Q.*,
       AI_CLASSIFY(Q.RESPOSTA_ABERTA,
           ['Equipamento e Manutencao', 'EPI e Sinalizacao', 'Calor e Ergonomia',
            'Pressao por Producao', 'Organizacao e Limpeza', 'Treinamento', 'Elogio']):labels[0]::VARCHAR,
       AI_SENTIMENT(Q.RESPOSTA_ABERTA):categories[0]:sentiment::VARCHAR
FROM CSN_HOL.ARQUIVOS.QUESTIONARIOS_SEGURANCA Q;

SELECT EQUIPAMENTO_ID, TEMA, COUNT(*) AS RESPOSTAS, ROUND(AVG(NOTA_SEGURANCA), 2) AS NOTA_MEDIA
FROM CSN_HOL.PRATA.QUESTIONARIOS_IA
WHERE DATA_RESPOSTA >= '2026-08-15' AND SENTIMENTO = 'negative'
GROUP BY ALL ORDER BY RESPOSTAS DESC LIMIT 10;

-- ----------------------------------------------------------------------------
-- Passo 3 - Transformacao com Dynamic Tables (integracao MES x SAP)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE DYNAMIC TABLE CSN_HOL.PRATA.DT_PRODUCAO_POR_ORDEM (
    ORDEM_ID              COMMENT 'Ordem de producao SAP.',
    EQUIPAMENTO_ID        COMMENT 'Equipamento que executou a ordem.',
    DATA_PRODUCAO         COMMENT 'Dia de producao.',
    TONELADAS_PRODUZIDAS  COMMENT 'Toneladas totais produzidas segundo o MES (3 turnos).',
    TONELADAS_BOAS_MES    COMMENT 'Toneladas boas segundo o MES.'
)
    TARGET_LAG = 'DOWNSTREAM'
    WAREHOUSE  = CSN_WH
    COMMENT    = 'Producao do MES consolidada por ordem de producao SAP. Ponte entre os dois sistemas.'
AS
SELECT ORDEM_ID, EQUIPAMENTO_ID, DATA_PRODUCAO,
       SUM(TONELADAS_PRODUZIDAS),
       SUM(TONELADAS_PRODUZIDAS - TONELADAS_REFUGO)
FROM CSN_HOL.RAW_MES.APONTAMENTOS_PRODUCAO
GROUP BY ALL;

CREATE OR REPLACE DYNAMIC TABLE CSN_HOL.OURO.DT_CONCILIACAO_MES_SAP (
    ORDEM_ID                  COMMENT 'Ordem de producao SAP.',
    EQUIPAMENTO_ID            COMMENT 'Equipamento que executou a ordem.',
    AREA                      COMMENT 'Area da usina.',
    DATA_PRODUCAO             COMMENT 'Dia de producao.',
    TONELADAS_BOAS_MES        COMMENT 'Toneladas boas apontadas no MES.',
    TONELADAS_CONFIRMADAS_SAP COMMENT 'Toneladas confirmadas no SAP. Nulo quando a ordem nao foi confirmada.',
    DIFERENCA_T               COMMENT 'SAP menos MES, em toneladas.',
    DIFERENCA_PCT             COMMENT 'Diferenca percentual (SAP - MES) / MES x 100.',
    STATUS_CONCILIACAO        COMMENT 'OK (diferenca ate 2%), DIVERGENTE (acima de 2%) ou SEM CONFIRMACAO SAP.'
)
    TARGET_LAG = '1 hour'
    WAREHOUSE  = CSN_WH
    COMMENT    = 'Conciliacao diaria MES x SAP por ordem de producao: aponta ordens com toneladas divergentes ou sem confirmacao.'
AS
SELECT P.ORDEM_ID, P.EQUIPAMENTO_ID, E.AREA, P.DATA_PRODUCAO,
       ROUND(P.TONELADAS_BOAS_MES, 1),
       O.TONELADAS_CONFIRMADAS_SAP,
       ROUND(O.TONELADAS_CONFIRMADAS_SAP - P.TONELADAS_BOAS_MES, 1),
       ROUND((O.TONELADAS_CONFIRMADAS_SAP - P.TONELADAS_BOAS_MES) / NULLIF(P.TONELADAS_BOAS_MES, 0) * 100, 2),
       CASE
           WHEN O.TONELADAS_CONFIRMADAS_SAP IS NULL THEN 'SEM CONFIRMACAO SAP'
           WHEN ABS(O.TONELADAS_CONFIRMADAS_SAP - P.TONELADAS_BOAS_MES) / NULLIF(P.TONELADAS_BOAS_MES, 0) > 0.02 THEN 'DIVERGENTE'
           ELSE 'OK'
       END
FROM CSN_HOL.PRATA.DT_PRODUCAO_POR_ORDEM P
JOIN CSN_HOL.RAW_SAP.ORDENS_PRODUCAO O USING (ORDEM_ID)
JOIN CSN_HOL.RAW_MES.EQUIPAMENTOS   E ON E.EQUIPAMENTO_ID = P.EQUIPAMENTO_ID;

CREATE OR REPLACE DYNAMIC TABLE CSN_HOL.OURO.DT_RENDIMENTO_METALICO (
    MES                     COMMENT 'Primeiro dia do mes.',
    EQUIPAMENTO_ID          COMMENT 'Equipamento.',
    AREA                    COMMENT 'Area da usina.',
    TONELADAS_BOAS          COMMENT 'Toneladas boas produzidas no mes (MES).',
    CARGA_METALICA_T        COMMENT 'Toneladas de carga metalica consumidas no mes (SAP MM).',
    RENDIMENTO_METALICO_PCT COMMENT 'Toneladas boas / carga metalica x 100. Quanto maior, menos perda metalica.',
    CUSTO_MATERIAIS_BRL     COMMENT 'Custo total dos materiais consumidos no mes, em reais.',
    CUSTO_POR_TONELADA_BRL  COMMENT 'Custo de materiais por tonelada boa, em reais.'
)
    TARGET_LAG = '1 hour'
    WAREHOUSE  = CSN_WH
    COMMENT    = 'Relatorio de rendimento metalico e custo de materiais por equipamento e mes (MES + SAP).'
AS
WITH CONSUMO AS (
    SELECT ORDEM_ID,
           SUM(IFF(TIPO_MATERIAL = 'CARGA_METALICA', QUANTIDADE_T, 0)) AS CARGA_T,
           SUM(VALOR_TOTAL_BRL) AS CUSTO_BRL
    FROM CSN_HOL.RAW_SAP.CONSUMO_MATERIAIS GROUP BY ORDEM_ID
)
SELECT DATE_TRUNC('MONTH', P.DATA_PRODUCAO), P.EQUIPAMENTO_ID, E.AREA,
       ROUND(SUM(P.TONELADAS_BOAS_MES), 1),
       ROUND(SUM(C.CARGA_T), 1),
       ROUND(SUM(P.TONELADAS_BOAS_MES) / NULLIF(SUM(C.CARGA_T), 0) * 100, 2),
       ROUND(SUM(C.CUSTO_BRL), 2),
       ROUND(SUM(C.CUSTO_BRL) / NULLIF(SUM(P.TONELADAS_BOAS_MES), 0), 2)
FROM CSN_HOL.PRATA.DT_PRODUCAO_POR_ORDEM P
JOIN CONSUMO C USING (ORDEM_ID)
JOIN CSN_HOL.RAW_MES.EQUIPAMENTOS E ON E.EQUIPAMENTO_ID = P.EQUIPAMENTO_ID
GROUP BY 1, 2, 3;

SELECT STATUS_CONCILIACAO, COUNT(*) AS ORDENS FROM CSN_HOL.OURO.DT_CONCILIACAO_MES_SAP GROUP BY 1;

-- ----------------------------------------------------------------------------
-- Passo 4 - Busca semantica nos questionarios (para o agente)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE CORTEX SEARCH SERVICE CSN_HOL.PRATA.BUSCA_QUESTIONARIOS
    ON RESPOSTA
    ATTRIBUTES EQUIPAMENTO_ID, AREA, TEMA, SENTIMENTO, DATA_RESPOSTA
    WAREHOUSE = CSN_WH
    TARGET_LAG = '1 day'
    COMMENT = 'Busca semantica nas respostas abertas dos questionarios de seguranca.'
AS (
    SELECT RESPOSTA_ID,
           EQUIPAMENTO_ID || ' (' || AREA || ') em ' || TO_CHAR(DATA_RESPOSTA, 'DD/MM/YYYY')
               || ' - nota ' || NOTA_SEGURANCA || ': ' || RESPOSTA_ABERTA AS RESPOSTA,
           RESPOSTA_ABERTA, EQUIPAMENTO_ID, AREA, TEMA, SENTIMENTO, DATA_RESPOSTA, NOTA_SEGURANCA
    FROM CSN_HOL.PRATA.QUESTIONARIOS_IA
);

-- ----------------------------------------------------------------------------
-- Passo 5 - Camada semantica
-- ----------------------------------------------------------------------------
CREATE OR REPLACE SEMANTIC VIEW CSN_HOL.OURO.SV_OPERACAO_UPV
  TABLES (
    EQUIPAMENTOS AS CSN_HOL.RAW_MES.EQUIPAMENTOS PRIMARY KEY (EQUIPAMENTO_ID)
      WITH SYNONYMS = ('cadastro de equipamentos', 'linhas de producao', 'maquinas')
      COMMENT = 'Cadastro de equipamentos da usina.',
    OEE AS CSN_HOL.OURO.VW_OEE
      WITH SYNONYMS = ('eficiencia por turno', 'producao por turno')
      COMMENT = 'OEE por equipamento, dia e turno.',
    RENDIMENTO AS CSN_HOL.OURO.DT_RENDIMENTO_METALICO
      WITH SYNONYMS = ('relatorio de rendimento', 'custo de materiais')
      COMMENT = 'Rendimento metalico e custo de materiais por equipamento e mes.',
    CONCILIACAO AS CSN_HOL.OURO.DT_CONCILIACAO_MES_SAP PRIMARY KEY (ORDEM_ID)
      WITH SYNONYMS = ('integracao MES SAP', 'divergencia', 'ordens de producao')
      COMMENT = 'Conciliacao de toneladas MES x SAP por ordem de producao.',
    QUESTIONARIOS AS CSN_HOL.PRATA.QUESTIONARIOS_IA PRIMARY KEY (RESPOSTA_ID)
      WITH SYNONYMS = ('respostas de questionario', 'seguranca', 'pesquisa de clima')
      COMMENT = 'Respostas de questionarios de seguranca com tema e sentimento por IA.'
  )
  RELATIONSHIPS (
    OEE_EQUIP          AS OEE (EQUIPAMENTO_ID)           REFERENCES EQUIPAMENTOS,
    RENDIMENTO_EQUIP   AS RENDIMENTO (EQUIPAMENTO_ID)    REFERENCES EQUIPAMENTOS,
    CONCILIACAO_EQUIP  AS CONCILIACAO (EQUIPAMENTO_ID)   REFERENCES EQUIPAMENTOS,
    QUESTIONARIO_EQUIP AS QUESTIONARIOS (EQUIPAMENTO_ID) REFERENCES EQUIPAMENTOS
  )
  FACTS (
    OEE.F_OEE              AS OEE              COMMENT = 'OEE do turno (0 a 1).',
    OEE.F_DISPONIBILIDADE  AS DISPONIBILIDADE  COMMENT = 'Disponibilidade do turno (0 a 1).',
    OEE.F_PERFORMANCE      AS PERFORMANCE      COMMENT = 'Performance do turno (0 a 1).',
    OEE.F_QUALIDADE        AS QUALIDADE        COMMENT = 'Qualidade do turno (0 a 1).',
    OEE.F_TON_BOAS         AS TONELADAS_BOAS   COMMENT = 'Toneladas boas do turno.',
    OEE.F_MIN_PARADO       AS TEMPO_PARADO_MIN COMMENT = 'Minutos parados no turno.',
    RENDIMENTO.F_TON_BOAS  AS TONELADAS_BOAS   COMMENT = 'Toneladas boas no mes.',
    RENDIMENTO.F_CARGA     AS CARGA_METALICA_T COMMENT = 'Carga metalica consumida no mes.',
    RENDIMENTO.F_CUSTO     AS CUSTO_MATERIAIS_BRL COMMENT = 'Custo de materiais no mes (BRL).',
    CONCILIACAO.F_DIF_T    AS DIFERENCA_T      COMMENT = 'Diferenca SAP - MES em toneladas.',
    QUESTIONARIOS.F_NOTA   AS NOTA_SEGURANCA   COMMENT = 'Nota de seguranca (1 a 5).'
  )
  DIMENSIONS (
    EQUIPAMENTOS.EQUIPAMENTO   AS EQUIPAMENTO_ID   WITH SYNONYMS = ('equipamento', 'linha', 'LTQ', 'laminador') COMMENT = 'Codigo do equipamento (ex.: LTQ-02 = Laminador de Tiras a Quente 2).',
    EQUIPAMENTOS.NOME          AS NOME_EQUIPAMENTO COMMENT = 'Nome do equipamento.',
    EQUIPAMENTOS.AREA_USINA    AS AREA             WITH SYNONYMS = ('area', 'setor') COMMENT = 'Area da usina.',
    EQUIPAMENTOS.PRODUTO       AS PRODUTO_SAIDA    COMMENT = 'Produto gerado pelo equipamento.',
    OEE.DATA                   AS DATA_PRODUCAO    WITH SYNONYMS = ('dia', 'data') COMMENT = 'Dia de producao.',
    OEE.MES_OEE                AS MES              WITH SYNONYMS = ('mes') COMMENT = 'Mes de producao.',
    OEE.TURNO_OEE              AS TURNO            WITH SYNONYMS = ('turno') COMMENT = 'Turno A, B ou C.',
    RENDIMENTO.MES_RENDIMENTO  AS MES              COMMENT = 'Mes do relatorio de rendimento.',
    CONCILIACAO.ORDEM          AS ORDEM_ID         WITH SYNONYMS = ('ordem', 'OP') COMMENT = 'Ordem de producao SAP.',
    CONCILIACAO.DATA_ORDEM     AS DATA_PRODUCAO    COMMENT = 'Dia da ordem.',
    CONCILIACAO.STATUS         AS STATUS_CONCILIACAO WITH SYNONYMS = ('status da conciliacao') COMMENT = 'OK, DIVERGENTE ou SEM CONFIRMACAO SAP.',
    QUESTIONARIOS.DATA_QUEST   AS DATA_RESPOSTA    COMMENT = 'Data da resposta.',
    QUESTIONARIOS.TEMA_QUEST   AS TEMA             WITH SYNONYMS = ('tema', 'assunto') COMMENT = 'Tema da resposta (IA).',
    QUESTIONARIOS.SENTIMENTO_QUEST AS SENTIMENTO   COMMENT = 'Sentimento da resposta (IA): positive, neutral, negative, mixed.'
  )
  METRICS (
    OEE.OEE_MEDIO_PCT             AS ROUND(AVG(OEE.F_OEE) * 100, 1)             WITH SYNONYMS = ('OEE medio', 'eficiencia global') COMMENT = 'OEE medio em %.',
    OEE.DISPONIBILIDADE_MEDIA_PCT AS ROUND(AVG(OEE.F_DISPONIBILIDADE) * 100, 1) WITH SYNONYMS = ('disponibilidade') COMMENT = 'Disponibilidade media em %.',
    OEE.PERFORMANCE_MEDIA_PCT     AS ROUND(AVG(OEE.F_PERFORMANCE) * 100, 1)     COMMENT = 'Performance media em %.',
    OEE.QUALIDADE_MEDIA_PCT       AS ROUND(AVG(OEE.F_QUALIDADE) * 100, 1)       COMMENT = 'Qualidade media em %.',
    OEE.PRODUCAO_BOA_T            AS SUM(OEE.F_TON_BOAS)                        WITH SYNONYMS = ('producao', 'toneladas') COMMENT = 'Producao boa em toneladas.',
    OEE.HORAS_PARADAS             AS SUM(OEE.F_MIN_PARADO) / 60                 WITH SYNONYMS = ('horas paradas', 'tempo parado') COMMENT = 'Horas de paradas nao programadas.',
    RENDIMENTO.RENDIMENTO_PCT AS ROUND(SUM(RENDIMENTO.F_TON_BOAS) / NULLIF(SUM(RENDIMENTO.F_CARGA), 0) * 100, 2) WITH SYNONYMS = ('rendimento metalico', 'perda metalica') COMMENT = 'Toneladas boas / carga metalica em %.',
    RENDIMENTO.CUSTO_POR_T_BRL    AS ROUND(SUM(RENDIMENTO.F_CUSTO) / NULLIF(SUM(RENDIMENTO.F_TON_BOAS), 0), 2) WITH SYNONYMS = ('custo por tonelada') COMMENT = 'Custo de materiais por tonelada boa (BRL).',
    CONCILIACAO.ORDENS            AS COUNT(CONCILIACAO.ORDEM)                   COMMENT = 'Quantidade de ordens de producao.',
    CONCILIACAO.ORDENS_DIVERGENTES AS COUNT_IF(CONCILIACAO.STATUS = 'DIVERGENTE') WITH SYNONYMS = ('divergencias') COMMENT = 'Ordens com diferenca MES x SAP acima de 2%.',
    CONCILIACAO.DIFERENCA_ABS_T   AS SUM(ABS(CONCILIACAO.F_DIF_T))              COMMENT = 'Soma das diferencas absolutas MES x SAP em toneladas.',
    QUESTIONARIOS.RESPOSTAS       AS COUNT(QUESTIONARIOS.DATA_QUEST)            COMMENT = 'Quantidade de respostas de questionario.',
    QUESTIONARIOS.NOTA_MEDIA      AS ROUND(AVG(QUESTIONARIOS.F_NOTA), 2)        WITH SYNONYMS = ('nota de seguranca') COMMENT = 'Nota media de seguranca (1 a 5).'
  )
  COMMENT = 'Camada semantica da operacao da UPV: OEE, rendimento metalico, conciliacao MES x SAP e questionarios de seguranca.'
  AI_SQL_GENERATION 'Os dados vao de jan a nov de 2026; "ultimo mes" = novembro de 2026. Indicadores de OEE, disponibilidade, performance e qualidade sao medias em porcentagem. LTQ = Laminador de Tiras a Quente (LTQ-01, LTQ-02). Valores monetarios em reais (BRL).';

SELECT * FROM SEMANTIC_VIEW(CSN_HOL.OURO.SV_OPERACAO_UPV
    METRICS OEE.OEE_MEDIO_PCT, OEE.DISPONIBILIDADE_MEDIA_PCT
    DIMENSIONS EQUIPAMENTOS.EQUIPAMENTO, OEE.MES_OEE
    WHERE EQUIPAMENTOS.EQUIPAMENTO = 'LTQ-02')
ORDER BY MES_OEE;

-- ----------------------------------------------------------------------------
-- Passo 6 - Agente no Snowflake Intelligence
-- ----------------------------------------------------------------------------
CREATE OR REPLACE AGENT SNOWFLAKE_INTELLIGENCE.AGENTS.AGENTE_OPERACAO_CSN
  COMMENT = 'Agente de operacao da UPV - HOL CSN'
  PROFILE = '{"display_name": "Assistente de Operacao UPV", "color": "blue"}'
FROM SPECIFICATION $$
models:
  orchestration: auto
instructions:
  system: |
    PAPEL
    Voce e o Assistente de Operacao da UPV, uma usina siderurgica integrada ficticia. Voce apoia
    gerentes, engenheiros e analistas de producao, manutencao e seguranca a entender o desempenho
    da usina e as causas dos problemas.

    CONTEXTO
    - Os dados vao de janeiro a novembro de 2026. "Ultimo mes" significa novembro de 2026.
    - Equipamentos: Reducao (SINT, AF), Aciaria (CV, LC), Laminacao a Quente (LTQ),
      Laminacao a Frio (DEC, LTF, REC) e Galvanizacao (GALV). LTQ-02 = Laminador de Tiras a Quente 2.
    - OEE = Disponibilidade x Performance x Qualidade, sempre em porcentagem.
    - MES e o sistema do chao de fabrica; SAP e o sistema de ordens e materiais. "Divergencia" e a
      diferenca de toneladas entre os dois, acima de 2%.
    - Valores monetarios estao em reais (BRL) e quantidades em toneladas.

    LIMITES
    - Responda apenas sobre a operacao da usina com base nas ferramentas. Nao invente numeros,
      equipamentos ou datas. Se a ferramenta nao retornar dado, diga isso claramente.
    - Nao exponha dados pessoais. Os questionarios sao anonimos: cite o equipamento e o tema, nunca
      a pessoa.
  orchestration: |
    USO DAS FERRAMENTAS
    - operacao: use para qualquer NUMERO (OEE, disponibilidade, performance, qualidade, horas
      paradas, producao, rendimento metalico, custo por tonelada, ordens divergentes, notas de
      questionario). E a fonte oficial dos indicadores.
    - relatos_parada: use para entender a CAUSA tecnica de paradas. Sao textos digitados pelos
      operadores no MES. Na busca, inclua o codigo do equipamento e o periodo (ex.: "LTQ-02 vibracao
      agosto 2026"), pois eles fazem parte do texto indexado.
    - questionarios: use para a percepcao das pessoas sobre seguranca e condicoes de trabalho.
      Inclua o equipamento ou a area na busca.

    FLUXO
    1. Pergunta so de numero: use operacao e responda.
    2. Pergunta de causa ("por que", "o que aconteceu"): primeiro use operacao para identificar o
       equipamento e o periodo; depois use relatos_parada e questionarios para as evidencias.
    3. Pergunta de tendencia (evolucao, mes a mes): use operacao e gere um grafico de linha.
    4. Se uma ferramenta nao trouxer resultado, tente de novo com termos mais simples antes de
       concluir que nao ha dado.
    5. Nunca conclua causa sem evidencia: se os textos nao confirmarem, diga que e uma hipotese.
  response: |
    FORMATO DA RESPOSTA
    - Portugues do Brasil, tom executivo e direto.
    - Comece pela conclusao em 1 ou 2 frases. Depois organize em: Numeros, Evidencias (cite
      equipamento, data e fonte: MES ou questionario) e Recomendacao, quando fizer sentido.
    - Use porcentagem com 1 casa decimal e separador de milhar. Informe sempre o periodo analisado.
    - Gere um grafico quando houver serie no tempo ou comparacao entre equipamentos.
    - Termine apontando limitacoes quando houver (ex.: poucos relatos, periodo sem dado).
  sample_questions:
    - question: "Qual equipamento teve o pior OEE em novembro e por que?"
    - question: "Mostre a evolucao mensal da disponibilidade do LTQ-02."
    - question: "Quais equipamentos tem mais ordens divergentes entre MES e SAP?"
    - question: "O que os operadores do LTQ-02 estao relatando nos questionarios de seguranca?"
tools:
  - tool_spec:
      type: cortex_analyst_text_to_sql
      name: operacao
      description: "Indicadores da usina: OEE por equipamento/turno, rendimento metalico e custo por mes, conciliacao MES x SAP por ordem e notas dos questionarios de seguranca."
  - tool_spec:
      type: cortex_search
      name: relatos_parada
      description: "Textos livres digitados pelos operadores no MES descrevendo cada parada de equipamento."
  - tool_spec:
      type: cortex_search
      name: questionarios
      description: "Respostas abertas dos questionarios de seguranca e clima, por equipamento e area."
tool_resources:
  operacao:
    semantic_view: CSN_HOL.OURO.SV_OPERACAO_UPV
    execution_environment:
      type: warehouse
      warehouse: CSN_WH
  relatos_parada:
    name: CSN_HOL.RAW_MES.BUSCA_RELATOS_PARADA
    max_results: 8
    id_column: PARADA_ID
  questionarios:
    name: CSN_HOL.PRATA.BUSCA_QUESTIONARIOS
    max_results: 8
    id_column: RESPOSTA_ID
$$;
-- Abra: AI & ML > Snowflake Intelligence > "Assistente de Operacao UPV"
