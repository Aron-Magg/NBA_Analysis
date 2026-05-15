suppressPackageStartupMessages({
  library(dplyr)
})

load_game_table <- function(con) {
  DBI::dbReadTable(con, "game") %>%
    tibble::as_tibble() %>%
    distinct(game_id, .keep_all = TRUE)
}

build_team_game_dataset <- function(game_df) {
  home_df <- game_df %>%
    transmute(
      game_id = as.character(game_id),
      game_date = as.character(game_date),
      season_id = as.character(season_id),
      season_type = as.character(season_type),
      team_id = as.character(team_id_home),
      team_abbreviation = as.character(team_abbreviation_home),
      is_home = 1L,
      win_flag = dplyr::if_else(wl_home == "W", 1L, 0L, missing = NA_integer_),
      fgm = as.numeric(fgm_home),
      fga = as.numeric(fga_home),
      fg_pct = as.numeric(fg_pct_home),
      fg3m = as.numeric(fg3m_home),
      fg3a = as.numeric(fg3a_home),
      fg3_pct = as.numeric(fg3_pct_home),
      ftm = as.numeric(ftm_home),
      fta = as.numeric(fta_home),
      ft_pct = as.numeric(ft_pct_home),
      oreb = as.numeric(oreb_home),
      dreb = as.numeric(dreb_home),
      reb = as.numeric(reb_home),
      ast = as.numeric(ast_home),
      stl = as.numeric(stl_home),
      blk = as.numeric(blk_home),
      tov = as.numeric(tov_home),
      pf = as.numeric(pf_home),
      pts = as.numeric(pts_home),
      plus_minus = as.numeric(plus_minus_home),
      opp_pts = as.numeric(pts_away),
      opp_fg_pct = as.numeric(fg_pct_away)
    )

  away_df <- game_df %>%
    transmute(
      game_id = as.character(game_id),
      game_date = as.character(game_date),
      season_id = as.character(season_id),
      season_type = as.character(season_type),
      team_id = as.character(team_id_away),
      team_abbreviation = as.character(team_abbreviation_away),
      is_home = 0L,
      win_flag = dplyr::if_else(wl_away == "W", 1L, 0L, missing = NA_integer_),
      fgm = as.numeric(fgm_away),
      fga = as.numeric(fga_away),
      fg_pct = as.numeric(fg_pct_away),
      fg3m = as.numeric(fg3m_away),
      fg3a = as.numeric(fg3a_away),
      fg3_pct = as.numeric(fg3_pct_away),
      ftm = as.numeric(ftm_away),
      fta = as.numeric(fta_away),
      ft_pct = as.numeric(ft_pct_away),
      oreb = as.numeric(oreb_away),
      dreb = as.numeric(dreb_away),
      reb = as.numeric(reb_away),
      ast = as.numeric(ast_away),
      stl = as.numeric(stl_away),
      blk = as.numeric(blk_away),
      tov = as.numeric(tov_away),
      pf = as.numeric(pf_away),
      pts = as.numeric(pts_away),
      plus_minus = as.numeric(plus_minus_away),
      opp_pts = as.numeric(pts_home),
      opp_fg_pct = as.numeric(fg_pct_home)
    )

  bind_rows(home_df, away_df) %>%
    filter(!is.na(win_flag)) %>%
    arrange(game_date, game_id, desc(is_home))
}

validate_team_game_dataset <- function(team_df, expected_games) {
  if (nrow(team_df) != (2 * expected_games)) {
    stop("Each complete game must expand to exactly two team rows.", call. = FALSE)
  }

  if (!all(team_df$win_flag %in% c(0L, 1L))) {
    stop("win_flag must be binary.", call. = FALSE)
  }

  required_columns <- c(
    "fgm", "fga", "fg_pct", "fg3m", "fg3a", "fg3_pct", "ftm", "fta", "ft_pct",
    "oreb", "dreb", "reb", "ast", "stl", "blk", "tov", "pf", "pts", "plus_minus",
    "opp_pts", "opp_fg_pct"
  )

  missing_required <- required_columns[!required_columns %in% names(team_df)]
  if (length(missing_required) > 0) {
    stop(
      sprintf("Missing required team columns: %s", paste(missing_required, collapse = ", ")),
      call. = FALSE
    )
  }
}

save_team_game_dataset <- function(df, output_path = "data/derived/team_game_features.csv") {
  utils::write.csv(df, output_path, row.names = FALSE)
}
