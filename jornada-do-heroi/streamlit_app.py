import streamlit as st
import json
from datetime import datetime
from snowflake.snowpark.context import get_active_session

session = get_active_session()

st.set_page_config(page_title="Hero's Journey / Jornada do Heroi", page_icon="⚔️", layout="wide")

st.session_state.setdefault("lang", "pt")
st.session_state.setdefault("dados", [])
st.session_state.setdefault("analises", [])
st.session_state.setdefault("motivacoes", [])
st.session_state.setdefault("argumentos", [])
st.session_state.setdefault("publico_alvo", [])
st.session_state.setdefault("objetivos", [])
st.session_state.setdefault("personagens", [])
st.session_state.setdefault("apresentacao", [])
st.session_state.setdefault("imagens_referencia", [])
st.session_state.setdefault("nome_projeto", "")
st.session_state.setdefault("descricao_projeto", "")
st.session_state.setdefault("databases_selecionados", [])
st.session_state.setdefault("timeline_inicio", "")
st.session_state.setdefault("timeline_mvp", "")
st.session_state.setdefault("timeline_producao", "")
st.session_state.setdefault("timeline_fase_atual", "Descoberta")
st.session_state.setdefault("key_user", "")
st.session_state.setdefault("skills_files", [])
st.session_state.setdefault("agentes_selecionados", [])
st.session_state.setdefault("semantic_views_selecionadas", [])
st.session_state.setdefault("regras_tecnicas", "")
st.session_state.setdefault("caso_id", None)

