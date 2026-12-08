# Snow Day CSN: do dado ao agente de IA

Dois hands-on labs com **dados sintéticos de uma usina siderúrgica fictícia (UPV)**: MES, SAP e questionários de segurança. Nenhum dado é real nem pertence à CSN ou a clientes.

| Lab | Duração | Guia (HTML interativo) | O que você constrói |
|---|---|---|---|
| **HOL 1: Um prompt, um AI Dashboard** | ~75 min | [CSN_HOL1_AI_Dashboard.html](CSN_HOL1_AI_Dashboard.html) | SELECT e tabelas, pipeline bronze → prata → ouro com Tasks (SCD tipo 2), OEE centralizado e um AI Dashboard |
| **HOL 2: Do arquivo ao agente** | ~110 min | [CSN_HOL2_Do_Arquivo_ao_Agente.html](CSN_HOL2_Do_Arquivo_ao_Agente.html) | Planilha Excel, IA nos textos, Dynamic Tables MES x SAP, camada semântica e um agente no Snowflake Intelligence |

## Como usar

1. Clone o repositório (`git clone https://github.com/sfc-gh-gbertucci/Snowday-CSN.git`) ou use **Code → Download ZIP** e descompacte.
2. Abra o `.html` do lab no navegador. Ele tem botão **Copiar** nos blocos de código e marca o seu progresso. Mantenha a pasta `assets/` ao lado dos arquivos.
3. Siga os passos no Snowsight. A maior parte é feita pedindo ao **Cortex Code (CoCo)**; o SQL de cada passo fica recolhido como solução.

> Pré-visualização sem baixar: `https://htmlpreview.github.io/?https://github.com/sfc-gh-gbertucci/Snowday-CSN/blob/main/CSN_HOL1_AI_Dashboard.html` (troque pelo nome do outro arquivo para o HOL 2).

## Downloads

| Arquivo | Uso |
|---|---|
| [questionarios_seguranca.xlsx](assets/dados/questionarios_seguranca.xlsx) | Planilha Excel de questionários (HOL 2, passo 1) |
| [questionarios_seguranca.csv](assets/dados/questionarios_seguranca.csv) | Mesma planilha em CSV, pronta para carregar no Snowsight |

O Snowsight carrega CSV, JSON, Parquet e outros formatos, mas não `.xlsx`. No Excel, use **Arquivo → Salvar como → CSV UTF-8**, ou use o `.csv` acima.

## Ambiente do evento e SQL

No evento, cada participante recebe uma conta com o banco `CSN_HOL` já criado. Para refazer o ambiente em outra conta (requer `ACCOUNTADMIN`), rode na ordem:

| Pasta | Conteúdo |
|---|---|
| `sql/setup/01_dados_sinteticos.sql` | Banco `CSN_HOL`, warehouse `CSN_WH`, tabelas MES e SAP geradas com SQL |
| `sql/setup/02_busca_e_arquivos.sql` | Cortex Search nos relatos de parada, stage e file format |
| `sql/setup/03_intelligence.sql` | Schema de agentes do Snowflake Intelligence |
| `sql/hol1/` e `sql/hol2/` | SQL de solução de cada lab (e script de recuperação do HOL 2) |
| `sql/validate.sql` | Validador: mostra PASS ou FAIL para cada objetivo |

**Observações:** os scripts de setup alteram o parâmetro de conta `CORTEX_ENABLED_CROSS_REGION` para `ANY_REGION` (necessário para os modelos de IA em algumas regiões). Use uma conta de teste.
