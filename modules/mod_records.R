mod_records_ui <- function(id) {
  ns <- NS(id)
  tagList(
    box(width = 12, title = "Current database records", status = "primary", solidHeader = TRUE, DT::DTOutput(ns("patients_table"))),
    box(width = 12, title = "Create or update patient record", status = "success", solidHeader = TRUE,
      fluidRow(
        column(4, textInput(ns("patient_id"), "Patient ID / Passport", placeholder = "P-1234 or AB123456"), dateInput(ns("date_of_birth"), "Date of birth"), numericInput(ns("age"), "Age", NA, min = 0, max = 120), selectInput(ns("sex"), "Sex", c("Female", "Male", "Other"))),
        column(4, numericInput(ns("weight_kg"), "Weight (kg)", NA), numericInput(ns("height_cm"), "Height (cm)", NA), selectInput(ns("blood_type"), "Blood type", c("", "A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-")), textInput(ns("diagnosis_code"), "Diagnosis code", placeholder = "e.g., J45")),
        column(4, numericInput(ns("dosage_mg"), "Dosage (mg)", NA, min = 0), selectInput(ns("smoker"), "Smoker", c("Unknown" = NA, "Yes" = TRUE, "No" = FALSE)), textInput(ns("doctor_name"), "Doctor name"), br(), actionButton(ns("save"), "Validate and save", class = "btn-success"))
      ),
      verbatimTextOutput(ns("validation_messages"))
    )
  )
}

mod_records_server <- function(id, con, current_user, refresh_trigger) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    patients <- reactive({ refresh_trigger(); get_patients(con) })
    output$patients_table <- DT::renderDT(DT::datatable(patients(), selection = "single", rownames = FALSE, options = list(pageLength = 10, scrollX = TRUE)))
    observeEvent(input$patients_table_rows_selected, {
      row <- patients()[input$patients_table_rows_selected, ]
      updateTextInput(session, "patient_id", value = row$patient_id)
      updateDateInput(session, "date_of_birth", value = as.Date(row$date_of_birth))
      updateNumericInput(session, "age", value = row$age)
      updateSelectInput(session, "sex", selected = row$sex)
      updateNumericInput(session, "weight_kg", value = row$weight_kg)
      updateNumericInput(session, "height_cm", value = row$height_cm)
      updateSelectInput(session, "blood_type", selected = row$blood_type)
      updateTextInput(session, "diagnosis_code", value = row$diagnosis_code)
      updateNumericInput(session, "dosage_mg", value = row$dosage_mg)
      updateSelectInput(session, "smoker", selected = as.logical(row$smoker))
      updateTextInput(session, "doctor_name", value = row$doctor_name)
    })
    record <- reactive(list(
      patient_id = normalize_patient_id(input$patient_id), date_of_birth = input$date_of_birth, age = input$age,
      sex = input$sex, weight_kg = input$weight_kg, height_cm = input$height_cm,
      blood_type = ifelse(input$blood_type == "", NA, input$blood_type), diagnosis_code = toupper(input$diagnosis_code),
      dosage_mg = input$dosage_mg, smoker = as.logical(input$smoker), doctor_name = input$doctor_name
    ))
    validation <- reactive(validate_patient_record(record()))
    output$validation_messages <- renderText({
      v <- validation(); if (v$valid) "Validation passed. Record can be submitted." else paste(v$errors, collapse = "\n")
    })
    observeEvent(input$save, {
      v <- validation()
      if (!v$valid) { showNotification(paste(v$errors, collapse = "\n"), type = "error", duration = 8); return() }
      exists <- DBI::dbGetQuery(con, "SELECT patient_id FROM patients WHERE patient_id = ?", params = list(record()$patient_id))
      if (nrow(exists) == 0) insert_patient(con, record(), current_user()$username) else update_patient(con, record(), current_user()$username)
      refresh_trigger(Sys.time())
      showNotification("Record saved with audit trail.", type = "message")
    })
  })
}
