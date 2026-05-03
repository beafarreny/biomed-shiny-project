-- PostgreSQL schema for the biomedical longitudinal admissions study
CREATE TABLE IF NOT EXISTS users (
  username VARCHAR(50) PRIMARY KEY,
  password_hash VARCHAR(255) NOT NULL,
  role VARCHAR(20) NOT NULL CHECK (role IN ('admin','researcher','viewer')),
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS patients (
  patient_id VARCHAR(30) PRIMARY KEY,
  date_of_birth DATE NOT NULL,
  age INTEGER NOT NULL CHECK (age BETWEEN 0 AND 120),
  sex VARCHAR(10) NOT NULL CHECK (sex IN ('Female','Male','Other')),
  weight_kg NUMERIC(6,2),
  height_cm NUMERIC(6,2),
  blood_type VARCHAR(4),
  diagnosis_code VARCHAR(20),
  dosage_mg NUMERIC(8,2),
  smoker BOOLEAN,
  doctor_name VARCHAR(100) NOT NULL,
  created_by VARCHAR(50) REFERENCES users(username),
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  modified_by VARCHAR(50) REFERENCES users(username),
  modified_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS audit_logs (
  log_id SERIAL PRIMARY KEY,
  patient_id VARCHAR(30),
  action VARCHAR(20) NOT NULL CHECK (action IN ('CREATE','UPDATE','DELETE','MIGRATE')),
  username VARCHAR(50) NOT NULL,
  changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  field_name VARCHAR(80),
  old_value TEXT,
  new_value TEXT,
  source VARCHAR(80) DEFAULT 'shiny_app'
);
