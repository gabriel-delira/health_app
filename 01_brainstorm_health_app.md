# Brainstorm — Health App (Diagnóstico Diferencial)

Data: 2026-05-01
Status: Fase de ideação

---

## Contexto / Motivação

Ideia da namorada de Gabriel. Um médico clínico recebe um paciente com uma série de sintomas e sinais, e o app vai listando em tempo real as doenças possíveis. No futuro, exibe também a probabilidade de cada diagnóstico conforme dados históricos são acumulados.

**Terminologia adotada (médica):**
- **Sintoma**: subjetivo, relatado pelo paciente (dor, tontura, náusea, etc.)
- **Sinal**: objetivo, medido pelo médico (PA, FC, SpO2, temperatura, etc.)

---

## Conceito Central

```
Médico insere → sintomas + sinais do paciente
                          ↓
              App processa via LLM / banco de dados
                          ↓
         Lista de diagnósticos diferenciais possíveis
         (+ probabilidade no futuro, quando houver dados)
```

---

## Público-alvo

- **Fase inicial**: médicos clínicos e estudantes de medicina
- **Fora do escopo inicial**: leigos (terminologia e uso pressupõem formação médica)

---

## Plataforma

- **Mobile** (Flutter)
- Backend leve para intermediar chamadas de API e futuramente gerenciar o banco de dados próprio

---

## Estratégia de IA / Dados

### Fase 1 — MVP (LLM puro)
Usar API de LLM para gerar os diagnósticos diferenciais. Os sintomas e sinais do paciente são enviados como prompt estruturado e o modelo retorna uma lista de hipóteses diagnósticas em JSON.

### Fase 2 — Híbrido
À medida que consultas são realizadas e casos validados pelos médicos, alimentar um banco de dados próprio. A consulta passa a priorizar o banco local e recorre à LLM apenas para casos sem correspondência (doenças raras, combinações incomuns).

### Fase 3 — Banco próprio dominante + probabilidades
Com volume de dados suficiente, introduzir probabilidades estatísticas baseadas nos casos reais acumulados.

---

## Comparativo de APIs de LLM

> Base de cálculo: ~800 tokens input + 400 tokens output por consulta (prompt médico + lista de diagnósticos)

### 🟣 Anthropic (Claude)

| Modelo | Input ($/1M) | Output ($/1M) | Custo/consulta | Qualidade médica | Free tier |
|---|---|---|---|---|---|
| Haiku 4.5 | $1,00 | $5,00 | ~$0,0028 | ⭐⭐⭐ | Não (só $5 trial) |
| Sonnet 4.6 | $3,00 | $15,00 | ~$0,0084 | ⭐⭐⭐⭐⭐ | Não (só $5 trial) |
| Opus 4.7 | $5,00 | $25,00 | ~$0,014 | ⭐⭐⭐⭐⭐ | Não (só $5 trial) |

### 🟢 OpenAI

| Modelo | Input ($/1M) | Output ($/1M) | Custo/consulta | Qualidade médica | Free tier |
|---|---|---|---|---|---|
| GPT-4.1 nano | $0,10 | $0,40 | ~$0,00024 | ⭐⭐ | Não (só $5 trial) |
| GPT-4o mini *(legacy)* | $0,15 | $0,60 | ~$0,00036 | ⭐⭐⭐ | Não |
| GPT-5.4 nano | $0,20 | $1,25 | ~$0,00066 | ⭐⭐⭐ | Não |
| GPT-4.1 mini | $0,40 | $1,60 | ~$0,00096 | ⭐⭐⭐ | Não |
| GPT-5.4 mini | $0,75 | $4,50 | ~$0,0024 | ⭐⭐⭐⭐ | Não |
| o4-mini *(reasoning)* | $1,10 | $4,40 | ~$0,0026 | ⭐⭐⭐⭐⭐ | Não |
| GPT-4.1 | $2,00 | $8,00 | ~$0,0048 | ⭐⭐⭐⭐ | Não |
| o3 *(reasoning)* | $2,00 | $8,00 | ~$0,0048 | ⭐⭐⭐⭐⭐ | Não |
| GPT-4o *(legacy)* | $2,50 | $10,00 | ~$0,006 | ⭐⭐⭐⭐ | Não |
| GPT-5.4 | $2,50 | $15,00 | ~$0,008 | ⭐⭐⭐⭐⭐ | Não |

### 🔵 Google (Gemini)

