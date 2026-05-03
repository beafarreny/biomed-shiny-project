# Advanced Integration of Persistent Storage, Quality Control, and Traceability in Reactive Applications

This repository contains a modular R Shiny application for a biomedical longitudinal admissions study. It imports the provided CSV into a persistent SQL database, validates new patient records, calculates database quality indicators, records audit logs, and generates an automated quality report.

## Main features
- SQL backend: PostgreSQL schema included, with SQLite fallback for local execution.
- Controlled CSV migration with data cleaning and typed fields.
- Modular Shiny architecture: dashboard, patient management, audit logs, and reports.
- Quality control: completeness, consistency, and clinical outlier detection.
- Defensive validation for data entry: patient ID/passport format, mandatory fields, age ranges, date-of-birth coherence, and clinical ranges.
- Traceability: created/modified user and timestamp plus detailed audit log table.
- Automated HTML report using RMarkdown.

## Quick start

```r
install.packages(c(
  "shiny", "shinydashboard", "DBI", "RSQLite", "RPostgres", "dplyr", "readr", "lubridate",
  "stringr", "DT", "ggplot2", "rmarkdown", "yaml", "bslib", "sodium", "shinyjs"
))

setwd("biomed_shiny_project")
source("R/db.R")
con <- connect_db()
initialize_database(con)
migrate_csv_to_db(con, "data/Hospital_Admissions_ULTIMATE.csv", username = "admin")
DBI::dbDisconnect(con)

shiny::runApp(".")
```

Demo users are created automatically:
- admin / admin123
- researcher / research123
- viewer / viewer123

## PostgreSQL deployment
1. Create a PostgreSQL database called `hospital_admissions`.
2. Run `db/schema_postgres.sql`.
3. Set environment variables: `PGHOST`, `PGPORT`, `PGDATABASE`, `PGUSER`, `PGPASSWORD`.
4. In `config.yml`, use the `postgres` profile or adapt `connect_db()` accordingly.

For classroom submission, the SQLite fallback lets the project run without server configuration, while the PostgreSQL schema documents the intended production relational model.
