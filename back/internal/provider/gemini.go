package provider

import (
	"context"
	"encoding/json"
	"fmt"

	"google.golang.org/genai"

	"health-app-back/internal/model"
	"health-app-back/internal/prompt"
)

type GeminiProvider struct {
	client    *genai.Client
	modelName string
}

func NewGeminiProvider(apiKey, modelName string) *GeminiProvider {
	client, err := genai.NewClient(context.Background(), &genai.ClientConfig{
		APIKey:  apiKey,
		Backend: genai.BackendGeminiAPI,
	})
	if err != nil {
		panic(fmt.Sprintf("gemini client: %v", err))
	}
	return &GeminiProvider{client: client, modelName: modelName}
}

func (p *GeminiProvider) GenerateDiagnosis(ctx context.Context, symptoms []string, signs []model.Sign, location string) ([]model.Diagnosis, error) {
	userPrompt := prompt.BuildUserPrompt(symptoms, signs, location)

	cfg := &genai.GenerateContentConfig{
		SystemInstruction: genai.NewContentFromText(prompt.System, ""),
		ResponseMIMEType:  "application/json",
	}

	result, err := p.client.Models.GenerateContent(ctx, p.modelName, genai.Text(userPrompt), cfg)
	if err != nil {
		return nil, fmt.Errorf("gemini generate: %w", err)
	}

	var resp model.DiagnosisResponse
	if err := json.Unmarshal([]byte(result.Text()), &resp); err != nil {
		return nil, fmt.Errorf("parse gemini response: %w", err)
	}
	return resp.Diagnoses, nil
}