I18N = {
    "pt": {
        "my_projects": "📂 Meus Projetos",
        "editing": "📝 Editando: **{name}**",
        "no_project_loaded": "Nenhum projeto carregado (novo)",
        "save": "💾 Salvar",
        "new": "🆕 Novo",
        "saved": "Salvo!",
        "saved_cases": "Casos salvos",
        "select_project": "Selecione um projeto",
        "load": "📂 Carregar",
        "no_cases_saved": "Nenhum caso de uso salvo ainda.",
        "title": "⚔️ Jornada do Heroi",
        "subtitle": "*Cada grande produto de dados comeca com uma historia bem contada. Percorra as etapas da Jornada do Heroi para construir seu caso de uso.*",
        "stage": "Etapa",
        "project_name": "Nome do Projeto",
        "project_name_ph": "Ex: Painel de Producao Unificado",
        "description": "Descricao Resumida",
        "description_ph": "Ex: Consolidar dados de producao em visao unica",
        "key_user": "Key-User / Dono da Iniciativa",
        "key_user_ph": "Ex: Joao Silva - Gerencia Comercial",
        "timeline": "📅 Timeline do Projeto",
        "start": "Inicio do Projeto",
        "start_ph": "Ex: Jun/2026",
        "mvp": "Entrega MVP",
        "mvp_ph": "Ex: Ago/2026",
        "production": "Go-Live Producao",
        "production_ph": "Ex: Out/2026",
        "current_phase": "Fase Atual",
        "phases": ["Descoberta", "Prototipo/MVP", "Desenvolvimento", "Homologacao", "Producao"],
        "explore_data": "🗄️ Explorar dados no Snowflake",
        "explore_data_help": "Navegue pelos databases, schemas e tabelas. Adicione o que quiser como fonte de dados.",
        "schemas_in": "Schemas em {db}",
        "tables_in": "Tabelas em {db}.{schema}",
        "add": "+ Adicionar",
        "add_schema": "+ Adicionar schema",
        "add_tables": "+ Adicionar {n} tabela(s)",
        "no_tables": "Nenhuma tabela encontrada",
        "error_tables": "Erro ao carregar tabelas",
        "error_schemas": "Erro ao carregar schemas",
        "error_databases": "Nao foi possivel listar databases: {e}",
        "data_sources": "📁 Fontes de Dados",
        "data_sources_ph": "Ex: FEP (producao crua), API externa, arquivo CSV...",
        "data_sources_help": "Fontes selecionadas acima aparecem aqui. Adicione tambem fontes externas.",
        "analyses": "🔍 Analises Necessarias",
        "analyses_ph": "Ex: Volume por produto/canal, Variacao de LPA, Producao por hora...",
        "analyses_help": "Que perguntas o heroi precisa responder?",
        "motivations": "💡 Motivacoes / Tema",
        "motivations_ph": "Ex: Tornar o PDA a fonte da verdade, Reduzir esforco analitico manual...",
        "motivations_help": "O que impulsiona o heroi a agir?",
        "arguments": "⚡ Argumentos (Dragoes a Derrotar)",
        "arguments_ph": "Ex: Dados fragmentados, Alto esforco de navegacao, Dependencia de conhecimento individual...",
        "arguments_help": "Quais problemas/viloes o heroi enfrenta hoje?",
        "audience": "👥 Publico-Alvo",
        "audience_ph": "Ex: Alta lideranca, Gestao comercial, Times de performance...",
        "audience_help": "Quem serao os beneficiados pela vitoria do heroi?",
        "characters": "🎭 Personagens (Usuarios)",
        "characters_ph": "Ex: Diretores, Gerentes de performance, Analistas de negocio...",
        "characters_help": "Quem sao os companheiros de jornada?",
        "objectives": "🎯 Objetivos",
        "objectives_ph": "Ex: Consolidar producao em um unico lugar, Gerar insights automaticos...",
        "objectives_help": "Que tesouros o heroi trara de volta?",
        "presentation": "📺 Formato de Apresentacao",
        "presentation_ph": "Ex: Painel Power BI, Consumo diario, Agente conversacional...",
        "presentation_help": "Como o elixir sera entregue ao reino?",
        "visual_refs": "🖼️ Referencias Visuais",
        "visual_refs_ph": "Ex: Link do dashboard Power BI, nome do relatorio, descricao da tela...",
        "visual_refs_help": "Descreva ou cole links de dashboards existentes que servem de referencia",
        "cortex_agents": "🤖 Cortex Agents",
        "cortex_agents_help": "Selecione os agentes Cortex disponiveis que podem ser utilizados na solucao.",
        "agents": "Agentes",
        "error_agents": "Nao foi possivel listar agentes: {e}",
        "semantic_views": "📐 Semantic Views",
        "semantic_views_help": "Selecione as Semantic Views que fornecem contexto semantico para a solucao.",
        "error_sv": "Nao foi possivel listar semantic views: {e}",
        "skills_title": "📄 Skills (arquivos de referencia)",
        "skills_help": "Cole o conteudo de arquivos de skills (.md, .yaml, .txt) que servirao como contexto adicional para o prompt.",
        "skill_name": "Nome da Skill",
        "skill_name_ph": "Ex: skill_streamlit.md",
        "add_skill": "+ Adicionar Skill",
        "skill_content": "Conteudo da Skill",
        "skill_content_ph": "Cole aqui o conteudo do arquivo de skill...",
        "skills_loaded": "📋 Skills carregadas ({n})",
        "tech_rules_title": "📝 Regras Tecnicas Adicionais",
        "tech_rules_help": "Informe regras tecnicas conhecidas: joins especificos, filtros obrigatorios, convencoes de tabelas, etc.",
        "tech_rules": "Regras Tecnicas",
        "tech_rules_ph": "Ex: A tabela F_VENDAS deve sempre ser filtrada por STATUS = 'CONCLUIDO'. O join entre D_CLIENTE e F_VENDAS e por COD_CLIENTE...",
        "forge_title": "⚔️ Forjar a Espada - Gerar Prototipo",
        "forge_subtitle": "*Com todos os elementos da jornada reunidos, e hora de forjar a solucao!*",
        "items_collected": "Itens coletados na jornada",
        "warning_empty": "Preencha ao menos uma etapa para prosseguir.",
        "info_few": "🗡️ Sua espada esta sendo forjada... adicione mais detalhes para uma arma mais poderosa!",
        "success_ready": "🏆 Sua jornada esta bem documentada! Pronto para gerar o prototipo.",
        "forge_btn": "⚔️ Forjar Prototipo",
        "scroll_generated": "📋 Pergaminho Gerado",
        "scroll_help": "Copie o texto abaixo e cole no Cortex Code para gerar seu prototipo/MVP",
        "download_md": "⬇️ Download do Pergaminho (.md)",
        "download_json": "⬇️ Download JSON (dados estruturados)",
        "add_item": "Adicionar item",
        "remove": "Remover",
        "remove_skill": "Remover skill",
        "etapas": [
            {"titulo": "O Mundo Comum", "subtitulo": "Onde tudo comeca - identifique seu projeto", "icone": "🏰", "descricao": "Todo heroi comeca em um mundo comum. Aqui, voce define o cenario inicial: qual e o projeto e o que ele representa."},
            {"titulo": "O Chamado a Aventura", "subtitulo": "As fontes de dados que impulsionam a jornada", "icone": "📜", "descricao": "O heroi recebe um chamado! Identifique as fontes de dados disponiveis - elas sao o mapa do tesouro que guiara toda a aventura."},
            {"titulo": "Os Desafios", "subtitulo": "Dores, motivacoes e por que agir agora", "icone": "🐉", "descricao": "Toda jornada tem dragoes para enfrentar. Quais sao as dores atuais? O que motiva a mudanca? Estes sao os viloes que o heroi precisa derrotar."},
            {"titulo": "Os Aliados", "subtitulo": "Quem se beneficia e quem participa", "icone": "🤝", "descricao": "Nenhum heroi vence sozinho. Identifique os aliados: quem sao os usuarios, o publico-alvo e os personagens desta historia."},
            {"titulo": "O Elixir", "subtitulo": "Os objetivos e o formato final da solucao", "icone": "🏆", "descricao": "Ao final da jornada, o heroi retorna com o elixir - a solucao! Defina os objetivos concretos e como o resultado sera apresentado ao mundo."},
            {"titulo": "O Arsenal", "subtitulo": "Especificacoes tecnicas do engenheiro de dados", "icone": "🛠️", "descricao": "O ferreiro do reino prepara as armas. Aqui o engenheiro de dados adiciona skills, agentes e semantic views que darao poder tecnico a solucao."},
        ],
        "prompt_header": "Briefing para Prototipo/MVP Streamlit na Snowflake",
        "prompt_project": "Projeto",
        "prompt_description": "Descricao",
        "prompt_key_user": "Key-User / Dono da Iniciativa",
        "prompt_date": "Data",
        "prompt_timeline": "Timeline",
        "prompt_milestone": "Marco",
        "prompt_date_col": "Data",
        "prompt_start": "Inicio do Projeto",
        "prompt_mvp": "Entrega MVP",
        "prompt_prod": "Go-Live Producao",
        "prompt_current": "Fase Atual",
        "prompt_tbd": "A definir",
        "prompt_not_informed": "Nao informado",
        "prompt_data_sources": "FONTES DE DADOS",
        "prompt_no_sources": "Nenhuma fonte definida",
        "prompt_analyses": "ANALISES NECESSARIAS",
        "prompt_no_analyses": "Nenhuma analise definida",
        "prompt_motivations": "MOTIVACOES / TEMA",
        "prompt_no_motivations": "Nenhuma motivacao definida",
        "prompt_arguments": "ARGUMENTOS (Dores / Justificativas)",
        "prompt_no_arguments": "Nenhum argumento definido",
        "prompt_audience": "PUBLICO-ALVO",
        "prompt_no_audience": "Nenhum publico definido",
        "prompt_objectives": "OBJETIVOS",
        "prompt_no_objectives": "Nenhum objetivo definido",
        "prompt_characters": "PERSONAGENS (Usuarios)",
        "prompt_no_characters": "Nenhum personagem definido",
        "prompt_presentation": "FORMATO DE APRESENTACAO",
        "prompt_no_presentation": "Nenhum formato definido",
        "prompt_images": "Imagens de Referencia (Dashboards existentes)",
        "prompt_tech_title": "ESPECIFICACOES TECNICAS (Engenheiro de Dados)",
        "prompt_agents_avail": "Cortex Agents Disponiveis",
        "prompt_tech_rules": "Regras Tecnicas",
        "prompt_skills": "Skills (Contexto Adicional)",
        "prompt_instructions_title": "INSTRUCOES PARA O CORTEX CODE",
        "prompt_instructions": """Com base no briefing acima, crie um prototipo/MVP de aplicacao Streamlit para rodar dentro da Snowflake (Streamlit in Snowflake) que:

1. **Conecte as fontes de dados** listadas acima usando `st.connection("snowflake")`
2. **Implemente as analises** descritas com visualizacoes apropriadas (graficos, tabelas, KPIs)
3. **Atenda ao publico-alvo** com uma interface intuitiva e self-service
4. **Cumpra os objetivos** de consolidacao, agilidade e confiabilidade
5. **Utilize componentes visuais** como metricas, graficos interativos, filtros na sidebar
6. **Inclua navegacao multi-pagina** se necessario para organizar as analises
7. **Use Cortex AI** (LLM, search) se aplicavel para insights automaticos
8. **Utilize os Cortex Agents e Semantic Views** listados nas especificacoes tecnicas, se disponveis
9. **Siga as orientacoes das Skills** fornecidas como contexto adicional

Gere o codigo completo do `streamlit_app.py` pronto para deploy na Snowflake.""",
        "prompt_dbs_selected": "Databases Snowflake selecionados",
    },
    "en": {
        "my_projects": "📂 My Projects",
        "editing": "📝 Editing: **{name}**",
        "no_project_loaded": "No project loaded (new)",
        "save": "💾 Save",
        "new": "🆕 New",
        "saved": "Saved!",
        "saved_cases": "Saved cases",
        "select_project": "Select a project",
        "load": "📂 Load",
        "no_cases_saved": "No use cases saved yet.",
        "title": "⚔️ Hero's Journey",
        "subtitle": "*Every great data product starts with a well-told story. Walk through the Hero's Journey stages to build your use case.*",
        "stage": "Stage",
        "project_name": "Project Name",
        "project_name_ph": "E.g.: Unified Production Dashboard",
        "description": "Short Description",
        "description_ph": "E.g.: Consolidate production data into a single view",
        "key_user": "Key-User / Initiative Owner",
        "key_user_ph": "E.g.: John Smith - Commercial Management",
        "timeline": "📅 Project Timeline",
        "start": "Project Start",
        "start_ph": "E.g.: Jun/2026",
        "mvp": "MVP Delivery",
        "mvp_ph": "E.g.: Aug/2026",
        "production": "Production Go-Live",
        "production_ph": "E.g.: Oct/2026",
        "current_phase": "Current Phase",
        "phases": ["Discovery", "Prototype/MVP", "Development", "Staging", "Production"],
        "explore_data": "🗄️ Explore Snowflake data",
        "explore_data_help": "Browse databases, schemas, and tables. Add whatever you want as a data source.",
        "schemas_in": "Schemas in {db}",
        "tables_in": "Tables in {db}.{schema}",
        "add": "+ Add",
        "add_schema": "+ Add schema",
        "add_tables": "+ Add {n} table(s)",
        "no_tables": "No tables found",
        "error_tables": "Error loading tables",
        "error_schemas": "Error loading schemas",
        "error_databases": "Could not list databases: {e}",
        "data_sources": "📁 Data Sources",
        "data_sources_ph": "E.g.: Raw production data, External API, CSV file...",
        "data_sources_help": "Sources selected above appear here. You can also add external sources.",
        "analyses": "🔍 Required Analyses",
        "analyses_ph": "E.g.: Volume by product/channel, LPA variation, Hourly production...",
        "analyses_help": "What questions does the hero need to answer?",
        "motivations": "💡 Motivations / Theme",
        "motivations_ph": "E.g.: Make PDA the source of truth, Reduce manual analytical effort...",
        "motivations_help": "What drives the hero to act?",
        "arguments": "⚡ Arguments (Dragons to Slay)",
        "arguments_ph": "E.g.: Fragmented data, High navigation effort, Individual knowledge dependency...",
        "arguments_help": "What problems/villains does the hero face today?",
        "audience": "👥 Target Audience",
        "audience_ph": "E.g.: Executive leadership, Commercial management, Performance teams...",
        "audience_help": "Who will benefit from the hero's victory?",
        "characters": "🎭 Characters (Users)",
        "characters_ph": "E.g.: Directors, Performance managers, Business analysts...",
        "characters_help": "Who are the journey companions?",
        "objectives": "🎯 Objectives",
        "objectives_ph": "E.g.: Consolidate production in one place, Generate automatic insights...",
        "objectives_help": "What treasures will the hero bring back?",
        "presentation": "📺 Presentation Format",
        "presentation_ph": "E.g.: Power BI dashboard, Daily consumption, Conversational agent...",
        "presentation_help": "How will the elixir be delivered to the kingdom?",
        "visual_refs": "🖼️ Visual References",
        "visual_refs_ph": "E.g.: Power BI dashboard link, report name, screen description...",
        "visual_refs_help": "Describe or paste links to existing dashboards for reference",
        "cortex_agents": "🤖 Cortex Agents",
        "cortex_agents_help": "Select available Cortex agents that can be used in the solution.",
        "agents": "Agents",
        "error_agents": "Could not list agents: {e}",
        "semantic_views": "📐 Semantic Views",
        "semantic_views_help": "Select Semantic Views that provide semantic context for the solution.",
        "error_sv": "Could not list semantic views: {e}",
        "skills_title": "📄 Skills (reference files)",
        "skills_help": "Paste the content of skill files (.md, .yaml, .txt) that will serve as additional context for the prompt.",
        "skill_name": "Skill Name",
        "skill_name_ph": "E.g.: skill_streamlit.md",
        "add_skill": "+ Add Skill",
        "skill_content": "Skill Content",
        "skill_content_ph": "Paste the skill file content here...",
        "skills_loaded": "📋 Skills loaded ({n})",
        "tech_rules_title": "📝 Additional Technical Rules",
        "tech_rules_help": "Provide known technical rules: specific joins, mandatory filters, table conventions, etc.",
        "tech_rules": "Technical Rules",
        "tech_rules_ph": "E.g.: Table F_SALES must always be filtered by STATUS = 'COMPLETED'. The join between D_CUSTOMER and F_SALES is via CUSTOMER_ID...",
        "forge_title": "⚔️ Forge the Sword - Generate Prototype",
        "forge_subtitle": "*With all journey elements gathered, it's time to forge the solution!*",
        "items_collected": "Items collected in the journey",
        "warning_empty": "Fill at least one stage to proceed.",
        "info_few": "🗡️ Your sword is being forged... add more details for a more powerful weapon!",
        "success_ready": "🏆 Your journey is well documented! Ready to generate the prototype.",
        "forge_btn": "⚔️ Forge Prototype",
        "scroll_generated": "📋 Generated Scroll",
        "scroll_help": "Copy the text below and paste it into Cortex Code to generate your prototype/MVP",
        "download_md": "⬇️ Download Scroll (.md)",
        "download_json": "⬇️ Download JSON (structured data)",
        "add_item": "Add item",
        "remove": "Remove",
        "remove_skill": "Remove skill",
        "etapas": [
            {"titulo": "The Ordinary World", "subtitulo": "Where it all begins - identify your project", "icone": "🏰", "descricao": "Every hero starts in an ordinary world. Here, you define the initial scenario: what is the project and what does it represent."},
            {"titulo": "The Call to Adventure", "subtitulo": "The data sources that drive the journey", "icone": "📜", "descricao": "The hero receives a call! Identify the available data sources - they are the treasure map that will guide the entire adventure."},
            {"titulo": "The Challenges", "subtitulo": "Pain points, motivations, and why act now", "icone": "🐉", "descricao": "Every journey has dragons to face. What are the current pain points? What motivates the change? These are the villains the hero must defeat."},
            {"titulo": "The Allies", "subtitulo": "Who benefits and who participates", "icone": "🤝", "descricao": "No hero wins alone. Identify the allies: who are the users, the target audience, and the characters of this story."},
            {"titulo": "The Elixir", "subtitulo": "The objectives and the final solution format", "icone": "🏆", "descricao": "At the end of the journey, the hero returns with the elixir - the solution! Define the concrete objectives and how the result will be presented to the world."},
            {"titulo": "The Arsenal", "subtitulo": "Data engineer technical specifications", "icone": "🛠️", "descricao": "The kingdom's blacksmith prepares the weapons. Here the data engineer adds skills, agents, and semantic views that will give technical power to the solution."},
        ],
        "prompt_header": "Briefing for Streamlit Prototype/MVP on Snowflake",
        "prompt_project": "Project",
        "prompt_description": "Description",
        "prompt_key_user": "Key-User / Initiative Owner",
        "prompt_date": "Date",
        "prompt_timeline": "Timeline",
        "prompt_milestone": "Milestone",
        "prompt_date_col": "Date",
        "prompt_start": "Project Start",
        "prompt_mvp": "MVP Delivery",
        "prompt_prod": "Production Go-Live",
        "prompt_current": "Current Phase",
        "prompt_tbd": "TBD",
        "prompt_not_informed": "Not informed",
        "prompt_data_sources": "DATA SOURCES",
        "prompt_no_sources": "No sources defined",
        "prompt_analyses": "REQUIRED ANALYSES",
        "prompt_no_analyses": "No analyses defined",
        "prompt_motivations": "MOTIVATIONS / THEME",
        "prompt_no_motivations": "No motivations defined",
        "prompt_arguments": "ARGUMENTS (Pain Points / Justifications)",
        "prompt_no_arguments": "No arguments defined",
        "prompt_audience": "TARGET AUDIENCE",
        "prompt_no_audience": "No audience defined",
        "prompt_objectives": "OBJECTIVES",
        "prompt_no_objectives": "No objectives defined",
        "prompt_characters": "CHARACTERS (Users)",
        "prompt_no_characters": "No characters defined",
        "prompt_presentation": "PRESENTATION FORMAT",
        "prompt_no_presentation": "No format defined",
        "prompt_images": "Reference Images (Existing Dashboards)",
        "prompt_tech_title": "TECHNICAL SPECIFICATIONS (Data Engineer)",
        "prompt_agents_avail": "Available Cortex Agents",
        "prompt_tech_rules": "Technical Rules",
        "prompt_skills": "Skills (Additional Context)",
        "prompt_instructions_title": "INSTRUCTIONS FOR CORTEX CODE",
        "prompt_instructions": """Based on the briefing above, create a Streamlit prototype/MVP application to run inside Snowflake (Streamlit in Snowflake) that:

1. **Connects to data sources** listed above using `st.connection("snowflake")`
2. **Implements the analyses** described with appropriate visualizations (charts, tables, KPIs)
3. **Serves the target audience** with an intuitive, self-service interface
4. **Meets the objectives** of consolidation, agility, and reliability
5. **Uses visual components** such as metrics, interactive charts, sidebar filters
6. **Includes multi-page navigation** if needed to organize analyses
7. **Uses Cortex AI** (LLM, search) if applicable for automatic insights
8. **Uses the Cortex Agents and Semantic Views** listed in technical specifications, if available
9. **Follows the Skills guidelines** provided as additional context

Generate the complete `streamlit_app.py` code ready for deployment on Snowflake.""",
        "prompt_dbs_selected": "Selected Snowflake databases",
    },
}


