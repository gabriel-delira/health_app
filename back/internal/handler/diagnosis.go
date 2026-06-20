package handler

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"

	"health-app-back/internal/model"
	"health-app-back/internal/provider"
)

type DiagnosisHandler struct {
	llm provider.LLMProvider
}

func NewDiagnosisHandler(llm provider.LLMProvider) *DiagnosisHandler {
	return &DiagnosisHandler{llm: llm}
}

func (h *DiagnosisHandler) Handle(ctx context.Context, body []byte) (model.DiagnosisResponse, int, error) {
	var req model.DiagnosisRequest
	if err := json.Unmarshal(body, &req); err != nil {
		return model.DiagnosisResponse{}, http.StatusBadRequest, fmt.Errorf("invalid request body: %w", err)
	}

	if len(req.Symptoms) == 0 && len(req.Signs) == 0 {
		return model.DiagnosisResponse{}, http.StatusBadRequest, fmt.Errorf("at least one symptom or sign is required")
	}

	diagnoses, err := h.llm.GenerateDiagnosis(ctx, req.Symptoms, req.Signs, req.Location)
	if err != nil {
		return model.DiagnosisResponse{}, http.StatusInternalServerError, fmt.Errorf("diagnosis generation failed: %w", err)
	}

	return model.DiagnosisResponse{Diagnoses: diagnoses}, http.StatusOK, nil
}
