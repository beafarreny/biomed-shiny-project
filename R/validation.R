library(lubridate)
library(stringr)

validate_patient_record <- function(record) {
  errors <- character()
  pid <- record$patient_id
  if (is.null(pid) || pid == "" || !str_detect(pid, "^(P-?\\d{4,}|[A-Z0-9]{6,12})$")) {
    errors <- c(errors, "Patient ID must be P- followed by at least four digits, or a valid passport-like code of 6-12 alphanumeric characters.")
  }
  if (is.null(record$date_of_birth) || is.na(record$date_of_birth) || record$date_of_birth > Sys.Date()) {
    errors <- c(errors, "Date of birth is mandatory and cannot be in the future.")
  }
  if (is.null(record$age) || is.na(record$age) || record$age < 0 || record$age > 120) {
    errors <- c(errors, "Age must be between 0 and 120 years.")
  }
  if (!is.na(record$date_of_birth) && !is.na(record$age)) {
    calculated_age <- floor(as.numeric(difftime(Sys.Date(), record$date_of_birth, units = "days")) / 365.25)
    if (abs(calculated_age - record$age) > 1) {
      errors <- c(errors, "Age is not coherent with date of birth.")
    }
  }
  if (is.null(record$sex) || !(record$sex %in% c("Female", "Male", "Other"))) {
    errors <- c(errors, "Sex is mandatory and must be Female, Male, or Other.")
  }
  if (!is.na(record$weight_kg) && (record$weight_kg < 25 || record$weight_kg > 250)) {
    errors <- c(errors, "Weight is outside the accepted adult clinical range of 25-250 kg.")
  }
  if (!is.na(record$height_cm) && (record$height_cm < 120 || record$height_cm > 230)) {
    errors <- c(errors, "Height is outside the accepted adult clinical range of 120-230 cm.")
  }
  if (!is.na(record$dosage_mg) && (record$dosage_mg < 0 || record$dosage_mg > 5000)) {
    errors <- c(errors, "Dosage must be between 0 and 5000 mg.")
  }
  if (is.null(record$doctor_name) || record$doctor_name == "") {
    errors <- c(errors, "Doctor name is mandatory.")
  }
  list(valid = length(errors) == 0, errors = errors)
}
