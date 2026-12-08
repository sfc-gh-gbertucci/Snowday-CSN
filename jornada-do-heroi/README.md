# Hero's Journey - Use Case Discovery Tool

A Streamlit in Snowflake application that guides users through a structured **"Hero's Journey"** framework to document data use cases and automatically generate prompts for AI-powered prototype creation.

---

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Usage Guide](#usage-guide)
- [Example Workflow](#example-workflow)
- [Project Structure](#project-structure)

---

## Overview

The Hero's Journey app transforms the requirements gathering process into an engaging narrative experience. Users walk through 6 stages — inspired by Joseph Campbell's monomyth — to capture business needs, data sources, stakeholders, and technical specifications. The final output is a structured prompt ready to be fed into Cortex Code (or any LLM) to generate a working Streamlit prototype.

### Key Features

- **Guided Discovery**: 6-stage narrative framework for capturing use case requirements
- **Snowflake Catalog Explorer**: Browse databases, schemas, and tables interactively
- **Cortex Agent & Semantic View Integration**: Select available agents and semantic views from your account
- **Skills Injection**: Paste reference files (markdown, YAML) as additional context for the generated prompt
- **Persistence**: Save and load use cases to a Snowflake table
- **Prompt Generation**: Export a structured briefing as Markdown or JSON

---

## Architecture

```
┌─────────────────────────────────────────────┐
│          Streamlit in Snowflake              │
│                                             │
│  ┌─────────────────────────────────────┐    │
│  │  Hero's Journey UI (6 stages)       │    │
│  └──────────────┬──────────────────────┘    │
│                 │                            │
│  ┌──────────────▼──────────────────────┐    │
│  │  Snowpark Session                   │    │
│  │  - SHOW DATABASES/SCHEMAS/TABLES    │    │
│  │  - SHOW AGENTS IN ACCOUNT           │    │
│  │  - SHOW SEMANTIC VIEWS IN ACCOUNT   │    │
│  └──────────────┬──────────────────────┘    │
│                 │                            │
│  ┌──────────────▼──────────────────────┐    │
│  │  Persistence Table (configurable)   │    │
│  │  <DB>.<SCHEMA>.<TABLE>              │    │
│  └─────────────────────────────────────┘    │
└─────────────────────────────────────────────┘
```

---

## Prerequisites

- Snowflake account with Streamlit in Snowflake enabled
- A warehouse (e.g., `COMPUTE_WH`)
- Target database and schema for deployment (e.g., `DATAAPPS_DEV.DASH`)
- Snowflake CLI (`snow`) installed for deployment

---

## Installation

### 1. Configure your environment

Before deploying, update the following settings to match your Snowflake environment:

| Setting | File | Default Value | Description |
|---------|------|---------------|-------------|
| Persistence table | `streamlit_app.py` (line 35) | `DATAAPPS_DEV.DASH.JORNADA_HEROI_CASOS_DE_USO` | Fully qualified table name for saving use cases |
| Database | `snowflake.yml` | `DATAAPPS_DEV` | Target database for the Streamlit app |
| Schema | `snowflake.yml` | `DASH` | Target schema for the Streamlit app |
| Warehouse | `snowflake.yml` | `COMPUTE_WH` | Warehouse used to run queries |
| App name | `snowflake.yml` | `JORNADA_HEROI` | Name of the Streamlit app in Snowflake |

### 2. Create the persistence table

Run the SQL below in your Snowflake account. Replace `<DATABASE>`, `<SCHEMA>`, and `<TABLE_NAME>` with your preferred location:

```sql
CREATE TABLE IF NOT EXISTS <DATABASE>.<SCHEMA>.<TABLE_NAME> (
    ID NUMBER AUTOINCREMENT,
    NOME_PROJETO VARCHAR,
    DESCRICAO VARCHAR,
    DADOS_JSON VARIANT,
    CRIADO_POR VARCHAR DEFAULT CURRENT_USER(),
    CRIADO_EM TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    ATUALIZADO_EM TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);
```

> **Example** using the default values:
> ```sql
> CREATE TABLE IF NOT EXISTS DATAAPPS_DEV.DASH.JORNADA_HEROI_CASOS_DE_USO (
>     ID NUMBER AUTOINCREMENT,
>     NOME_PROJETO VARCHAR,
>     DESCRICAO VARCHAR,
>     DADOS_JSON VARIANT,
>     CRIADO_POR VARCHAR DEFAULT CURRENT_USER(),
>     CRIADO_EM TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
>     ATUALIZADO_EM TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
> );
> ```

Then update the `TABELA_CASOS` variable in `streamlit_app.py` to point to your table:

```python
TABELA_CASOS = "<DATABASE>.<SCHEMA>.<TABLE_NAME>"
```

### 3. Update `snowflake.yml`

Edit `snowflake.yml` to match your target environment:

```yaml
definition_version: 2
entities:
  jornada_heroi:
    type: streamlit
    identifier:
      name: <YOUR_APP_NAME>
      database: <YOUR_DATABASE>
      schema: <YOUR_SCHEMA>
    query_warehouse: <YOUR_WAREHOUSE>
    main_file: streamlit_app.py
    artifacts:
      - streamlit_app.py
```

### 4. Deploy with Snowflake CLI

```bash
cd heros-journey
snow streamlit deploy --replace
```

### 5. Alternative: Manual deploy via Snowsight

1. Go to Snowsight > Streamlit
2. Create a new Streamlit app in your target database/schema
3. Paste the contents of `streamlit_app.py`
4. Set the warehouse accordingly

---

## Usage Guide

### Stage 1: The Ordinary World

Define the project basics:
- **Project Name**: A descriptive name for the use case
- **Description**: One-line summary of what the project aims to achieve
- **Key-User**: The business owner or champion
- **Timeline**: Start date, MVP delivery, production go-live, and current phase

### Stage 2: The Call to Adventure

Identify your data sources:
- Browse Snowflake databases, schemas, and tables using the interactive explorer
- Add external data sources manually (APIs, CSVs, etc.)
- Define the analyses and questions the solution must answer

### Stage 3: The Challenges

Document the pain points:
- **Motivations**: Why is this initiative important now?
- **Arguments**: What are the current problems (the "dragons" to slay)?

### Stage 4: The Allies

Identify stakeholders:
- **Target Audience**: Who benefits from the solution?
- **Characters**: Who are the actual users?

### Stage 5: The Elixir

Define the desired outcome:
- **Objectives**: Concrete goals the solution must achieve
- **Presentation Format**: How should the solution be delivered?
- **Visual References**: Links or descriptions of existing dashboards for inspiration

### Stage 6: The Arsenal

Add technical specifications:
- **Cortex Agents**: Select available agents from your account
- **Semantic Views**: Select semantic views for context
- **Skills**: Paste reference files (e.g., coding guidelines, domain knowledge)
- **Technical Rules**: Joins, filters, naming conventions, etc.

### Generate the Prototype

Click **"Forge Prototype"** to generate:
- A structured Markdown prompt ready for Cortex Code
- A downloadable `.md` file
- A downloadable `.json` with structured data

---

## Example Workflow

1. **Open the app** in Snowsight
2. **Stage 1**: Name the project "Unified Sales Dashboard", set key-user to "Maria - Commercial Director"
3. **Stage 2**: Select the `ANALYTICS` database, browse to `SALES` schema, add tables `F_ORDERS`, `D_CUSTOMERS`, `D_PRODUCTS`
4. **Stage 3**: Add motivations like "Replace 5 spreadsheets with a single source of truth" and arguments like "Teams spend 4h/week consolidating data manually"
5. **Stage 4**: Set audience to "Executive leadership, Regional managers" and characters to "Sales VPs, Performance analysts"
6. **Stage 5**: Objectives: "Real-time KPIs, self-service filtering, automated alerts". Format: "Streamlit multi-page app with Cortex AI insights"
7. **Stage 6**: Select a Cortex Agent for natural language queries, add a semantic view for the sales domain
8. **Click "Forge Prototype"** → Copy the generated prompt into Cortex Code
9. **Cortex Code generates** a working Streamlit app based on your briefing

---

## Project Structure

```
heros-journey/
├── snowflake.yml          # Snowflake CLI deployment config
├── pyproject.toml         # Python project metadata
├── streamlit_app.py       # Main application code
└── README.md              # This file
```

---

# Jornada do Herói - Ferramenta de Discovery de Casos de Uso

Uma aplicação Streamlit in Snowflake que guia usuários por um framework estruturado da **"Jornada do Herói"** para documentar casos de uso de dados e gerar automaticamente prompts para criação de protótipos com IA.

---

## Índice

- [Visão Geral](#visão-geral)
- [Arquitetura](#arquitetura)
- [Pré-requisitos](#pré-requisitos)
- [Instalação](#instalação)
- [Guia de Uso](#guia-de-uso)
- [Exemplo de Fluxo](#exemplo-de-fluxo)
- [Estrutura do Projeto](#estrutura-do-projeto)

---

## Visão Geral

O app Jornada do Herói transforma o processo de levantamento de requisitos em uma experiência narrativa engajadora. Os usuários percorrem 6 etapas — inspiradas no monomito de Joseph Campbell — para capturar necessidades de negócio, fontes de dados, stakeholders e especificações técnicas. O resultado final é um prompt estruturado pronto para ser usado no Cortex Code (ou qualquer LLM) para gerar um protótipo funcional em Streamlit.

### Funcionalidades Principais

- **Discovery Guiado**: Framework narrativo de 6 etapas para captura de requisitos
- **Explorador do Catálogo Snowflake**: Navegue databases, schemas e tabelas interativamente
- **Integração com Cortex Agents e Semantic Views**: Selecione agentes e views semânticas disponíveis na conta
- **Injeção de Skills**: Cole arquivos de referência (markdown, YAML) como contexto adicional
- **Persistência**: Salve e carregue casos de uso em tabela Snowflake
- **Geração de Prompt**: Exporte um briefing estruturado em Markdown ou JSON

---

## Arquitetura

```
┌─────────────────────────────────────────────┐
│          Streamlit in Snowflake              │
│                                             │
│  ┌─────────────────────────────────────┐    │
│  │  UI Jornada do Herói (6 etapas)     │    │
│  └──────────────┬──────────────────────┘    │
│                 │                            │
│  ┌──────────────▼──────────────────────┐    │
│  │  Snowpark Session                   │    │
│  │  - SHOW DATABASES/SCHEMAS/TABLES    │    │
│  │  - SHOW AGENTS IN ACCOUNT           │    │
│  │  - SHOW SEMANTIC VIEWS IN ACCOUNT   │    │
│  └──────────────┬──────────────────────┘    │
│                 │                            │
│  ┌──────────────▼──────────────────────┐    │
│  │  Tabela de Persistência             │    │
│  │  (configurável)                     │    │
│  │  <DB>.<SCHEMA>.<TABELA>             │    │
│  └─────────────────────────────────────┘    │
└─────────────────────────────────────────────┘
```

---

## Pré-requisitos

- Conta Snowflake com Streamlit in Snowflake habilitado
- Um warehouse (ex: `COMPUTE_WH`)
- Database e schema de destino para deploy (ex: `DATAAPPS_DEV.DASH`)
- Snowflake CLI (`snow`) instalado para deploy

---

## Instalação

### 1. Configure seu ambiente

Antes do deploy, atualize as seguintes configurações para o seu ambiente Snowflake:

| Configuração | Arquivo | Valor Padrão | Descrição |
|--------------|---------|--------------|----------|
| Tabela de persistência | `streamlit_app.py` (linha 35) | `DATAAPPS_DEV.DASH.JORNADA_HEROI_CASOS_DE_USO` | Nome fully qualified da tabela para salvar casos de uso |
| Database | `snowflake.yml` | `DATAAPPS_DEV` | Database de destino do app Streamlit |
| Schema | `snowflake.yml` | `DASH` | Schema de destino do app Streamlit |
| Warehouse | `snowflake.yml` | `COMPUTE_WH` | Warehouse usado para executar queries |
| Nome do app | `snowflake.yml` | `JORNADA_HEROI` | Nome do app Streamlit no Snowflake |

### 2. Criar a tabela de persistência

Execute o SQL abaixo na sua conta Snowflake. Substitua `<DATABASE>`, `<SCHEMA>` e `<TABLE_NAME>` pela localização desejada:

```sql
CREATE TABLE IF NOT EXISTS <DATABASE>.<SCHEMA>.<TABLE_NAME> (
    ID NUMBER AUTOINCREMENT,
    NOME_PROJETO VARCHAR,
    DESCRICAO VARCHAR,
    DADOS_JSON VARIANT,
    CRIADO_POR VARCHAR DEFAULT CURRENT_USER(),
    CRIADO_EM TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    ATUALIZADO_EM TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);
```

> **Exemplo** usando os valores padrão:
> ```sql
> CREATE TABLE IF NOT EXISTS DATAAPPS_DEV.DASH.JORNADA_HEROI_CASOS_DE_USO (
>     ID NUMBER AUTOINCREMENT,
>     NOME_PROJETO VARCHAR,
>     DESCRICAO VARCHAR,
>     DADOS_JSON VARIANT,
>     CRIADO_POR VARCHAR DEFAULT CURRENT_USER(),
>     CRIADO_EM TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
>     ATUALIZADO_EM TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
> );
> ```

Depois atualize a variável `TABELA_CASOS` no `streamlit_app.py` para apontar para sua tabela:

```python
TABELA_CASOS = "<DATABASE>.<SCHEMA>.<TABLE_NAME>"
```

### 3. Atualizar `snowflake.yml`

Edite o `snowflake.yml` para refletir seu ambiente:

```yaml
definition_version: 2
entities:
  jornada_heroi:
    type: streamlit
    identifier:
      name: <NOME_DO_APP>
      database: <SEU_DATABASE>
      schema: <SEU_SCHEMA>
    query_warehouse: <SEU_WAREHOUSE>
    main_file: streamlit_app.py
    artifacts:
      - streamlit_app.py
```

### 4. Deploy com Snowflake CLI

```bash
cd heros-journey
snow streamlit deploy --replace
```

### 5. Alternativa: Deploy manual via Snowsight

1. Acesse Snowsight > Streamlit
2. Crie um novo app Streamlit no database/schema desejado
3. Cole o conteúdo de `streamlit_app.py`
4. Configure o warehouse adequadamente

---

## Guia de Uso

### Etapa 1: O Mundo Comum

Defina o básico do projeto:
- **Nome do Projeto**: Nome descritivo para o caso de uso
- **Descrição**: Resumo em uma linha do objetivo
- **Key-User**: O dono ou champion do negócio
- **Timeline**: Data de início, entrega MVP, go-live em produção e fase atual

### Etapa 2: O Chamado à Aventura

Identifique suas fontes de dados:
- Navegue databases, schemas e tabelas do Snowflake pelo explorador interativo
- Adicione fontes externas manualmente (APIs, CSVs, etc.)
- Defina as análises e perguntas que a solução deve responder

### Etapa 3: Os Desafios

Documente as dores:
- **Motivações**: Por que esta iniciativa é importante agora?
- **Argumentos**: Quais são os problemas atuais (os "dragões" a derrotar)?

### Etapa 4: Os Aliados

Identifique os stakeholders:
- **Público-Alvo**: Quem se beneficia da solução?
- **Personagens**: Quem são os usuários reais?

### Etapa 5: O Elixir

Defina o resultado desejado:
- **Objetivos**: Metas concretas que a solução deve atingir
- **Formato de Apresentação**: Como a solução deve ser entregue?
- **Referências Visuais**: Links ou descrições de dashboards existentes para inspiração

### Etapa 6: O Arsenal

Adicione especificações técnicas:
- **Cortex Agents**: Selecione agentes disponíveis na conta
- **Semantic Views**: Selecione views semânticas para contexto
- **Skills**: Cole arquivos de referência (guidelines de código, conhecimento de domínio)
- **Regras Técnicas**: Joins, filtros, convenções de nomenclatura, etc.

### Gerar o Protótipo

Clique em **"Forjar Protótipo"** para gerar:
- Um prompt Markdown estruturado pronto para o Cortex Code
- Um arquivo `.md` para download
- Um arquivo `.json` com dados estruturados

---

## Exemplo de Fluxo

1. **Abra o app** no Snowsight
2. **Etapa 1**: Nomeie o projeto "Dashboard Unificado de Vendas", defina key-user como "Maria - Diretora Comercial"
3. **Etapa 2**: Selecione o database `ANALYTICS`, navegue até o schema `VENDAS`, adicione as tabelas `F_PEDIDOS`, `D_CLIENTES`, `D_PRODUTOS`
4. **Etapa 3**: Adicione motivações como "Substituir 5 planilhas por uma fonte única da verdade" e argumentos como "Times gastam 4h/semana consolidando dados manualmente"
5. **Etapa 4**: Defina público como "Alta liderança, Gerentes regionais" e personagens como "VPs de Vendas, Analistas de performance"
6. **Etapa 5**: Objetivos: "KPIs em tempo real, filtros self-service, alertas automáticos". Formato: "App Streamlit multi-página com insights Cortex AI"
7. **Etapa 6**: Selecione um Cortex Agent para queries em linguagem natural, adicione uma semantic view do domínio de vendas
8. **Clique "Forjar Protótipo"** → Copie o prompt gerado no Cortex Code
9. **O Cortex Code gera** um app Streamlit funcional baseado no seu briefing

---

## Estrutura do Projeto

```
heros-journey/
├── snowflake.yml          # Configuração de deploy Snowflake CLI
├── pyproject.toml         # Metadados do projeto Python
├── streamlit_app.py       # Código principal da aplicação
└── README.md              # Este arquivo
```
