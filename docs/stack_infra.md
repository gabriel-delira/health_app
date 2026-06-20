# Stack & Infraestrutura

## Backend
- **Linguagem:** Go 1.24
- **Framework:** stdlib `net/http` (sem framework web). Dois entrypoints:
  - `cmd/server` — servidor HTTP local (`net/http`)
  - `cmd/lambda` — AWS Lambda (`aws-lambda-go`, API Gateway v2)
- **Estrutura:** abstração de provider LLM (`internal/provider`) com factory que escolhe Gemini ou Claude via env.

> Nota: o brainstorm original cogitava Node.js/Fastify, mas a implementação real é em Go.

## Frontend
- **Linguagem:** Dart
- **Framework:** Flutter (SDK ^3.7.2)
- **State management:** Riverpod (`flutter_riverpod`) — `AsyncNotifier`
- **HTTP client:** Dio
- Modelos Dart escritos manualmente (sem `freezed`/`json_serializable`, apesar do plano original).

## Dependências externas
- **APIs de LLM (terceiros):**
  - Google Gemini — `google.golang.org/genai` (provider padrão, `gemini-2.5-flash`, free tier)
  - Anthropic Claude — `github.com/anthropics/anthropic-sdk-go` (produção, `claude-sonnet-4-6`)
- **Cloud:** AWS Lambda + API Gateway (deploy do entrypoint `cmd/lambda`)
- **Banco de dados:** PostgreSQL (planejado para Fase 2 via Neon). Existe `migrations/001_initial.sql` e `DATABASE_URL` no `.env`, mas o código atual **não** usa o banco — o MVP é puramente stateless (LLM only).

## Comunicação back ↔ front
- Front → Back via **REST/JSON**: `POST /diagnosis`
- Back → LLM via SDK oficial do provider selecionado
- Front consome `API_BASE_URL` (default `http://10.0.2.2:8080` para emulador Android; em produção aponta para a URL da Lambda/API Gateway)
