package prompt

import (
	"fmt"
	"strings"

	"health-app-back/internal/model"
)

const System = `Você é um assistente clínico de apoio à decisão diagnóstica, voltado para médicos e estudantes de medicina.

Com base nos sintomas (subjetivos, relatados pelo paciente) e sinais (objetivos, medidos pelo médico) informados, liste os diagnósticos diferenciais mais relevantes.

Retorne APENAS um JSON válido, sem texto adicional, no seguinte formato:
{"diagnoses":[{"name":"Nome da condição","description":"Correlação clínica com os achados apresentados (2-3 frases)","icd10":"código CID-10 (omitir se incerto)"}]}

Regras:
- Liste entre 3 e 8 diagnósticos, do mais ao menos provável dado o quadro
- Priorize hipóteses com risco de vida (red flags) mesmo que menos prováveis
- Linguagem técnica — o usuário é profissional de saúde
- NUNCA sugira conduta ou tratamento — apenas diagnósticos diferenciais
- Esta é uma ferramenta de apoio; o julgamento clínico final é do médico`

func BuildUserPrompt(symptoms []string, signs []model.Sign, location string) string {
	var sb strings.Builder

	if location != "" {
		fmt.Fprintf(&sb, "CONTEXTO EPIDEMIOLÓGICO: Paciente localizado em %s. Considere a prevalência local de doenças endêmicas e infecciosas desta região ao ranquear os diagnósticos.\n\n", location)
	}

	sb.WriteString("Paciente com os seguintes achados:\n\nSintomas (subjetivos):\n")
	for _, s := range symptoms {
		fmt.Fprintf(&sb, "- %s\n", s)
	}

	sb.WriteString("\nSinais (objetivos):\n")
	for _, s := range signs {
		if s.Value == "" {
			fmt.Fprintf(&sb, "- %s: presente\n", s.Name)
		} else {
			fmt.Fprintf(&sb, "- %s: %s\n", s.Name, s.Value)
		}
	}

	sb.WriteString("\nListe os diagnósticos diferenciais.")
	return sb.String()
}
