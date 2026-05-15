packages <- c(
  "DBI", "RSQLite", "dplyr", "ggplot2",
  "corrplot", "tibble", "scales"
)

project_library <- file.path(getwd(), ".Rlib")
if (!dir.exists(project_library)) {
  dir.create(project_library, recursive = TRUE, showWarnings = FALSE)
}

.libPaths(c(project_library, .libPaths()))

installed <- rownames(installed.packages())
missing <- setdiff(packages, installed)

if (length(missing) > 0) {
  install.packages(
    missing,
    repos = "https://cloud.r-project.org",
    lib = project_library
  )
} else {
  message("All required R packages are already installed.")
}