| Modelo | Input ($/1M) | Output ($/1M) | Custo/consulta | Qualidade médica | Free tier |
|---|---|---|---|---|---|
| Gemini 2.5 Flash-Lite | $0,10 | $0,40 | ~$0,00024 | ⭐⭐⭐ | ✅ 1.000 req/dia |
| Gemini 2.5 Flash | $0,30 | $2,50 | ~$0,00124 | ⭐⭐⭐⭐ | ✅ 1.000 req/dia |
| Gemini 2.5 Pro | $1,25 | $10,00 | ~$0,005 | ⭐⭐⭐⭐⭐ | ✅ limitado |

---

## Estratégia de API — Decisão

### Fase MVP: Gemini 2.5 Flash (free tier)
- **Free tier real e permanente**: até 1.000 requisições/dia sem custo
- **Qualidade**: ⭐⭐⭐⭐ — capacidade de *thinking* (raciocínio passo a passo), adequada para correlação clínica
- Permite validar o produto sem custo de API
- Limite de 1.000 req/dia é mais do que suficiente para MVP e fase de testes

### Fase Produção: Claude Sonnet 4.6
- **Melhor raciocínio clínico** entre os modelos mid-tier
- **Prompt caching** da Anthropic: system prompt médico cacheado com 90% de desconto, reduzindo custo real para ~$0,004–0,005/consulta
- Migração justificada quando o volume de usuários tornar o custo relevante

### Implementação: dual-provider
O código será desenvolvido com **abstração de provider** — uma interface única de LLM que permite chavear entre Gemini e Claude (ou qualquer outro) via configuração, sem alterar a lógica da aplicação.

```
config.yaml / .env
  └── LLM_PROVIDER=gemini   ← muda para "claude" quando quiser
  └── LLM_MODEL=gemini-2.5-flash
  └── GEMINI_API_KEY=...
  └── CLAUDE_API_KEY=...
```

---

## Comparativo de Arquitetura Backend

### Serverless vs. Servidor dedicado

Para o perfil do app (poucos requests no MVP, bottleneck sempre no LLM, sem estado local), **serverless é a escolha natural**.

| Critério | Serverless | Servidor dedicado |
|---|---|---|
| Custo MVP | Praticamente zero (free tiers) | Mínimo ~$5-10/mês |
| Ops / manutenção | Zero | Patching, uptime, monitoramento |
| Escalabilidade | Automática | Manual (ou paga por auto-scaling) |
| Cold start | Baixo (especialmente em Go) | N/A |
| Controle | Menor | Total |
| DB connection pooling (Fase 2) | Requer RDS Proxy ou Neon/PlanetScale | Nativo |

**Decisão: serverless** — custo zero no MVP e sem overhead operacional.

### Comparativo de plataformas serverless

| Plataforma | Cold start (Go) | Free tier | Observação |
|---|---|---|---|
| **AWS Lambda** | ~5-10ms | 1M req/mês + 400k GB-s/mês | Suporte nativo a Go, ecossistema AWS completo |
| **Vercel Functions** | ~10ms | Generoso | Deploy simples via GitHub |
| **Google Cloud Run** | ~50ms (container) | 2M req/mês | Containerizado, mais controle |

**Decisão: AWS Lambda** — free tier mais amplo, suporte nativo a Go, e ecossistema robusto para a Fase 2 (banco de dados, filas, etc.).

---

### Comparativo de linguagens para o backend

O bottleneck do app é sempre o LLM (2-5s) — performance do servidor é irrelevante na prática. A escolha foi feita com base em experiência do time e adequação ao deploy serverless.

| Runtime | RAM típica | TypeScript nativo | Cold start | Performance | Observação |
|---|---|---|---|---|---|
| **Go** | ~10-15MB | ❌ (tipagem própria) | ~5-10ms | ⭐⭐⭐⭐⭐ | Binário único, cold start mínimo em Lambda |
| Bun | ~20-30MB | ✅ | ~50ms | ⭐⭐⭐⭐⭐ | Drop-in Node.js, TypeScript nativo |
| Node.js + Fastify | ~50MB | ⚠️ compila | ~200ms | ⭐⭐⭐⭐ | Mais familiar, ecossistema maior |
| Deno | ~30MB | ✅ | ~100ms | ⭐⭐⭐⭐ | Mais seguro, ecossistema menor |
| Rust + Axum | ~5MB | ❌ | ~1ms | ⭐⭐⭐⭐⭐ | Máxima performance, curva íngreme |

**Decisão: Go** — Gabriel tem 1 ano de experiência, cold start mínimo no Lambda, binário único sem dependências de runtime, e SDKs oficiais disponíveis para Gemini (`google.golang.org/genai`) e Claude (`github.com/anthropics/anthropic-sdk-go`).

---

## Modelo de Dados (Banco de Dados)

### Princípio: zero dado de paciente

Por LGPD, o banco nunca armazena nome, CPF, data de nascimento ou qualquer dado que identifique o paciente. Só achados clínicos anonimizados.

