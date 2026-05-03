library(DBI)
library(RSQLite)
library(readr)
library(dplyr)
library(sodium)
source("R/cleaning.R")

connect_db <- function(backend = Sys.getenv("DB_BACKEND", "sqlite")) {
  if (backend == "postgres") {
    RPostgres::dbConnect(
      RPostgres::Postgres(),
      host = Sys.getenv("PGHOST", "localhost"),
      port = as.integer(Sys.getenv("PGPORT", "5432")),
      dbname = Sys.getenv("PGDATABASE", "hospital_admissions"),
      user = Sys.getenv("PGUSER", "postgres"),
      password = Sys.getenv("PGPASSWORD", "")
    )
  } else {
    dir.create("data", showWarnings = FALSE)
    dbConnect(SQLite(), "data/hospital_admissions.sqlite")
  }
}

initialize_database <- function(con) {
  dbExecute(con, "CREATE TABLE IF NOT EXISTS users (username TEXT PRIMARY KEY, password_hash TEXT NOT NULL, role TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)")
  dbExecute(con, "CREATE TABLE IF NOT EXISTS patients (patient_id TEXT PRIMARY KEY, date_of_birth TEXT NOT NULL, age INTEGER NOT NULL, sex TEXT NOT NULL, weight_kg REAL, height_cm REAL, blood_type TEXT, diagnosis_code TEXT, dosage_mg REAL, smoker INTEGER, doctor_name TEXT NOT NULL, created_by TEXT, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, modified_by TEXT, modified_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)")
  dbExecute(con, "CREATE TABLE IF NOT EXISTS audit_logs (log_id INTEGER PRIMARY KEY AUTOINCREMENT, patient_id TEXT, action TEXT NOT NULL, username TEXT NOT NULL, changed_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, field_name TEXT, old_value TEXT, new_value TEXT, source TEXT DEFAULT 'shiny_app')")
  seed_users(con)
}

seed_users <- function(con) {
  users <- dbReadTable(con, "users")
  add_user <- function(username, password, role) {
    if (!(username %in% users$username)) {
      dbExecute(con, "INSERT INTO users (username, password_hash, role) VALUES (?, ?, ?)", params = list(username, password_store(password), role))
    }
  }
  add_user("admin", "admin123", "admin")
  add_user("researcher", "research123", "researcher")
  add_user("viewer", "viewer123", "viewer")
}

authenticate_user <- function(con, username, password) {
  user <- dbGetQuery(con, "SELECT * FROM users WHERE username = ?", params = list(username))
  if (nrow(user) == 1 && password_verify(user$password_hash[1], password)) user else NULL
}

migrate_csv_to_db <- function(con, csv_path, username = "admin") {
  raw <- read_csv(csv_path, show_col_types = FALSE)
  cleaned <- clean_patient_data(raw) %>% distinct(patient_id, .keep_all = TRUE)
  for (i in seq_len(nrow(cleaned))) {
    row <- cleaned[i, ]
    exists <- dbGetQuery(con, "SELECT patient_id FROM patients WHERE patient_id = ?", params = list(row$patient_id))
    if (nrow(exists) == 0 && !is.na(row$date_of_birth) && !is.na(row$age) && !is.na(row$sex) && !is.na(row$doctor_name)) {
      dbExecute(con, "INSERT INTO patients (patient_id,date_of_birth,age,sex,weight_kg,height_cm,blood_type,diagnosis_code,dosage_mg,smoker,doctor_name,created_by,modified_by) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)",
                params = list(row$patient_id, as.character(row$date_of_birth), row$age, row$sex, row$weight_kg, row$height_cm, row$blood_type, row$diagnosis_code, row$dosage_mg, as.integer(row$smoker), row$doctor_name, username, username))
      dbExecute(con, "INSERT INTO audit_logs (patient_id, action, username, field_name, new_value, source) VALUES (?, 'MIGRATE', ?, 'full_record', ?, 'csv_migration')",
                params = list(row$patient_id, username, paste(capture.output(print(row)), collapse = " ")))
    }
  }
  invisible(TRUE)
}

get_patients <- function(con) dbGetQuery(con, "SELECT * FROM patients ORDER BY patient_id")
get_audit_logs <- function(con) dbGetQuery(con, "SELECT * FROM audit_logs ORDER BY changed_at DESC, log_id DESC")

insert_patient <- function(con, record, username) {
  dbExecute(con, "INSERT INTO patients (patient_id,date_of_birth,age,sex,weight_kg,height_cm,blood_type,diagnosis_code,dosage_mg,smoker,doctor_name,created_by,modified_by) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)",
            params = list(record$patient_id, as.character(record$date_of_birth), record$age, record$sex, record$weight_kg, record$height_cm, record$blood_type, record$diagnosis_code, record$dosage_mg, as.integer(record$smoker), record$doctor_name, username, username))
  dbExecute(con, "INSERT INTO audit_logs (patient_id, action, username, field_name, new_value) VALUES (?, 'CREATE', ?, 'full_record', ?)",
            params = list(record$patient_id, username, paste(unlist(record), collapse = " | ")))
}

update_patient <- function(con, record, username) {
  old <- dbGetQuery(con, "SELECT * FROM patients WHERE patient_id = ?", params = list(record$patient_id))
  dbExecute(con, "UPDATE patients SET date_of_birth=?, age=?, sex=?, weight_kg=?, height_cm=?, blood_type=?, diagnosis_code=?, dosage_mg=?, smoker=?, doctor_name=?, modified_by=?, modified_at=CURRENT_TIMESTAMP WHERE patient_id=?",
            params = list(as.character(record$date_of_birth), record$age, record$sex, record$weight_kg, record$height_cm, record$blood_type, record$diagnosis_code, record$dosage_mg, as.integer(record$smoker), record$doctor_name, username, record$patient_id))
  fields <- setdiff(names(record), "patient_id")
  for (f in fields) {
    old_val <- if (nrow(old) == 1) as.character(old[[f]][1]) else NA_character_
    new_val <- as.character(record[[f]])
    if (!identical(old_val, new_val)) dbExecute(con, "INSERT INTO audit_logs (patient_id, action, username, field_name, old_value, new_value) VALUES (?, 'UPDATE', ?, ?, ?, ?)", params = list(record$patient_id, username, f, old_val, new_val))
  }
}
