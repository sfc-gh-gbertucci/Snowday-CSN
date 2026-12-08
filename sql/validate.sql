-- ============================================================================
-- HOL CSN | Validador - rode no final de cada HOL. Cada linha mostra PASS ou FAIL.
-- ============================================================================
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE CSN_WH;

SELECT ORDEM, HOL, OBJETIVO, STATUS
FROM (
    SELECT 1 AS ORDEM, 'Setup' AS HOL, 'Dados MES/SAP carregados' AS OBJETIVO,
           IFF((SELECT COUNT(*) FROM CSN_HOL.RAW_MES.APONTAMENTOS_PRODUCAO) > 10000
               AND (SELECT COUNT(*) FROM CSN_HOL.RAW_SAP.ORDENS_PRODUCAO) > 5000, 'PASS', 'FAIL') AS STATUS
    UNION ALL SELECT 2, 'HOL 1', 'View de OEE (OURO.VW_OEE) criada',
           IFF((SELECT COUNT(*) FROM CSN_HOL.INFORMATION_SCHEMA.VIEWS
                WHERE TABLE_SCHEMA = 'OURO' AND TABLE_NAME = 'VW_OEE') = 1, 'PASS', 'FAIL')
    UNION ALL SELECT 2.5, 'HOL 1', 'Pipeline bronze-prata-ouro com SCD2 (7 versoes na ouro)',
           IFF((SELECT COUNT(*) FROM CSN_HOL.OURO.DIM_STATUS_EQUIPAMENTO) = 7, 'PASS', 'FAIL')
    UNION ALL SELECT 3, 'HOL 2', 'Planilha de questionarios carregada (1.800 linhas)',
           IFF((SELECT COUNT(*) FROM CSN_HOL.ARQUIVOS.QUESTIONARIOS_SEGURANCA) = 1800, 'PASS', 'FAIL')
    UNION ALL SELECT 4, 'HOL 2', 'Questionarios enriquecidos com IA (PRATA.QUESTIONARIOS_IA)',
           IFF((SELECT COUNT(*) FROM CSN_HOL.INFORMATION_SCHEMA.TABLES
                WHERE TABLE_SCHEMA = 'PRATA' AND TABLE_NAME = 'QUESTIONARIOS_IA') = 1, 'PASS', 'FAIL')
    UNION ALL SELECT 5, 'HOL 2', 'Dynamic Tables de conciliacao e rendimento ativas',
           IFF((SELECT COUNT(*) FROM CSN_HOL.INFORMATION_SCHEMA.TABLES
                WHERE TABLE_NAME IN ('DT_PRODUCAO_POR_ORDEM', 'DT_CONCILIACAO_MES_SAP', 'DT_RENDIMENTO_METALICO')
                  AND IS_DYNAMIC = 'YES') = 3, 'PASS', 'FAIL')
)
ORDER BY ORDEM;

-- Objetos que nao aparecem no INFORMATION_SCHEMA (confira se cada comando retorna 1 linha):
SHOW SEMANTIC VIEWS LIKE 'SV_OPERACAO_UPV' IN SCHEMA CSN_HOL.OURO;
SHOW CORTEX SEARCH SERVICES IN DATABASE CSN_HOL;          -- esperado: 2
SHOW AGENTS LIKE 'AGENTE_OPERACAO_CSN' IN SCHEMA SNOWFLAKE_INTELLIGENCE.AGENTS;