def t(key):
    return I18N[st.session_state.lang].get(key, key)


TABELA_CASOS = "DATAAPPS_DEV.DASH.JORNADA_HEROI_CASOS_DE_USO"

CAMPOS_ESTADO = [
    "dados", "analises", "motivacoes", "argumentos", "publico_alvo",
    "objetivos", "personagens", "apresentacao", "imagens_referencia",
    "nome_projeto", "descricao_projeto", "databases_selecionados",
    "timeline_inicio", "timeline_mvp", "timeline_producao", "timeline_fase_atual",
    "key_user", "skills_files", "agentes_selecionados", "semantic_views_selecionadas", "regras_tecnicas"
]


def salvar_caso_de_uso():
    dados_json = json.dumps({k: st.session_state[k] for k in CAMPOS_ESTADO}, ensure_ascii=False)
    nome = st.session_state.nome_projeto or "Sem nome"
    descricao = st.session_state.descricao_projeto or ""

    if st.session_state.caso_id:
        session.sql(f"""
            UPDATE {TABELA_CASOS}
            SET NOME_PROJETO = ?,
                DESCRICAO = ?,
                DADOS_JSON = PARSE_JSON(?),
                ATUALIZADO_EM = CURRENT_TIMESTAMP()
            WHERE ID = ?
        """, params=[nome, descricao, dados_json, st.session_state.caso_id]).collect()
    else:
        session.sql(f"""
            INSERT INTO {TABELA_CASOS} (NOME_PROJETO, DESCRICAO, DADOS_JSON)
            SELECT ?, ?, PARSE_JSON(?)
        """, params=[nome, descricao, dados_json]).collect()
        novo_id = session.sql(f"SELECT MAX(ID) AS ID FROM {TABELA_CASOS} WHERE NOME_PROJETO = ?", params=[nome]).collect()
        if novo_id:
            st.session_state.caso_id = novo_id[0]["ID"]


