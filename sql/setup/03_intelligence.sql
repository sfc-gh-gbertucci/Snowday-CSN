-- ============================================================================
-- HOL CSN | Parte 3: Snowflake Intelligence (schema de agentes)
-- Fonte unica, inserida no template Part 3 pelo dev/build_templates.py.
-- ============================================================================
USE ROLE ACCOUNTADMIN;

-- Inferencia cross-region (caso o modelo nao esteja na regiao da conta)
ALTER ACCOUNT SET CORTEX_ENABLED_CROSS_REGION = 'ANY_REGION';

CREATE DATABASE IF NOT EXISTS SNOWFLAKE_INTELLIGENCE;
CREATE SCHEMA IF NOT EXISTS SNOWFLAKE_INTELLIGENCE.AGENTS;
GRANT USAGE ON DATABASE SNOWFLAKE_INTELLIGENCE TO ROLE PUBLIC;
GRANT USAGE ON SCHEMA SNOWFLAKE_INTELLIGENCE.AGENTS TO ROLE PUBLIC;
GRANT CREATE AGENT ON SCHEMA SNOWFLAKE_INTELLIGENCE.AGENTS TO ROLE ACCOUNTADMIN;
