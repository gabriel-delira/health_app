# Plano de Implementação — Health App MVP

Data: 2026-05-01
Status: Aprovado para execução

---

## Visão Geral

App mobile (Flutter) para apoio à decisão diagnóstica. O médico insere sintomas e sinais do paciente; o app retorna uma lista de diagnósticos diferenciais via LLM.

**Arquitetura:**

```
Flutter App (mobile)
       ↓ HTTP/JSON
  Backend (Node.js + Fastify)
       ↓ API call
  LLM Provider (Gemini 2.5 Flash ← agora / Claude Sonnet ← futuro)
       ↓ futuro (Fase 2)
  Banco de Dados próprio (PostgreSQL)
```

---

## Stack Técnica

| Camada | Tecnologia | Justificativa |
|---|---|---|
| Mobile | Flutter | Stack já conhecida, cross-platform |
| Backend | Go | 1 ano de experiência, binário único, cold start ~5ms |
| Deploy | AWS Lambda | Free tier 1M req/mês, suporte nativo Go, sem ops |
| LLM (MVP) | Gemini 2.5 Flash | Free tier permanente (1.000 req/dia) |
| LLM (produção) | Claude Sonnet 4.6 | Melhor raciocínio clínico + prompt caching |
| State management | Riverpod | Padrão moderno Flutter, reativo |
| HTTP client | Dio | Interceptors, tipagem, retry |
| DB (futuro) | PostgreSQL (Neon) | Serverless-friendly, sem connection pooling manual |

---

## Estrutura de Pastas

```
health_app/
├── 01_brainstorm_health_app.md
├── 02_plano_implementacao.md
│
├── back/                          ← Backend Go (AWS Lambda)
│   ├── cmd/
│   │   └── lambda/
│   │       └── main.go            ← entrypoint Lambda
│   ├── internal/
│   │   ├── provider/
│   │   │   ├── provider.go        ← interface LLMProvider
│   │   │   ├── gemini.go
│   │   │   └── claude.go
│   │   ├── handler/
│   │   │   └── diagnosis.go       ← handler HTTP
│   │   ├── model/
│   │   │   └── medical.go         ← structs Symptom, Sign, Diagnosis
│   │   └── prompt/
│   │       └── diagnosis.go       ← system prompt + formatação
│   ├── .env.example
│   ├── go.mod
│   └── go.sum
│
└── front/                         ← App Flutter
    └── health_app/
        ├── lib/
        │   ├── models/
        │   │   ├── symptom.dart
        │   │   ├── sign.dart
        │   │   └── diagnosis.dart
        │   ├── services/
        │   │   └── diagnosis_service.dart
        │   ├── providers/
        │   │   └── diagnosis_provider.dart
        │   ├── screens/
        │   │   ├── input_screen.dart
        │   │   └── results_screen.dart
        │   ├── widgets/
        │   │   ├── symptom_input.dart
        │   │   ├── sign_input.dart
        │   │   └── diagnosis_card.dart
        │   └── main.dart
        └── pubspec.yaml
```

---

## Modelo de Dados

### Banco de dados (7 tabelas, sem `doctors`)

| Tabela | Papel |
|---|---|
| `symptoms` | Catálogo de sintomas (auto-cresce com `pending_review`) |
| `signs` | Catálogo de sinais vitais |
| `diseases` | Catálogo de doenças + CID-10 |
| `cases` | Consulta — liga tudo + guarda confirmação do médico |
| `case_symptoms` | Sintomas presentes num caso |
| `case_signs` | Sinais medidos num caso (valor + numérico parseado) |
| `case_suggested_diagnoses` | O que a LLM sugeriu (rank + descrição) |

> Sem tabela `doctors` no MVP. Adicionada no futuro via `ALTER TABLE cases ADD COLUMN doctor_id` sem impacto nas tabelas existentes.

Schema completo em `01_brainstorm_health_app.md` → seção "Modelo de Dados".

---

### Input (enviado ao backend)

