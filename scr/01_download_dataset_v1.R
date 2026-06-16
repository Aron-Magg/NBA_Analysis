#!/usr/bin/env Rscript

# Download the raw Kaggle dataset into the project structure.
# The script is intentionally R-first; the only Python bridge left in the core
# project is the reticulate call used to reach kagglehub.

suppressPackageStartupMessages({
  library(fs)
  library(readr)
  library(reticulate)
})

DATASET_REF <- "eoinamoore/historical-nba-data-and-player-box-scores"

`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0 || identical(x, "")) y else x
}

resolve_script_dir <- function() {
  file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)

  if (length(file_arg) > 0) {
    return(dirname(normalizePath(sub("^--file=", "", file_arg[1]), winslash = "/", mustWork = TRUE)))
  }

  normalizePath(file.path(getwd(), "scr"), winslash = "/", mustWork = TRUE)
}

source(file.path(resolve_script_dir(), "00_project_utils_v1.R"))

parse_args <- function() {
  args <- commandArgs(trailingOnly = TRUE)

  output_dir <- NULL
  copy_only <- FALSE

  i <- 1
  while (i <= length(args)) {
    if (args[i] == "--copy-only") {
      copy_only <- TRUE
    } else if (args[i] == "--output-dir") {
      i <- i + 1
      output_dir <- args[i]
    } else {
      stop("Unknown argument: ", args[i])
    }
    i <- i + 1
  }

  list(
    output_dir = output_dir,
    copy_only = copy_only
  )
}

resolve_download_output_dir <- function(project_root, output_dir = NULL) {
  # Store every download under a date-stamped folder to keep snapshots
  # reproducible and auditable.
  date_folder <- as.character(Sys.Date())

  if (!is.null(output_dir)) {
    base_path <- output_dir
    if (!path_is_absolute(base_path)) {
      base_path <- path(project_root, base_path)
    }
  } else {
    base_path <- dataset_root(project_root)
  }

  path(base_path, date_folder)
}

download_dataset <- function(project_root = ".", output_dir = NULL, copy_only = FALSE) {
  # Download the dataset once, then either copy the CSVs directly or load and
  # rewrite them with readr when a normalized export is desired.
  resolved_root <- find_project_root(project_root)
  kagglehub <- import("kagglehub")
  source_dir <- kagglehub$dataset_download(DATASET_REF)

  target_dir <- resolve_download_output_dir(resolved_root, output_dir)
  dir_create(target_dir)

  csv_files <- dir_ls(source_dir, recurse = TRUE, glob = "*.csv")

  if (length(csv_files) == 0) {
    stop("No CSV files found in downloaded dataset: ", source_dir)
  }

  cat("Dataset source:", DATASET_REF, "\n")
  cat("Downloaded dataset dir:", source_dir, "\n")
  cat("Output dir:", target_dir, "\n")
  cat("Found CSV tables:", length(csv_files), "\n\n")

  for (csv_file in sort(csv_files)) {
    relative_path <- path_rel(csv_file, start = source_dir)
    output_path <- path(target_dir, relative_path)
    dir_create(path_dir(output_path))

    if (copy_only) {
      file_copy(csv_file, output_path, overwrite = TRUE)
      rows_info <- "not loaded"
    } else {
      df <- read_csv(csv_file, show_col_types = FALSE)
      write_csv(df, output_path)
      rows_info <- nrow(df)
    }

    cat("Saved:", relative_path, "| rows:", rows_info, "\n")
  }

  cat("\nDone.\n")

  invisible(target_dir)
}

main <- function() {
  args <- parse_args()
  download_dataset(
    project_root = getwd(),
    output_dir = args$output_dir,
    copy_only = args$copy_only
  )
}

if (sys.nframe() == 0) {
  main()
}
