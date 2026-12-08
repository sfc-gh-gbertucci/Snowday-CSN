-- ============================================================================
-- HOL CSN | Cortex Search nos relatos de parada, stage e file format da planilha.
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE CSN_WH;

-- Busca semantica nos textos livres que os operadores digitam no MES
CREATE OR REPLACE CORTEX SEARCH SERVICE CSN_HOL.RAW_MES.BUSCA_RELATOS_PARADA
    ON RELATO
    ATTRIBUTES EQUIPAMENTO_ID, AREA, CATEGORIA, DATA_PRODUCAO
    WAREHOUSE = CSN_WH
    TARGET_LAG = '1 day'
    COMMENT = 'Busca semantica (Cortex Search) nos relatos de parada digitados pelos operadores no MES.'
AS (
    -- O texto indexado leva equipamento e data para a busca encontrar "LTQ-02 em novembro"
    SELECT P.PARADA_ID,
           P.EQUIPAMENTO_ID || ' (' || E.NOME_EQUIPAMENTO || ') em ' || TO_CHAR(P.DATA_PRODUCAO, 'DD/MM/YYYY')
               || ' - ' || P.CATEGORIA || ': ' || P.DESCRICAO_OPERADOR AS RELATO,
           P.DESCRICAO_OPERADOR, P.EQUIPAMENTO_ID, E.AREA, P.CATEGORIA,
           P.DATA_PRODUCAO, P.DURACAO_MIN
    FROM CSN_HOL.RAW_MES.EVENTOS_PARADA P
    JOIN CSN_HOL.RAW_MES.EQUIPAMENTOS E USING (EQUIPAMENTO_ID)
    WHERE P.PLANEJADA = FALSE
);

-- Planilha de questionarios disponivel num stage (plano B do upload pela UI)
CREATE STAGE IF NOT EXISTS CSN_HOL.ARQUIVOS.STG_PLANILHAS
    DIRECTORY = (ENABLE = TRUE)
    ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')
    COMMENT = 'Planilhas enviadas pelas areas. Contem a planilha de questionarios do HOL 2 (xlsx e csv).';



-- Plano B do HOL 2 (opcional): envie assets/dados/questionarios_seguranca.csv para este stage
-- (Snowsight > Catalog > CSN_HOL > ARQUIVOS > Stages > STG_PLANILHAS > + Files) e depois rode:
-- ALTER STAGE CSN_HOL.ARQUIVOS.STG_PLANILHAS REFRESH;

CREATE FILE FORMAT IF NOT EXISTS CSN_HOL.ARQUIVOS.FF_CSV
    TYPE = CSV SKIP_HEADER = 1 FIELD_OPTIONALLY_ENCLOSED_BY = '"' ENCODING = 'UTF8'
    COMMENT = 'Formato CSV com cabecalho, usado para carregar planilhas exportadas do Excel.';

LIST @CSN_HOL.ARQUIVOS.STG_PLANILHAS;
