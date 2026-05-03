library(dplyr)
library(lubridate)

calculate_quality_metrics <- function(patients) {
  if (nrow(patients) == 0) return(list(summary = data.frame(), flags = data.frame()))
  mandatory <- c("patient_id", "date_of_birth", "age", "sex", "doctor_name")
  audit_fields <- c("created_by", "created_at", "modified_by", "modified_at")
  clinical_cols <- setdiff(names(patients), audit_fields)
  completeness <- sapply(clinical_cols, function(col) mean(!is.na(patients[[col]]) & patients[[col]] != "") * 100)
  today_age <- floor(as.numeric(difftime(Sys.Date(), as.Date(patients$date_of_birth), units = "days")) / 365.25)
  age_mismatch <- abs(today_age - patients$age) > 1
  invalid_ranges <- patients$age < 0 | patients$age > 120 |
    (!is.na(patients$weight_kg) & (patients$weight_kg < 25 | patients$weight_kg > 250)) |
    (!is.na(patients$height_cm) & (patients$height_cm < 120 | patients$height_cm > 230)) |
    (!is.na(patients$dosage_mg) & (patients$dosage_mg < 0 | patients$dosage_mg > 5000))
  missing_mandatory <- rowSums(is.na(patients[, mandatory]) | patients[, mandatory] == "") > 0
  flags <- patients %>%
    mutate(
      missing_mandatory = missing_mandatory,
      age_dob_inconsistent = age_mismatch,
      clinical_outlier = invalid_ranges,
      quality_status = if_else(missing_mandatory | age_mismatch | invalid_ranges, "Review required", "OK")
    )
  summary <- data.frame(
    metric = c("Total records", "Records needing review", "Completeness average (%)", "Age-DOB inconsistencies", "Clinical outliers", "Missing mandatory fields"),
    value = c(
      nrow(patients),
      sum(flags$quality_status == "Review required", na.rm = TRUE),
      round(mean(completeness), 2),
      sum(age_mismatch, na.rm = TRUE),
      sum(invalid_ranges, na.rm = TRUE),
      sum(missing_mandatory, na.rm = TRUE)
    )
  )
  list(summary = summary, completeness = data.frame(field = names(completeness), completeness = round(as.numeric(completeness), 2)), flags = flags)
}
