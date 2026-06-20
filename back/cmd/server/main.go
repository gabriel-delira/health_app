package main

import (
	"encoding/json"
	"io"
	"log"
	"net/http"
	"os"

	"github.com/joho/godotenv"

	"health-app-back/internal/handler"
	"health-app-back/internal/provider"
)

func main() {
	_ = godotenv.Load()

	cfg := provider.Config{
		Provider:     getEnv("LLM_PROVIDER", "gemini"),
		Model:        getEnv("LLM_MODEL", "gemini-2.5-flash"),
		GeminiAPIKey: os.Getenv("GEMINI_API_KEY"),
		ClaudeAPIKey: os.Getenv("CLAUDE_API_KEY"),
	}

	diagHandler := handler.NewDiagnosisHandler(provider.New(cfg))
	log.Printf("provider: %s / model: %s", cfg.Provider, cfg.Model)

	http.HandleFunc("/diagnosis", func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost {
			http.Error(w, `{"error":"method not allowed"}`, http.StatusMethodNotAllowed)
			return
		}

		body, err := io.ReadAll(r.Body)
		if err != nil {
			http.Error(w, `{"error":"failed to read body"}`, http.StatusBadRequest)
			return
		}

		resp, status, err := diagHandler.Handle(r.Context(), body)

		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(status)

		if err != nil {
			log.Printf("error: %v", err)
			json.NewEncoder(w).Encode(map[string]string{"error": err.Error()})
			return
		}

		json.NewEncoder(w).Encode(resp)
	})

	port := getEnv("PORT", "8080")
	log.Printf("listening on :%s", port)
	log.Fatal(http.ListenAndServe(":"+port, nil))
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
