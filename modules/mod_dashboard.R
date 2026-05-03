mod_dashboard_ui <- function(id) {
  ns <- NS(id)
  tagList(
    fluidRow(
      valueBoxOutput(ns("n_records")), valueBoxOutput(ns("n_review")), valueBoxOutput(ns("avg_complete"))
    ),
    fluidRow(
      box(width = 6, title = "Completeness by field", status = "primary", solidHeader = TRUE, plotOutput(ns("completeness_plot"))),
      box(width = 6, title = "Quality summary", status = "warning", solidHeader = TRUE, DT::DTOutput(ns("summary_table")))
    ),
    box(width = 12, title = "Records requiring review", status = "danger", solidHeader = TRUE, DT::DTOutput(ns("flagged_table")))
  )
}

mod_dashboard_server <- function(id, patients_reactive) {
  moduleServer(id, function(input, output, session) {
    q <- reactive(calculate_quality_metrics(patients_reactive()))
    output$n_records <- renderValueBox(valueBox(q()$summary$value[q()$summary$metric == "Total records"], "Total records", icon = icon("database"), color = "blue"))
    output$n_review <- renderValueBox(valueBox(q()$summary$value[q()$summary$metric == "Records needing review"], "Need review", icon = icon("triangle-exclamation"), color = "red"))
    output$avg_complete <- renderValueBox(valueBox(paste0(q()$summary$value[q()$summary$metric == "Completeness average (%)"], "%"), "Average completeness", icon = icon("check"), color = "green"))
    output$summary_table <- DT::renderDT(DT::datatable(q()$summary, rownames = FALSE, options = list(dom = 't')))
    output$flagged_table <- DT::renderDT({
      DT::datatable(q()$flags %>% dplyr::filter(quality_status == "Review required"), rownames = FALSE, options = list(pageLength = 8, scrollX = TRUE))
    })
    output$completeness_plot <- renderPlot({
      ggplot(q()$completeness, aes(x = reorder(field, completeness), y = completeness)) +
        geom_col() + coord_flip() + ylim(0, 100) + labs(x = NULL, y = "Completeness (%)") + theme_minimal()
    })
  })
}
