# Fluxos

## Backend (API)

### Gerar diagnósticos diferenciais
Entrada: `POST /diagnosis`
Quem pode chamar: público (sem autenticação no MVP)
Etapas:
1. Decode do JSON do body para `DiagnosisRequest` (`symptoms`, `signs`, `location?`).
2. Valida: exige ao menos um sintoma ou um sinal (400 caso contrário).
3. Chama `LLMProvider.GenerateDiagnosis` com sintomas, sinais e localização.
4. Provider monta o user prompt (`prompt.BuildUserPrompt`) + system prompt e chama a LLM em modo JSON.
5. Faz parse da resposta JSON para `[]Diagnosis` e retorna `{ "diagnoses": [...] }` (200).
Serviços usados: provider LLM (Gemini ou Claude, via factory `provider.New`), `internal/prompt`.

> Erros: body inválido / vazio → 400; falha na LLM ou resposta malformada → 500. Método != POST → 405.

---

## Frontend

### Nova consulta → diagnósticos
Descrição: o médico adiciona sintomas (chips), sinais (nome + valor opcional) e localização opcional, toca em "Analisar" e vê a lista de diagnósticos diferenciais ranqueados.
Telas envolvidas:
- `InputScreen` (`screens/input_screen.dart`) — entrada de sintomas/sinais/localização
- `ResultsScreen` (`screens/results_screen.dart`) — lista de `DiagnosisCard`, com estados loading/erro/vazio e botão "Nova consulta"
APIs consumidas:
- `POST /diagnosis` (via `DiagnosisService` + `DiagnosisNotifier` Riverpod)
