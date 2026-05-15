suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
})

get_db_connection <- function(db_path = "Dataset/basketball/nba.sqlite") {
  if (!file.exists(db_path)) {
    stop(sprintf("Database not found: %s", db_path), call. = FALSE)
  }

  DBI::dbConnect(RSQLite::SQLite(), db_path)
}

close_db_connection <- function(con) {
  if (!is.null(con) && DBI::dbIsValid(con)) {
    DBI::dbDisconnect(con)
  }
}

assert_required_tables <- function(con, required_tables) {
  available_tables <- DBI::dbListTables(con)
  missing_tables <- setdiff(required_tables, available_tables)

  if (length(missing_tables) > 0) {
    stop(
      sprintf("Missing required tables: %s", paste(missing_tables, collapse = ", ")),
      call. = FALSE
    )
  }
}
