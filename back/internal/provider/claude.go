package provider

import (
	"context"
	"encoding/json"
	"fmt"

	"github.com/anthropics/anthropic-sdk-go"
	"github.com/anthropics/anthropic-sdk-go/option"

	"health-app-back/internal/model"
	"health-app-back/internal/prompt"
)

type ClaudeProvider struct {
	client    anthropic.Client
	modelName anthropic.Model
}

func NewClaudeProvider(apiKey, modelName string) *ClaudeProvider {
	client := anthropic.NewClient(option.WithAPIKey(apiKey))
	return &ClaudeProvider{client: client, modelName: anthropic.Model(modelName)}
}

func (p *ClaudeProvider) GenerateDiagnosis(ctx context.Context, symptoms []string, signs []model.Sign, location string) ([]model.Diagnosis, error) {
	userPrompt := prompt.BuildUserPrompt(symptoms, signs, location)

	msg, err := p.client.Messages.New(ctx, anthropic.MessageNewParams{
		Model:     p.modelName,
		MaxTokens: 1024,
		System: []anthropic.TextBlockParam{
			{
				Text:         prompt.System,
				CacheControl: anthropic.NewCacheControlEphemeralParam(),
			},
		},
		Messages: []anthropic.MessageParam{
			anthropic.NewUserMessage(anthropic.NewTextBlock(userPrompt)),
		},
	})
	if err != nil {
		return nil, fmt.Errorf("claude generate: %w", err)
	}

	if len(msg.Content) == 0 {
		return nil, fmt.Errorf("claude returned empty response")
	}

	var resp model.DiagnosisResponse
	if err := json.Unmarshal([]byte(msg.Content[0].Text), &resp); err != nil {
		return nil, fmt.Errorf("parse claude response: %w", err)
	}
	return resp.Diagnoses, nil
}
