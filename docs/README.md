# Health App — Diagnóstico Diferencial

## Objetivo
App mobile de apoio à decisão clínica para médicos e estudantes de medicina. O médico insere os sintomas (subjetivos) e sinais (objetivos) do paciente e o app retorna, via LLM, uma lista de diagnósticos diferenciais possíveis. A localização do paciente pode ser informada para considerar doenças endêmicas regionais.

## Status atual
`active` — MVP implementado e funcional (back Go + front Flutter integrados). Fases 2 e 3 (banco de dados próprio e probabilidades estatísticas) ainda não implementadas.

## Como executar localmente

### Backend (Go)
```bash
cd back
cp .env.example .env          # preencha GEMINI_API_KEY
go run ./cmd/server            # sobe HTTP local em :8080 (POST /diagnosis)
```
> `cmd/lambda` é o entrypoint para deploy em AWS Lambda; para rodar local use `cmd/server`.

### Frontend (Flutter)
```bash
cd front/health_app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```
> `10.0.2.2` é o host da máquina visto de dentro do emulador Android. Sem o `--dart-define`, esse é o valor padrão.

## Variáveis de ambiente (back/.env)
- `LLM_PROVIDER` (gemini | claude)
- `LLM_MODEL`
- `GEMINI_API_KEY`
- `CLAUDE_API_KEY`
- `DATABASE_URL` (reservado para Fase 2; ainda não usado)

### Frontend
- `API_BASE_URL` (via `--dart-define`)