```json
{
  "symptoms": [
    "dor torácica em aperto",
    "dispneia aos esforços",
    "sudorese fria"
  ],
  "signs": [
    { "name": "Pressão arterial", "value": "160/100 mmHg" },
    { "name": "Frequência cardíaca", "value": "110 bpm" },
    { "name": "SpO2", "value": "94%" },
    { "name": "Temperatura", "value": "36.8°C" }
  ]
}
```

### Output (retornado ao Flutter)

```json
{
  "diagnoses": [
    {
      "name": "Síndrome Coronariana Aguda",
      "description": "Dor torácica em aperto + taquicardia + hipertensão + sudorese são fortemente sugestivos de SCA. SpO2 limítrofe reforça hipótese.",
      "icd10": "I21"
    },
    {
      "name": "Tromboembolismo Pulmonar",
      "description": "Dispneia + taquicardia + baixa SpO2 podem indicar TEP. Diferencial importante a ser excluído.",
      "icd10": "I26"
    }
  ]
}
```

---

## Prompt de Sistema (LLM)

```
Você é um assistente clínico de apoio à decisão diagnóstica, voltado para médicos e estudantes de medicina.

Com base nos sintomas (subjetivos, relatados pelo paciente) e sinais (objetivos, medidos pelo médico) informados, liste os diagnósticos diferenciais mais relevantes.

Retorne APENAS um JSON válido, sem texto adicional, no seguinte formato:
{
  "diagnoses": [
    {
      "name": "Nome da condição",
      "description": "Correlação clínica com os achados apresentados (2-3 frases)",
      "icd10": "código CID-10 (omitir se incerto)"
    }
  ]
}

Regras:
- Liste entre 3 e 8 diagnósticos, do mais ao menos provável dado o quadro
- Priorize hipóteses com risco de vida (red flags) mesmo que menos prováveis
- Linguagem técnica — o usuário é profissional de saúde
- NUNCA sugira conduta ou tratamento — apenas diagnósticos diferenciais
- Esta é uma ferramenta de apoio; o julgamento clínico final é do médico
```

---

## Abstração de Provider (backend)

A interface única permite chavear Gemini ↔ Claude via variável de ambiente:

```go
// internal/provider/provider.go
type LLMProvider interface {
    GenerateDiagnosis(ctx context.Context, symptoms []string, signs []Sign) ([]Diagnosis, error)
}

// Seleção via env
func New(cfg Config) LLMProvider {
    if cfg.Provider == "claude" {
        return NewClaudeProvider(cfg.ClaudeAPIKey, cfg.Model)
    }
    return NewGeminiProvider(cfg.GeminiAPIKey, cfg.Model) // default
}
```

```env
# .env.example
LLM_PROVIDER=gemini            # trocar para "claude" quando quiser
LLM_MODEL=gemini-2.5-flash     # ou claude-sonnet-4-6
GEMINI_API_KEY=
CLAUDE_API_KEY=
```

---

## Fases de Implementação

### Fase 0 — Setup (estimativa: 1h)

- [ ] Criar pasta `back/`, inicializar `go mod init health-app-back`
  - Dependências: `google.golang.org/genai`, `github.com/anthropics/anthropic-sdk-go`, `github.com/aws/aws-lambda-go`, `github.com/lib/pq`
- [ ] Criar pasta `front/health_app/` com `flutter create`
  - Adicionar dependências: `flutter_riverpod`, `dio`, `freezed`, `json_serializable`
- [ ] Configurar `.env.example`
- [ ] Configurar AWS CLI + IAM role para deploy Lambda
- [ ] Criar projeto no Neon (free tier) e obter connection string
- [ ] Criar arquivo `back/migrations/001_initial.sql` com schema completo das 7 tabelas
- [ ] Rodar migration inicial no Neon

---

### Fase 1 — Backend: Abstração LLM (estimativa: 2-3h)

