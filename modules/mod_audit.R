mod_audit_ui <- function(id) {
  ns <- NS(id)
  box(width = 12, title = "Traceability and audit logs", status = "info", solidHeader = TRUE, DT::DTOutput(ns("audit_table")))
}
mod_audit_server <- function(id, con, refresh_trigger) {
  moduleServer(id, function(input, output, session) {
    logs <- reactive({ refresh_trigger(); get_audit_logs(con) })
    output$audit_table <- DT::renderDT(DT::datatable(logs(), rownames = FALSE, options = list(pageLength = 15, scrollX = TRUE)))
  })
}