@st.cache_data(ttl=60)
def listar_casos_de_uso():
    df = session.sql(f"""
        SELECT ID, NOME_PROJETO, DESCRICAO, CRIADO_POR, CRIADO_EM, ATUALIZADO_EM
        FROM {TABELA_CASOS}
        ORDER BY ATUALIZADO_EM DESC
    """).collect()
    return df


def carregar_caso_de_uso(caso_id):
    rows = session.sql(f"SELECT DADOS_JSON FROM {TABELA_CASOS} WHERE ID = ?", params=[caso_id]).collect()
    if rows:
        dados = json.loads(rows[0]["DADOS_JSON"])
        for k in CAMPOS_ESTADO:
            if k in dados:
                st.session_state[k] = dados[k]
        st.session_state.caso_id = caso_id


def novo_caso_de_uso():
    for k in CAMPOS_ESTADO:
        if isinstance(st.session_state[k], list):
            st.session_state[k] = []
        else:
            st.session_state[k] = ""
    st.session_state.timeline_fase_atual = "Descoberta"
    st.session_state.caso_id = None


@st.cache_data(ttl=300)
def get_databases():
    df = session.sql("SHOW DATABASES").collect()
    return sorted([row["name"] for row in df])


@st.cache_data(ttl=300)
def get_schemas(database):
    df = session.sql(f'SHOW SCHEMAS IN DATABASE "{database}"').collect()
    return sorted([row["name"] for row in df if row["name"] != "INFORMATION_SCHEMA"])


