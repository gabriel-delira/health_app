package main

import (
	"context"
	"encoding/json"
	"log"
	"net/http"
	"os"

	"github.com/aws/aws-lambda-go/events"
	"github.com/aws/aws-lambda-go/lambda"

	"health-app-back/internal/handler"
	"health-app-back/internal/provider"
)

var diagHandler *handler.DiagnosisHandler

func init() {
	cfg := provider.Config{
		Provider:     getEnv("LLM_PROVIDER", "gemini"),
		Model:        getEnv("LLM_MODEL", "gemini-2.5-flash"),
		GeminiAPIKey: os.Getenv("GEMINI_API_KEY"),
		ClaudeAPIKey: os.Getenv("CLAUDE_API_KEY"),
	}
	diagHandler = handler.NewDiagnosisHandler(provider.New(cfg))
	log.Printf("provider: %s / model: %s", cfg.Provider, cfg.Model)
}

func lambdaHandler(ctx context.Context, req events.APIGatewayV2HTTPRequest) (events.APIGatewayV2HTTPResponse, error) {
	if req.RequestContext.HTTP.Method != http.MethodPost {
		return respond(http.StatusMethodNotAllowed, map[string]string{"error": "method not allowed"}), nil
	}

	resp, status, err := diagHandler.Handle(ctx, []byte(req.Body))
	if err != nil {
		log.Printf("error: %v", err)
		return respond(status, map[string]string{"error": err.Error()}), nil
	}

	return respond(status, resp), nil
}

func respond(status int, body any) events.APIGatewayV2HTTPResponse {
	b, _ := json.Marshal(body)
	return events.APIGatewayV2HTTPResponse{
		StatusCode: status,
		Headers:    map[string]string{"Content-Type": "application/json"},
		Body:       string(b),
	}
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

func main() {
	lambda.Start(lambdaHandler)
}
