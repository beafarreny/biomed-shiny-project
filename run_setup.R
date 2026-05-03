packages <- c("shiny", "shinydashboard", "DBI", "RSQLite", "RPostgres", "dplyr", "readr", "lubridate", "stringr", "DT", "ggplot2", "rmarkdown", "yaml", "bslib", "sodium", "shinyjs")
missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing) > 0) install.packages(missing)
source("R/db.R")
con <- connect_db()
initialize_database(con)
migrate_csv_to_db(con, "data/Hospital_Admissions_ULTIMATE.csv", username = "admin")
DBI::dbDisconnect(con)
message("Database initialized. Run shiny::runApp('.')")
