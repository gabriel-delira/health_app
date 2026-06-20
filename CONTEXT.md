# Context: Health App

## Domain Vocabulary
| Term | Definition |
|------|------------|
| Sintoma (symptom) | Achado **subjetivo**, relatado pelo paciente (dor, tontura, náusea). No código é uma simples `string`. |
| Sinal (sign) | Achado **objetivo**, medido pelo médico (PA, FC, SpO2, temperatura). No código é `{ name, value }`; `value` pode ser vazio (sinal "presente"). |
| Diagnóstico diferencial | Lista de hipóteses diagnósticas ranqueadas (mais → menos provável) que a LLM retorna. Cada um tem `name`, `description` e `icd10` opcional. |
| Location | Contexto epidemiológico opcional (país/região) usado no prompt para considerar doenças endêmicas. Não é dado identificável do paciente. |
| Provider | Implementação de `LLMProvider` (Gemini ou Claude), trocável via env `LLM_PROVIDER` sem alterar lógica. |
| Case / confirmed_disease_id | Conceitos do modelo de dados da Fase 2 (`migrations/001_initial.sql`) — ainda **não** usados pelo código. |

## Key Invariants
- A request precisa de **ao menos um sintoma OU um sinal**, senão retorna 400.
- A LLM deve retornar **apenas JSON válido** no formato `{ "diagnoses": [...] }`; o backend faz `json.Unmarshal` direto e falha (500) se vier texto extra.
- O system prompt proíbe sugerir conduta/tratamento — **só diagnósticos diferenciais**.
- Trocar de provider é só mudar `LLM_PROVIDER`/`LLM_MODEL` no `.env` (default = Gemini).
- **Zero dado de paciente** é persistido — o MVP é stateless e LGPD-safe por design (sem nome, CPF, etc.).

## What this project is NOT
- **Não** é diagnóstico definitivo nem substituto do julgamento médico — é ferramenta de apoio à decisão.
- **Não** é para leigos — pressupõe formação médica (terminologia técnica).
- **Não** tem banco de dados ativo no MVP — `DATABASE_URL` e a migration existem mas não são usados; persistência e probabilidades são Fase 2/3.
- **Não** tem autenticação, login ou histórico por médico (fora do escopo do MVP).
- **Não** é backend Node.js/Fastify — apesar de o brainstorm citar isso, a implementação real é Go.