@st.cache_data(ttl=300)
def get_tables(database, schema):
    df = session.sql(f'SHOW TABLES IN "{database}"."{schema}"').collect()
    return sorted([row["name"] for row in df]) if df else []


@st.cache_data(ttl=300)
def get_semantic_views():
    df = session.sql("SHOW SEMANTIC VIEWS IN ACCOUNT").collect()
    results = []
    for row in df:
        nome = f"{row['database_name']}.{row['schema_name']}.{row['name']}"
        try:
            comment = row['comment'] or ""
        except Exception:
            comment = ""
        results.append({"nome": nome, "comment": comment})
    return results


@st.cache_data(ttl=300)
def get_cortex_agents():
    df = session.sql("SHOW AGENTS IN ACCOUNT").collect()
    results = []
    for row in df:
        nome = f"{row['database_name']}.{row['schema_name']}.{row['name']}"
        try:
            comment = row['comment'] or ""
        except Exception:
            comment = ""
        results.append({"nome": nome, "comment": comment})
    return results


def add_item(key):
    input_key = f"new_{key}"
    if st.session_state.get(input_key):
        st.session_state[key].append(st.session_state[input_key])
        st.session_state[input_key] = ""


def remove_item(key, index):
    st.session_state[key].pop(index)


def render_dynamic_section(label, key, placeholder, help_text=""):
    st.markdown(f"**{label}**")
    if help_text:
        st.caption(help_text)

    for i, item in enumerate(st.session_state[key]):
        col1, col2 = st.columns([10, 1])
        with col1:
            st.markdown(f"- {item}")
        with col2:
            if st.button("✕", key=f"rm_{key}_{i}", help=t("remove")):
                remove_item(key, i)
                st.experimental_rerun()

    col_input, col_btn = st.columns([8, 2])
    with col_input:
        st.text_input(t("add_item"), key=f"new_{key}", placeholder=placeholder, label_visibility="collapsed")
    with col_btn:
        st.button(t("add"), key=f"btn_{key}", on_click=add_item, args=(key,))