Sem tabela de `doctors` no MVP — o `doctor_id` não entra em nenhuma conta do modelo probabilístico. Autenticação e histórico por médico são features futuras.

### Tabelas

#### `symptoms` — catálogo de sintomas
```sql
CREATE TABLE symptoms (
    id             SERIAL PRIMARY KEY,
    name           VARCHAR(200) NOT NULL UNIQUE, -- "Dor torácica em aperto"
    category       VARCHAR(100),                 -- "Cardiovascular", "Respiratório"
    pending_review BOOLEAN DEFAULT FALSE,        -- true se criado por input do médico
    created_at     TIMESTAMP DEFAULT NOW()
);
```

#### `signs` — catálogo de sinais
```sql
CREATE TABLE signs (
    id             SERIAL PRIMARY KEY,
    name           VARCHAR(100) NOT NULL UNIQUE, -- "Pressão arterial", "SpO2"
    unit           VARCHAR(20),                  -- "mmHg", "%", "°C", "bpm"
    category       VARCHAR(100),
    pending_review BOOLEAN DEFAULT FALSE,
    created_at     TIMESTAMP DEFAULT NOW()
);
```

#### `diseases` — catálogo de doenças
```sql
CREATE TABLE diseases (
    id             SERIAL PRIMARY KEY,
    name           VARCHAR(200) NOT NULL,
    icd10_code     VARCHAR(10),   -- "B57" (Chagas), "I21" (SCA)
    description    TEXT,
    pending_review BOOLEAN DEFAULT FALSE,
    created_at     TIMESTAMP DEFAULT NOW()
);
```

#### `cases` — consulta (coração do sistema)
```sql
CREATE TABLE cases (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    llm_provider         VARCHAR(20) NOT NULL,  -- "gemini" | "claude"
    llm_model            VARCHAR(50) NOT NULL,  -- "gemini-2.5-flash"
    created_at           TIMESTAMP DEFAULT NOW(),
    confirmed_disease_id INTEGER REFERENCES diseases(id), -- NULL até o médico confirmar
    confirmed_at         TIMESTAMP
);
```

> `confirmed_disease_id` é o **label** do dataset de treinamento. Começa `NULL` e é preenchido quando o médico confirma o diagnóstico real.

#### `case_symptoms` — sintomas de uma consulta
```sql
CREATE TABLE case_symptoms (
    id         SERIAL PRIMARY KEY,
    case_id    UUID    NOT NULL REFERENCES cases(id),
    symptom_id INTEGER NOT NULL REFERENCES symptoms(id)
);
```

#### `case_signs` — sinais de uma consulta
```sql
CREATE TABLE case_signs (
    id            SERIAL PRIMARY KEY,
    case_id       UUID    NOT NULL REFERENCES cases(id),
    sign_id       INTEGER NOT NULL REFERENCES signs(id),
    value         VARCHAR(50) NOT NULL,  -- "160/100 mmHg", "38.5°C"
    numeric_value DECIMAL(10,2)          -- valor parseado para queries estatísticas
);
```

#### `case_suggested_diagnoses` — o que a LLM sugeriu
```sql
CREATE TABLE case_suggested_diagnoses (
    id              SERIAL PRIMARY KEY,
    case_id         UUID    NOT NULL REFERENCES cases(id),
    disease_id      INTEGER NOT NULL REFERENCES diseases(id),
    rank            SMALLINT NOT NULL,  -- posição na lista (1 = mais provável)
    llm_description TEXT               -- explicação que a LLM deu
);
```

### Como o modelo probabilístico vai usar isso (Fase 3)

```sql
-- "Dado febre + esplenomegalia, qual a distribuição de diagnósticos confirmados?"
SELECT d.name,
       COUNT(*)                                          AS casos,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct
FROM cases c
JOIN case_symptoms cs1 ON cs1.case_id = c.id AND cs1.symptom_id = 42  -- febre
JOIN case_symptoms cs2 ON cs2.case_id = c.id AND cs2.symptom_id = 17  -- esplenomegalia
JOIN diseases d ON d.id = c.confirmed_disease_id
WHERE c.confirmed_disease_id IS NOT NULL
GROUP BY d.name
ORDER BY casos DESC;
```

### Evolução futura

Quando quiser incluir login e histórico por médico, basta adicionar:

```sql
CREATE TABLE doctors (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    external_id VARCHAR(128) UNIQUE NOT NULL, -- uid do Firebase Auth / Auth0
    created_at  TIMESTAMP DEFAULT NOW()
);

ALTER TABLE cases ADD COLUMN doctor_id UUID REFERENCES doctors(id);
```

