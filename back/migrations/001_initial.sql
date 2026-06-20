-- Catálogo de sintomas
CREATE TABLE symptoms (
    id             SERIAL PRIMARY KEY,
    name           VARCHAR(200) NOT NULL UNIQUE,
    category       VARCHAR(100),
    pending_review BOOLEAN NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Catálogo de sinais vitais
CREATE TABLE signs (
    id             SERIAL PRIMARY KEY,
    name           VARCHAR(100) NOT NULL UNIQUE,
    unit           VARCHAR(20),
    category       VARCHAR(100),
    pending_review BOOLEAN NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Catálogo de doenças (CID-10)
CREATE TABLE diseases (
    id             SERIAL PRIMARY KEY,
    name           VARCHAR(200) NOT NULL,
    icd10_code     VARCHAR(10),
    description    TEXT,
    pending_review BOOLEAN NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Consulta — coração do sistema
CREATE TABLE cases (
    id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    llm_provider         VARCHAR(20)  NOT NULL,
    llm_model            VARCHAR(50)  NOT NULL,
    created_at           TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    confirmed_disease_id INTEGER      REFERENCES diseases(id),
    confirmed_at         TIMESTAMPTZ
);

-- Sintomas registrados numa consulta
CREATE TABLE case_symptoms (
    id         SERIAL  PRIMARY KEY,
    case_id    UUID    NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
    symptom_id INTEGER NOT NULL REFERENCES symptoms(id)
);

-- Sinais medidos numa consulta
CREATE TABLE case_signs (
    id            SERIAL       PRIMARY KEY,
    case_id       UUID         NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
    sign_id       INTEGER      NOT NULL REFERENCES signs(id),
    value         VARCHAR(50)  NOT NULL,
    numeric_value DECIMAL(10,2)
);

-- O que a LLM sugeriu para cada consulta
CREATE TABLE case_suggested_diagnoses (
    id              SERIAL   PRIMARY KEY,
    case_id         UUID     NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
    disease_id      INTEGER  NOT NULL REFERENCES diseases(id),
    rank            SMALLINT NOT NULL,
    llm_description TEXT
);

-- Índices para queries estatísticas
CREATE INDEX idx_case_symptoms_symptom ON case_symptoms(symptom_id);
CREATE INDEX idx_case_signs_sign       ON case_signs(sign_id);
CREATE INDEX idx_cases_confirmed       ON cases(confirmed_disease_id) WHERE confirmed_disease_id IS NOT NULL;