def generate_prompt():
    lang = st.session_state.lang
    tx = I18N[lang]

    images_info = ""
    if st.session_state.imagens_referencia:
        images_info = f"\n\n## {tx['prompt_images']}\n" + chr(10).join(f'- {img}' for img in st.session_state.imagens_referencia)

    db_info = ""
    if st.session_state.databases_selecionados:
        db_info = f"\n**{tx['prompt_dbs_selected']}:** " + ", ".join(st.session_state.databases_selecionados)

    tech_section = ""
    has_tech = (st.session_state.agentes_selecionados or
                st.session_state.semantic_views_selecionadas or
                st.session_state.skills_files or
                st.session_state.regras_tecnicas)
    if has_tech:
        tech_section = f"\n\n---\n\n## 9. {tx['prompt_tech_title']}\n"
        if st.session_state.agentes_selecionados:
            tech_section += f"\n### {tx['prompt_agents_avail']}\n"
            tech_section += chr(10).join(f'- `{a}`' for a in st.session_state.agentes_selecionados)
            tech_section += "\n"
        if st.session_state.semantic_views_selecionadas:
            tech_section += "\n### Semantic Views\n"
            tech_section += chr(10).join(f'- `{v}`' for v in st.session_state.semantic_views_selecionadas)
            tech_section += "\n"
        if st.session_state.regras_tecnicas:
            tech_section += f"\n### {tx['prompt_tech_rules']}\n{st.session_state.regras_tecnicas}\n"
        if st.session_state.skills_files:
            tech_section += f"\n### {tx['prompt_skills']}\n"
            for skill in st.session_state.skills_files:
                tech_section += f"\n#### Skill: {skill['nome']}\n```\n{skill['conteudo']}\n```\n"

    fase = st.session_state.timeline_fase_atual

    prompt = f"""# {tx['prompt_header']}

## {tx['prompt_project']}: {st.session_state.nome_projeto}
**{tx['prompt_description']}:** {st.session_state.descricao_projeto}
**{tx['prompt_key_user']}:** {st.session_state.key_user or tx['prompt_not_informed']}
**{tx['prompt_date']}:** {datetime.now().strftime('%d/%m/%Y')}

### {tx['prompt_timeline']}
| {tx['prompt_milestone']} | {tx['prompt_date_col']} |
|-------|------|
| {tx['prompt_start']} | {st.session_state.timeline_inicio or tx['prompt_tbd']} |
| {tx['prompt_mvp']} | {st.session_state.timeline_mvp or tx['prompt_tbd']} |
| {tx['prompt_prod']} | {st.session_state.timeline_producao or tx['prompt_tbd']} |
| **{tx['prompt_current']}** | **{fase}** |

---

## 1. {tx['prompt_data_sources']}
{chr(10).join(f'- {d}' for d in st.session_state.dados) if st.session_state.dados else f"- {tx['prompt_no_sources']}"}
{db_info}

## 2. {tx['prompt_analyses']}
{chr(10).join(f'- {a}' for a in st.session_state.analises) if st.session_state.analises else f"- {tx['prompt_no_analyses']}"}

## 3. {tx['prompt_motivations']}
{chr(10).join(f'- {m}' for m in st.session_state.motivacoes) if st.session_state.motivacoes else f"- {tx['prompt_no_motivations']}"}

## 4. {tx['prompt_arguments']}
{chr(10).join(f'- {a}' for a in st.session_state.argumentos) if st.session_state.argumentos else f"- {tx['prompt_no_arguments']}"}

## 5. {tx['prompt_audience']}
{chr(10).join(f'- {p}' for p in st.session_state.publico_alvo) if st.session_state.publico_alvo else f"- {tx['prompt_no_audience']}"}

## 6. {tx['prompt_objectives']}
{chr(10).join(f'- {o}' for o in st.session_state.objetivos) if st.session_state.objetivos else f"- {tx['prompt_no_objectives']}"}

## 7. {tx['prompt_characters']}
{chr(10).join(f'- {p}' for p in st.session_state.personagens) if st.session_state.personagens else f"- {tx['prompt_no_characters']}"}

## 8. {tx['prompt_presentation']}
{chr(10).join(f'- {a}' for a in st.session_state.apresentacao) if st.session_state.apresentacao else f"- {tx['prompt_no_presentation']}"}
{images_info}
{tech_section}

---

## {tx['prompt_instructions_title']}

{tx['prompt_instructions']}
"""
    return prompt


st.markdown("""
<style>
.etapa-box {
    background: linear-gradient(135deg, #1a1a2e 0%, #16213e 100%);
    border-left: 4px solid #4fc3f7;
    padding: 1rem;
    border-radius: 0 8px 8px 0;
    margin-bottom: 1rem;
}
.progress-step {
    text-align: center;
    padding: 0.5rem;
}
.progress-step.active {
    border-bottom: 3px solid #4fc3f7;
}
</style>
""", unsafe_allow_html=True)

with st.sidebar:
    lang_options = {"pt": "🇧🇷 Portugues", "en": "🇺🇸 English"}
    selected_lang = st.radio(
        "Language / Idioma",
        options=list(lang_options.keys()),
        format_func=lambda x: lang_options[x],
        index=0 if st.session_state.lang == "pt" else 1,
        horizontal=True,
        key="lang_selector"
    )
    if selected_lang != st.session_state.lang:
        st.session_state.lang = selected_lang
        st.experimental_rerun()

    st.divider()
    st.header(t("my_projects"))

    if st.session_state.caso_id:
        st.success(t("editing").format(name=st.session_state.nome_projeto or "---"))
    else:
        st.info(t("no_project_loaded"))

    col_save, col_new = st.columns(2)
    with col_save:
        if st.button(t("save"), use_container_width=True, type="primary"):
            salvar_caso_de_uso()
            listar_casos_de_uso.clear()
            st.success(t("saved"))
    with col_new:
        if st.button(t("new"), use_container_width=True):
            novo_caso_de_uso()
            st.experimental_rerun()

    st.divider()
    st.subheader(t("saved_cases"))
    casos = listar_casos_de_uso()
    if casos:
        opcoes = {row["ID"]: f"{row['NOME_PROJETO']} ({str(row['ATUALIZADO_EM'])[:10]})" for row in casos}
        caso_selecionado = st.selectbox(
            t("select_project"),
            options=list(opcoes.keys()),
            format_func=lambda x: opcoes[x],
            key="select_caso"
        )
        if st.button(t("load"), use_container_width=True):
            carregar_caso_de_uso(caso_selecionado)
            st.experimental_rerun()
    else:
        st.caption(t("no_cases_saved"))

etapas = t("etapas")

st.title(t("title"))
st.markdown(t("subtitle"))
st.divider()

progress_cols = st.columns(6)
total_items = sum(len(st.session_state[k]) for k in ["dados", "analises", "motivacoes", "argumentos", "publico_alvo", "objetivos", "personagens", "apresentacao"])

