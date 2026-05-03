library(dplyr)
library(stringr)
library(lubridate)

normalize_patient_id <- function(x) {
  x <- str_trim(as.character(x))
  x <- str_replace_all(x, "[–—]", "-")
  x <- str_replace(x, "^[Pp]-?[lI](?=\\d)", "P-")
  x <- str_replace(x, "^[Pp](?=\\d)", "P-")
  x <- str_replace(x, "^(\\d{4,})$", "P-\\1")
  toupper(x)
}

parse_dob <- function(x) {
  x <- as.character(x)
  parsed <- suppressWarnings(parse_date_time(x, orders = c("dmy", "ymd", "mdy"), tz = "UTC"))
  as.Date(parsed)
}

normalize_sex <- function(x) {
  x <- str_to_lower(str_trim(as.character(x)))
  dplyr::case_when(
    x %in% c("f", "female", "woman", "mujer") ~ "Female",
    x %in% c("m", "male", "man", "hombre") ~ "Male",
    TRUE ~ "Other"
  )
}

normalize_weight <- function(x) {
  num <- suppressWarnings(as.numeric(str_replace_all(as.character(x), "[^0-9.]", "")))
  ifelse(num > 0, num, NA_real_)
}

normalize_height_cm <- function(x) {
  h <- suppressWarnings(as.numeric(x))
  dplyr::case_when(
    is.na(h) ~ NA_real_,
    h < 3 ~ h * 100,
    TRUE ~ h
  )
}

normalize_blood_type <- function(x) {
  x <- str_to_upper(str_trim(as.character(x)))
  x <- str_replace_all(x, "\\s+", "")
  dplyr::case_when(
    x %in% c("APOS", "A+") ~ "A+",
    x %in% c("ANEG", "A-") ~ "A-",
    x %in% c("BPOS", "B+") ~ "B+",
    x %in% c("BNEG", "B-") ~ "B-",
    x %in% c("ABPOS", "AB+") ~ "AB+",
    x %in% c("ABNEG", "AB-") ~ "AB-",
    x %in% c("OPOS", "O+") ~ "O+",
    x %in% c("ONEG", "O-") ~ "O-",
    TRUE ~ NA_character_
  )
}

normalize_smoker <- function(x) {
  x <- str_to_lower(str_trim(as.character(x)))
  dplyr::case_when(
    x %in% c("y", "yes", "true", "1", "si", "sí") ~ TRUE,
    x %in% c("n", "no", "false", "0") ~ FALSE,
    TRUE ~ NA
  )
}

clean_patient_data <- function(df) {
  df %>%
    transmute(
      patient_id = normalize_patient_id(Patient_ID),
      date_of_birth = parse_dob(Date_of_Birth),
      age = as.integer(Age),
      sex = normalize_sex(Sex),
      weight_kg = normalize_weight(Weight),
      height_cm = normalize_height_cm(Height),
      blood_type = normalize_blood_type(Blood_Type),
      diagnosis_code = str_to_upper(str_trim(as.character(Diagnosis_Code))),
      dosage_mg = suppressWarnings(as.numeric(Dosage_mg)),
      smoker = normalize_smoker(Smoker),
      doctor_name = str_squish(as.character(Doctor_Name))
    ) %>%
    mutate(
      diagnosis_code = na_if(diagnosis_code, ""),
      doctor_name = na_if(doctor_name, "")
    )
}