- [ ] Definir structs em `internal/model/medical.go` (`Symptom`, `Sign`, `Diagnosis`)
- [ ] Criar `internal/prompt/diagnosis.go` com system prompt e função de formatação do user prompt
- [ ] Implementar interface `LLMProvider` em `internal/provider/provider.go`
- [ ] Implementar `internal/provider/gemini.go`
  - SDK: `google.golang.org/genai`
  - Model: `gemini-2.5-flash`
  - Resposta em JSON mode
- [ ] Implementar `internal/provider/claude.go`
  - SDK: `github.com/anthropics/anthropic-sdk-go`
  - Model: `claude-sonnet-4-6`
  - Resposta em JSON mode + prompt caching no system prompt
- [ ] Factory `New()` que lê `LLM_PROVIDER` do env e retorna o provider correto

---

### Fase 2 — Backend: Handler e Lambda (estimativa: 1h)

- [ ] Criar `internal/handler/diagnosis.go`
  - Recebe `POST /diagnosis`
  - Valida body (JSON decode + checagem manual)
  - Chama provider e retorna resposta
  - Error handling (API indisponível, resposta malformada, timeout)
- [ ] Criar `cmd/lambda/main.go` — entrypoint Lambda com `aws-lambda-go`
- [ ] Build para Linux: `GOOS=linux GOARCH=arm64 go build`
- [ ] Testar localmente com `aws-lambda-go` local invoke ou curl direto no handler

---

### Fase 3 — Flutter: Modelos e Serviço (estimativa: 1-2h)

- [ ] Criar modelos Dart com `freezed`:
  - `Symptom` (String description)
  - `Sign` (String name, String value)
  - `Diagnosis` (String name, String description, String? icd10)
  - `DiagnosisRequest` / `DiagnosisResponse`
- [ ] Criar `DiagnosisService` (Dio)
  - `Future<List<Diagnosis>> getDiagnoses(List<Symptom> symptoms, List<Sign> signs)`
  - URL base via variável de ambiente / `const`
- [ ] Criar `DiagnosisNotifier` (Riverpod `AsyncNotifier`)
  - Estados: idle / loading / success / error

---

### Fase 4 — Flutter: UI (estimativa: 3-4h)

#### `InputScreen` — Entrada de dados
- [ ] Campo para adicionar sintomas (chips removíveis)
- [ ] Campo para adicionar sinais (nome + valor, lista editável)
- [ ] Botão "Analisar" (dispara chamada à API)
- [ ] Navega para `ResultsScreen` ao receber resposta

#### `ResultsScreen` — Diagnósticos
- [ ] Lista de `DiagnosisCard` com nome, CID-10 e descrição
- [ ] Estado de loading (shimmer ou CircularProgressIndicator)
- [ ] Estado de erro com opção de retry
- [ ] Botão "Nova consulta" (volta para InputScreen limpa)

#### `DiagnosisCard`
- [ ] Nome da condição em destaque
- [ ] Badge com CID-10 (se disponível)
- [ ] Descrição expansível (expandable tile)

---

### Fase 5 — Integração e Ajustes (estimativa: 1-2h)

- [ ] Testar fluxo completo (Flutter → Backend → Gemini → Flutter)
- [ ] Ajustar prompt com casos reais de teste
- [ ] Testar chavear para Claude (trocar `LLM_PROVIDER=claude` no `.env`)
- [ ] Validar que o free tier do Gemini responde corretamente
- [ ] Tratar edge cases: nenhum sintoma, resposta vazia, timeout

---

## Critérios de Conclusão do MVP

- [ ] Médico consegue inserir sintomas e sinais em tela intuitiva
- [ ] App retorna lista de diagnósticos diferenciais em < 5 segundos
- [ ] Provider chaveável via `.env` sem alterar código
- [ ] App funciona no free tier do Gemini (sem custo)
- [ ] Claude Sonnet configurado e pronto para ativar em produção

---

## Fora do Escopo do MVP

- Autenticação / login
- Histórico de consultas
- Probabilidades de diagnóstico
- Banco de dados próprio
- Busca por CID-10
- Modo offline
- Internacionalização
