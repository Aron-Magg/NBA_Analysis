# Shared utilities for the NBA analysis project.
# These helpers centralize path resolution, dataset access, and small
# transformations reused across the cleaning and modelling scripts.

find_project_root <- function(start = getwd()) {
  current_dir <- normalizePath(start, winslash = "/", mustWork = TRUE)
  root_markers <- c(
    "Main.rmd",
    file.path("scr", "00_project_utils_v1.R"),
    "renv.lock"
  )

  repeat {
    has_all_markers <- all(file.exists(file.path(current_dir, root_markers)))

    if (has_all_markers) {
      return(current_dir)
    }

    parent_dir <- dirname(current_dir)

    if (identical(parent_dir, current_dir)) {
      stop("Unable to locate the project root starting from: ", start)
    }

    current_dir <- parent_dir
  }
}

dataset_name <- "historical-nba-data-and-player-box-scores"

# Central colour palette for the whole project.
# Keeping every hex code in one place guarantees that every plot uses the exact
# same colours. Think of it as the project's "brand colours": change it here
# once and every chart updates automatically.
nba_colors <- c(
  loss   = "#DC2626", # red    -> home losses / negative correlations
  win    = "#16A34A", # green  -> home wins / positive correlations / active players
  accent = "#2563EB", # blue   -> the main highlight colour (histograms, trend lines)
  purple = "#7C3AED", # purple -> height-related plots
  orange = "#EA580C", # orange -> weight-related plots
  cyan   = "#0891B2", # cyan   -> experience-related plots
  gold   = "#D97706", # amber  -> secondary highlight colour
  pink   = "#DB2777", # pink   -> extra categorical colour
  teal   = "#0D9488", # teal   -> extra categorical colour
  away   = "#DC2626", # red    -> "away" games (alias of loss for readability)
  home   = "#2563EB"  # blue   -> "home" games (alias of accent for readability)
)

# Helper to fetch a palette colour as a PLAIN (unnamed) string.
# Why this matters: indexing with single brackets, e.g. nba_colors["accent"],
# returns a *named* value ("accent" = "#2563EB"). When such a named value is
# passed straight to ggplot2 (fill = ..., colour = ...), ggplot can treat the
# name as data and silently fall back to its default grey instead of the real
# hex code. Wrapping the lookup in nba_col() strips the name and guarantees the
# intended colour is always used.
nba_col <- function(name) {
  unname(nba_colors[name])
}

dataset_root <- function(project_root = ".") {
  file.path(project_root, "Dataset", dataset_name)
}

latest_dataset_dir <- function(project_root = ".") {
  # Pick the most recent dated download folder so every script works on the
  # latest available snapshot of the Kaggle dataset.
  root_dir <- dataset_root(project_root)

  if (!dir.exists(root_dir)) {
    stop("Dataset directory not found: ", root_dir)
  }

  dated_dirs <- list.dirs(root_dir, recursive = FALSE, full.names = TRUE)
  dated_dirs <- dated_dirs[grepl("^\\d{4}-\\d{2}-\\d{2}$", basename(dated_dirs))]

  if (length(dated_dirs) == 0) {
    stop("No dated dataset folders found in: ", root_dir)
  }

  dated_dirs[which.max(as.Date(basename(dated_dirs)))]
}

read_nba_csv <- function(file_name, project_root = ".") {
  # Read one CSV from the latest dataset snapshot and fail fast if the file is
  # missing, so data issues surface immediately.
  csv_path <- file.path(latest_dataset_dir(project_root), file_name)

  if (!file.exists(csv_path)) {
    stop("Missing dataset file: ", csv_path)
  }

  readr::read_csv(csv_path, show_col_types = FALSE)
}

filter_regular_season_from_2000 <- function(df,
                                            date_col = "gameDate",
                                            type_col = "gameType") {
  # Restrict the analysis to the modern NBA and to regular-season games only.
  # The raw dataset spans from 1947 to today and includes playoffs/preseason;
  # we keep only comparable, modern, regular-season games.
  df[[date_col]] <- as.Date(df[[date_col]]) # turn the text date column into a real Date

  df |>
    dplyr::filter(
      .data[[type_col]] == "Regular Season",          # drop playoffs / preseason / all-star
      .data[[date_col]] >= as.Date("2000-01-01")       # keep games from the year 2000 onward
    )
}

lagged_rollmean <- function(x, k = 5) {
  # Compute a rolling mean over the previous k observations, excluding the
  # current row to avoid target leakage.
  # "Leakage" = accidentally using information from the game we are trying to
  # predict. By lagging, the average for game N only looks at games N-1..N-5.
  slider::slide_dbl(
    x,                 # the numeric vector to average (e.g. minutes per game)
    ~ mean(.x),        # the function applied to each rolling window: a simple mean
    .before = k - 1,   # window = current row + (k-1) previous rows = k rows total
    .complete = TRUE   # return NA until a full window of k rows is available
  ) |>
    dplyr::lag()       # shift everything forward by 1 so the current game is excluded
}

preprocessed_dir <- function(project_root = ".") {
  file.path(project_root, "Dataset", "preprocessed")
}

ensure_preprocessed_dir <- function(project_root = ".") {
  # Ensure the folder for cleaned datasets exists before writing outputs.
  dir_path <- preprocessed_dir(project_root)
  dir.create(dir_path, recursive = TRUE, showWarnings = FALSE)
  dir_path
}

output_dir <- function(project_root = ".") {
  file.path(project_root, "Output")
}

ensure_output_dir <- function(project_root = ".") {
  # Ensure the folder for report artifacts exists before writing figures.
  dir_path <- output_dir(project_root)
  dir.create(dir_path, recursive = TRUE, showWarnings = FALSE)
  dir_path
}

home_win_to_numeric <- function(x) {
  # Convert the home_win factor ("0"/"1") into a numeric 0/1 vector.
  # Going through as.character first avoids R's classic trap where as.numeric()
  # of a factor returns the internal level codes (1/2) instead of the labels.
  as.numeric(as.character(x))
}