for i, etapa in enumerate(etapas):
    with progress_cols[i]:
        st.markdown(f"**{etapa['icone']} {etapa['titulo']}**")

st.divider()

st.header(f"{etapas[0]['icone']} {t('stage')} 1: {etapas[0]['titulo']}")
st.info(f"*{etapas[0]['descricao']}*")

col_nome, col_desc, col_key = st.columns(3)
with col_nome:
    st.session_state.nome_projeto = st.text_input(t("project_name"), value=st.session_state.nome_projeto, placeholder=t("project_name_ph"))
with col_desc:
    st.session_state.descricao_projeto = st.text_input(t("description"), value=st.session_state.descricao_projeto, placeholder=t("description_ph"))
with col_key:
    st.session_state.key_user = st.text_input(t("key_user"), value=st.session_state.key_user, placeholder=t("key_user_ph"))

st.markdown(f"**{t('timeline')}**")
col_t1, col_t2, col_t3, col_t4 = st.columns(4)
with col_t1:
    st.session_state.timeline_inicio = st.text_input(t("start"), value=st.session_state.timeline_inicio, placeholder=t("start_ph"))
with col_t2:
    st.session_state.timeline_mvp = st.text_input(t("mvp"), value=st.session_state.timeline_mvp, placeholder=t("mvp_ph"))
with col_t3:
    st.session_state.timeline_producao = st.text_input(t("production"), value=st.session_state.timeline_producao, placeholder=t("production_ph"))
with col_t4:
    phases = t("phases")
    current_phase = st.session_state.timeline_fase_atual
    phase_index = 0
    if current_phase in phases:
        phase_index = phases.index(current_phase)
    st.session_state.timeline_fase_atual = st.selectbox(t("current_phase"), options=phases, index=phase_index)

st.divider()

st.header(f"{etapas[1]['icone']} {t('stage')} 2: {etapas[1]['titulo']}")
st.info(f"*{etapas[1]['descricao']}*")

col1, col2 = st.columns(2)
with col1:
    st.markdown(f"**{t('explore_data')}**")
    st.caption(t("explore_data_help"))
    try:
        databases = get_databases()
        selected_dbs = st.multiselect(
            "Databases",
            options=databases,
            default=st.session_state.databases_selecionados,
            key="db_selector"
        )
        st.session_state.databases_selecionados = selected_dbs

        if selected_dbs:
            for db in selected_dbs:
                with st.expander(f"📂 {db}", expanded=True):
                    col_add_db, _ = st.columns([3, 7])
                    with col_add_db:
                        if st.button(f"{t('add')} {db}", key=f"add_db_{db}"):
                            item = f"Database: {db}"
                            if item not in st.session_state.dados:
                                st.session_state.dados.append(item)
                                st.experimental_rerun()

                    try:
                        schemas = get_schemas(db)
                        selected_schemas = st.multiselect(
                            t("schemas_in").format(db=db),
                            options=schemas,
                            key=f"schemas_{db}"
                        )

                        for schema in selected_schemas:
                            st.markdown(f"**📁 {db}.{schema}**")
                            col_add_schema, _ = st.columns([3, 7])
                            with col_add_schema:
                                if st.button(t("add_schema"), key=f"add_schema_{db}_{schema}"):
                                    item = f"Schema: {db}.{schema}"
                                    if item not in st.session_state.dados:
                                        st.session_state.dados.append(item)
                                        st.experimental_rerun()

                            try:
                                tables = get_tables(db, schema)
                                if tables:
                                    selected_tables = st.multiselect(
                                        t("tables_in").format(db=db, schema=schema),
                                        options=tables,
                                        key=f"tables_{db}_{schema}"
                                    )
                                    if selected_tables:
                                        if st.button(t("add_tables").format(n=len(selected_tables)), key=f"add_tables_{db}_{schema}"):
                                            for tbl in selected_tables:
                                                item = f"Tabela: {db}.{schema}.{tbl}"
                                                if item not in st.session_state.dados:
                                                    st.session_state.dados.append(item)
                                            st.experimental_rerun()
                                else:
                                    st.caption(t("no_tables"))
                            except Exception:
                                st.caption(t("error_tables"))
                    except Exception:
                        st.caption(t("error_schemas"))
    except Exception as e:
        st.warning(t("error_databases").format(e=e))

    st.markdown("---")
    render_dynamic_section(t("data_sources"), "dados", t("data_sources_ph"), t("data_sources_help"))

with col2:
    render_dynamic_section(t("analyses"), "analises", t("analyses_ph"), t("analyses_help"))

st.divider()

st.header(f"{etapas[2]['icone']} {t('stage')} 3: {etapas[2]['titulo']}")
st.info(f"*{etapas[2]['descricao']}*")

col1, col2 = st.columns(2)
with col1:
    render_dynamic_section(t("motivations"), "motivacoes", t("motivations_ph"), t("motivations_help"))
with col2:
    render_dynamic_section(t("arguments"), "argumentos", t("arguments_ph"), t("arguments_help"))

st.divider()

st.header(f"{etapas[3]['icone']} {t('stage')} 4: {etapas[3]['titulo']}")
st.info(f"*{etapas[3]['descricao']}*")

col1, col2 = st.columns(2)
with col1:
    render_dynamic_section(t("audience"), "publico_alvo", t("audience_ph"), t("audience_help"))
with col2:
    render_dynamic_section(t("characters"), "personagens", t("characters_ph"), t("characters_help"))

st.divider()

st.header(f"{etapas[4]['icone']} {t('stage')} 5: {etapas[4]['titulo']}")
st.info(f"*{etapas[4]['descricao']}*")

col1, col2 = st.columns(2)
with col1:
    render_dynamic_section(t("objectives"), "objetivos", t("objectives_ph"), t("objectives_help"))
with col2:
    render_dynamic_section(t("presentation"), "apresentacao", t("presentation_ph"), t("presentation_help"))

st.divider()

