library(shiny)
library(shinydashboard)
library(shinyjs)
library(DBI)
library(dplyr)
library(DT)
library(ggplot2)
source("R/db.R")
source("R/validation.R")
source("R/quality.R")
source("modules/mod_dashboard.R")
source("modules/mod_records.R")
source("modules/mod_audit.R")
source("modules/mod_reports.R")

con <- connect_db()
initialize_database(con)
if (nrow(get_patients(con)) == 0 && file.exists("data/Hospital_Admissions_ULTIMATE.csv")) {
  migrate_csv_to_db(con, "data/Hospital_Admissions_ULTIMATE.csv", username = "admin")
}
onStop(function() DBI::dbDisconnect(con))

login_ui <- div(class = "login-box",
  box(width = 4, title = "Biomedical Study Login", status = "primary", solidHeader = TRUE,
      textInput("login_user", "Username", value = "admin"),
      passwordInput("login_password", "Password", value = "admin123"),
      actionButton("login_btn", "Login", class = "btn-primary"),
      br(), br(), textOutput("login_error"))
)

main_ui <- dashboardPage(
  dashboardHeader(title = "Biomedical Data Hub"),
  dashboardSidebar(
    sidebarMenu(id = "tabs",
      menuItem("Quality dashboard", tabName = "dashboard", icon = icon("chart-line")),
      menuItem("Records", tabName = "records", icon = icon("user-pen")),
      menuItem("Audit logs", tabName = "audit", icon = icon("clock-rotate-left")),
      menuItem("Reports", tabName = "reports", icon = icon("file-lines"))
    )
  ),
  dashboardBody(
    useShinyjs(),
    tags$head(tags$link(rel = "stylesheet", type = "text/css", href = "style.css")),
    tabItems(
      tabItem("dashboard", mod_dashboard_ui("dashboard")),
      tabItem("records", mod_records_ui("records")),
      tabItem("audit", mod_audit_ui("audit")),
      tabItem("reports", mod_reports_ui("reports"))
    )
  )
)

ui <- fluidPage(uiOutput("app_ui"))
server <- function(input, output, session) {
  current_user <- reactiveVal(NULL)
  refresh_trigger <- reactiveVal(Sys.time())
  patients_reactive <- reactive({ refresh_trigger(); get_patients(con) })
  output$app_ui <- renderUI({ if (is.null(current_user())) login_ui else main_ui })
  observeEvent(input$login_btn, {
    user <- authenticate_user(con, input$login_user, input$login_password)
    if (is.null(user)) output$login_error <- renderText("Invalid user or password.") else current_user(user)
  })
  mod_dashboard_server("dashboard", patients_reactive)
  mod_records_server("records", con, current_user, refresh_trigger)
  mod_audit_server("audit", con, refresh_trigger)
  mod_reports_server("reports", con, patients_reactive)
}
shinyApp(ui, server)
