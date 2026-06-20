package provider

import (
	"context"

	"health-app-back/internal/model"
)

type LLMProvider interface {
	GenerateDiagnosis(ctx context.Context, symptoms []string, signs []model.Sign, location string) ([]model.Diagnosis, error)
}

type Config struct {
	Provider     string
	Model        string
	GeminiAPIKey string
	ClaudeAPIKey string
}

func New(cfg Config) LLMProvider {
	if cfg.Provider == "claude" {
		return NewClaudeProvider(cfg.ClaudeAPIKey, cfg.Model)
	}
	return NewGeminiProvider(cfg.GeminiAPIKey, cfg.Model)
}