render_dynamic_section(t("visual_refs"), "imagens_referencia", t("visual_refs_ph"), t("visual_refs_help"))

st.divider()

st.header(f"{etapas[5]['icone']} {t('stage')} 6: {etapas[5]['titulo']}")
st.info(f"*{etapas[5]['descricao']}*")

col1, col2 = st.columns(2)
with col1:
    st.markdown(f"**{t('cortex_agents')}**")
    st.caption(t("cortex_agents_help"))
    try:
        agents = get_cortex_agents()
        agent_opcoes = {a["nome"]: f"{a['nome']} - {(a['comment'] or '')[:60]}..." if a.get("comment") else a["nome"] for a in agents}
        st.session_state.agentes_selecionados = st.multiselect(
            t("agents"),
            options=list(agent_opcoes.keys()),
            default=[a for a in st.session_state.agentes_selecionados if a in agent_opcoes],
            format_func=lambda x: agent_opcoes[x],
            key="agents_selector"
        )
    except Exception as e:
        st.warning(t("error_agents").format(e=e))

with col2:
    st.markdown(f"**{t('semantic_views')}**")
    st.caption(t("semantic_views_help"))
    try:
        views = get_semantic_views()
        view_opcoes = {v["nome"]: f"{v['nome']} - {(v['comment'] or '')[:60]}..." if v.get("comment") else v["nome"] for v in views}
        st.session_state.semantic_views_selecionadas = st.multiselect(
            "Semantic Views",
            options=list(view_opcoes.keys()),
            default=[v for v in st.session_state.semantic_views_selecionadas if v in view_opcoes],
            format_func=lambda x: view_opcoes[x],
            key="sv_selector"
        )
    except Exception as e:
        st.warning(t("error_sv").format(e=e))

st.markdown("---")
st.markdown(f"**{t('skills_title')}**")
st.caption(t("skills_help"))

col_skill_nome, col_skill_btn = st.columns([4, 1])
with col_skill_nome:
    skill_nome = st.text_input(t("skill_name"), key="new_skill_nome", placeholder=t("skill_name_ph"))
with col_skill_btn:
    st.markdown("<br>", unsafe_allow_html=True)
    add_skill_btn = st.button(t("add_skill"), key="btn_add_skill", use_container_width=True)

skill_conteudo = st.text_area(t("skill_content"), key="new_skill_conteudo", placeholder=t("skill_content_ph"), height=150)

if add_skill_btn and skill_nome and skill_conteudo:
    st.session_state.skills_files.append({"nome": skill_nome, "conteudo": skill_conteudo})
    st.experimental_rerun()

if st.session_state.skills_files:
    with st.expander(t("skills_loaded").format(n=len(st.session_state.skills_files))):
        for i, skill in enumerate(st.session_state.skills_files):
            col_sk, col_rm = st.columns([10, 1])
            with col_sk:
                st.markdown(f"**{skill['nome']}** ({len(skill['conteudo'])} chars)")
            with col_rm:
                if st.button("✕", key=f"rm_skill_{i}", help=t("remove_skill")):
                    st.session_state.skills_files.pop(i)
                    st.experimental_rerun()

st.markdown("---")
st.markdown(f"**{t('tech_rules_title')}**")
st.caption(t("tech_rules_help"))
st.session_state.regras_tecnicas = st.text_area(
    t("tech_rules"),
    value=st.session_state.regras_tecnicas,
    placeholder=t("tech_rules_ph"),
    height=150,
    key="regras_tecnicas_input"
)

st.divider()

st.header(t("forge_title"))
st.markdown(t("forge_subtitle"))

col_stats, col_generate = st.columns([3, 1])
with col_stats:
    st.metric(t("items_collected"), total_items)
    if total_items == 0:
        st.warning(t("warning_empty"))
    elif total_items < 5:
        st.info(t("info_few"))
    else:
        st.success(t("success_ready"))
with col_generate:
    generate_btn = st.button(t("forge_btn"), type="primary", use_container_width=True, disabled=(total_items == 0))

if generate_btn:
    prompt = generate_prompt()
    st.divider()
    st.subheader(t("scroll_generated"))
    st.caption(t("scroll_help"))
    st.code(prompt, language="markdown")

    st.download_button(
        t("download_md"),
        data=prompt,
        file_name=f"briefing_{st.session_state.nome_projeto.replace(' ', '_').lower() or 'projeto'}_{datetime.now().strftime('%Y%m%d')}.md",
        mime="text/markdown"
    )

    json_data = {
        "projeto": st.session_state.nome_projeto,
        "descricao": st.session_state.descricao_projeto,
        "key_user": st.session_state.key_user,
        "timeline": {
            "inicio": st.session_state.timeline_inicio,
            "mvp": st.session_state.timeline_mvp,
            "producao": st.session_state.timeline_producao,
            "fase_atual": st.session_state.timeline_fase_atual
        },
        "dados": st.session_state.dados,
        "databases_snowflake": st.session_state.databases_selecionados,
        "analises": st.session_state.analises,
        "motivacoes": st.session_state.motivacoes,
        "argumentos": st.session_state.argumentos,
        "publico_alvo": st.session_state.publico_alvo,
        "objetivos": st.session_state.objetivos,
        "personagens": st.session_state.personagens,
        "apresentacao": st.session_state.apresentacao,
        "imagens_referencia": st.session_state.imagens_referencia,
        "agentes_selecionados": st.session_state.agentes_selecionados,
        "semantic_views_selecionadas": st.session_state.semantic_views_selecionadas,
        "skills_files": [{"nome": s["nome"]} for s in st.session_state.skills_files],
        "data_criacao": datetime.now().isoformat()
    }

    st.download_button(
        t("download_json"),
        data=json.dumps(json_data, ensure_ascii=False, indent=2),
        file_name=f"caso_uso_{st.session_state.nome_projeto.replace(' ', '_').lower() or 'projeto'}_{datetime.now().strftime('%Y%m%d')}.json",
        mime="application/json"
    )
