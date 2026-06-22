# Tech Debt — health_app

> Auditoria automatizada (BUG/FLOW/DOC + GAP cross-tier) — 2026-06-21.
> Formato: `[TIPO] caminho:linha — descrição — SEVERIDADE`. Ordenado por severidade.
> A passada de GAP cross-tier (Go ↔ Flutter) não encontrou endpoints órfãos nem ações de UI sem back — o único flow ativo (`POST /diagnosis`) está conectado nas duas pontas. Persistência/DB é Fase 2.

## MEDIUM

- **[BUG]** `front/health_app/lib/models/diagnosis.dart:13` — `Diagnosis.fromJson` faz cast não-nullable `as String` em 'name' e 'description'. Como o prompt instrui o LLM a omitir campos quando incerto, se um diagnóstico vier sem 'name'/'description' (ou null) o cast lança TypeError, falhando o decode da lista inteira em vez de degradar. O backend não valida presença por campo (handler só checa o array de topo), então o objeto malformado chega ao cliente. — MEDIUM

## LOW

- **[FLOW]** `front/health_app/lib/services/diagnosis_service.dart:23` — fluxos.md documenta que o backend retorna erros estruturados (`{"error": ...}`, 400/500/405), mas o cliente Flutter nunca lê esse body: `getDiagnoses` não checa status e lê direto `response.data['diagnoses']`; em não-2xx o Dio lança DioException genérico e o ResultsScreen mostra `error.toString()`. A mensagem humana do servidor nunca é exibida — contrato de erro não consumido. — LOW
- **[DOC]** `02_plano_implementacao.md:18` — o diagrama de arquitetura ainda mostra o backend como "Node.js + Fastify", contradizendo a própria tabela de Stack (linha 31, "Backend | Go") e a implementação real (Go). CONTEXT.md:25 e stack_infra.md:10 afirmam Go. Diagrama stale e auto-contraditório. — LOW
- **[DOC]** `02_plano_implementacao.md:74` — o plano documenta artefatos Flutter inexistentes: 'models/symptom.dart', widgets 'symptom_input.dart'/'sign_input.dart' e modelo 'Symptom' com freezed/json_serializable (Fase 3). O lib/ real não tem symptom.dart, classe Symptom nem freezed (sintomas são List<String> inline; modelos escritos à mão). — LOW
- **[DOC]** `02_plano_implementacao.md:184` — a assinatura da interface LLMProvider no plano omite o parâmetro 'location' que a interface real carrega. Documentado: `GenerateDiagnosis(ctx, symptoms, signs)`; real (provider.go:10): `GenerateDiagnosis(ctx, symptoms, signs, location string)`, propagado por todo o flow (handler → provider → prompt.BuildUserPrompt). — LOW
