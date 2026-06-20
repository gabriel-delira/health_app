package model

type Sign struct {
	Name  string `json:"name"`
	Value string `json:"value"`
}

type Diagnosis struct {
	Name        string `json:"name"`
	Description string `json:"description"`
	ICD10       string `json:"icd10,omitempty"`
}

type DiagnosisRequest struct {
	Symptoms []string `json:"symptoms"`
	Signs    []Sign   `json:"signs"`
	Location string   `json:"location,omitempty"`
}

type DiagnosisResponse struct {
	Diagnoses []Diagnosis `json:"diagnoses"`
}
