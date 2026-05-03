mod_reports_ui <- function(id) {
  ns <- NS(id)
  box(width = 12, title = "Automated quality report", status = "primary", solidHeader = TRUE,
      p("Generate an HTML report with the current database status, quality indicators, and audit summary."),
      downloadButton(ns("download_report"), "Download HTML report"))
}
mod_reports_server <- function(id, con, patients_reactive) {
  moduleServer(id, function(input, output, session) {
    output$download_report <- downloadHandler(
      filename = function() paste0("quality_report_", Sys.Date(), ".html"),
      content = function(file) {
        tmp <- tempfile(fileext = ".html")
        rmarkdown::render("reports/quality_report.Rmd", output_file = tmp, params = list(patients = patients_reactive(), audit = get_audit_logs(con)), envir = new.env(parent = globalenv()), quiet = TRUE)
        file.copy(tmp, file, overwrite = TRUE)
      }
    )
  })
}