Zero impacto nas tabelas existentes.

---

## Roadmap de UI/UX — Tela de Input

### Conceito original (wireframe)

O médico vê uma tela dividida em três áreas:
- **Corpo humano** (esquerda) — modelo com cores indicando gravidade/localização dos achados
- **Sinais** (direita superior) — painel de sinais objetivos
- **Sintomas** (direita inferior) — painel de sintomas subjetivos
- **Lista de doenças** (rodapé) — resultado do diferencial, atualizado em tempo real

A cor no corpo indica gravidade do sinal ou sintoma naquela região (ex: vermelho = crítico, amarelo = moderado).

### Análise de viabilidade por versão

| Versão | UI | Esforço | Valor clínico |
|---|---|---|---|
| **MVP (atual)** | Chips de texto para sintomas + campos nome/valor para sinais | Baixo | ⭐⭐⭐ |
| **V1.5** | Silhueta 2D (frente/costas) — toque para marcar região + slider de intensidade | Médio | ⭐⭐⭐⭐ |
| **V2** | Modelo 3D rotacionável com heatmap de gravidade | Alto | ⭐⭐⭐⭐⭐ |

### V1.5 — Silhueta 2D (planejado)

**Por que silhueta 2D resolve a maior parte do problema:**
- Localização anatômica é dado clínico real — "dor no hipocôndrio direito" vs "dor difusa" muda o diferencial
- Gravidade visual ajuda o médico a ver o quadro de relance
- Dado estruturado (região + intensidade) enriquece o prompt da LLM com mais precisão
- 80% do valor clínico do 3D com ~20% do esforço

**Fluxo planejado (V1.5):**
```
Médico toca região no corpo (ex: hipocôndrio direito)
    ↓
Bottom sheet abre: "Qual sintoma nessa região?"
    + campo de texto + slider de intensidade (1-10)
    ↓
Marcador colorido aparece no corpo (verde → amarelo → vermelho)
    ↓
Prompt para a LLM recebe: "Dor em hipocôndrio direito, intensidade 7/10"
```

**Regiões anatômicas mapeadas (proposta):**

```
Frente:               Costas:
┌─────────────┐       ┌─────────────┐
│  cabeça     │       │  cabeça     │
│  pescoço    │       │  cervical   │
│  tórax D/E  │       │  torácico D/E│
│  abd sup D/E│       │  lombar D/E │
│  abd inf D/E│       │  glúteo D/E │
│  MMSS D/E   │       │  MMSS D/E   │
│  MMII D/E   │       │  MMII D/E   │
└─────────────┘       └─────────────┘
```

**Impacto no banco de dados (migration adicional):**
```sql
ALTER TABLE case_symptoms
    ADD COLUMN body_region VARCHAR(50),   -- "abd_sup_direito", "torax_esquerdo"
    ADD COLUMN intensity   SMALLINT;      -- 1-10, null se não aplicável
```

**Implementação Flutter:**
- Usar `CustomPainter` ou SVG (via `flutter_svg`) com hitboxes por região
- Toggle frente/costas com animação flip
- `InteractiveViewer` para pinch zoom opcional

---

## Questões em Aberto

- [ ] Nome do app
- [ ] ~~Como estruturar o banco de dados de casos para a Fase 2?~~ → ver seção "Modelo de Dados"
- [ ] Médico pode validar/corrigir o diagnóstico sugerido? (feedback loop para treinar o banco)
- [ ] Suporte offline? (contextos sem internet — consultórios rurais)
- [ ] Qual o modelo de monetização? (freemium, assinatura, institucional?)
- [ ] Regulação: ANVISA / CFM têm exigências para apps de apoio à decisão clínica?
- [ ] Responsabilidade legal: como deixar claro que é ferramenta de apoio, não substituto do médico?
- [ ] Internacionalização desde o início ou foco no Brasil primeiro?

---

## Próximos Passos

1. ~~Definir plataforma~~ → **Flutter (mobile)**
2. ~~Escolher estratégia de IA~~ → **Gemini 2.5 Flash (MVP) → Claude Sonnet (produção)**
3. ~~Definir arquitetura do backend~~ → **Go + AWS Lambda**
4. ~~Montar plano de implementação do MVP~~ → ver `02_plano_implementacao.md`
5. ~~Desenhar modelo de dados~~ → ver seção "Modelo de Dados" acima
6. Definir nome do app
7. ~~Prototipar UI do fluxo principal~~ → MVP implementado, ver `front/health_app/`
8. Implementar V1.5 — silhueta 2D com regiões anatômicas clicáveis + intensidade
9. Implementar V2 — modelo 3D rotacionável com heatmap de gravidade
