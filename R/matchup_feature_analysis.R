suppressPackageStartupMessages({
  library(dplyr)
})

rolling_mean_lag <- function(x, n) {
  if (length(x) == 0) {
    return(numeric(0))
  }

  vapply(
    seq_along(x),
    function(i) {
      if (i <= n) {
        return(NA_real_)
      }

      mean(x[(i - n):(i - 1)], na.rm = TRUE)
    },
    numeric(1)
  )
}

lag_days_between_games <- function(game_date) {
  game_day <- as.Date(game_date)
  as.numeric(game_day - dplyr::lag(game_day))
}

add_team_history_features <- function(team_df, recent_games = 5) {
  team_df %>%
    mutate(game_date = as.Date(game_date)) %>%
    arrange(season_id, team_id, game_date, game_id) %>%
    group_by(season_id, team_id) %>%
    mutate(
      games_before = dplyr::row_number() - 1L,
      prior_wins = dplyr::lag(cumsum(win_flag), default = 0),
      season_win_pct_prev = if_else(games_before > 0, prior_wins / games_before, NA_real_),
      rest_days_prev = lag_days_between_games(game_date),
      recent_win_pct_prev_5 = rolling_mean_lag(win_flag, recent_games),
      recent_pts_prev_5 = rolling_mean_lag(pts, recent_games),
      recent_pts_allowed_prev_5 = rolling_mean_lag(opp_pts, recent_games),
      recent_fg_pct_prev_5 = rolling_mean_lag(fg_pct, recent_games),
      recent_fg_pct_allowed_prev_5 = rolling_mean_lag(opp_fg_pct, recent_games),
      recent_ast_prev_5 = rolling_mean_lag(ast, recent_games),
      recent_reb_prev_5 = rolling_mean_lag(reb, recent_games),
      recent_tov_prev_5 = rolling_mean_lag(tov, recent_games),
      recent_plus_minus_prev_5 = rolling_mean_lag(plus_minus, recent_games)
    ) %>%
    ungroup()
}

build_matchup_dataset <- function(team_history_df) {
  home_df <- team_history_df %>%
    filter(is_home == 1L) %>%
    transmute(
      game_id,
      game_date,
      season_id,
      season_type,
      home_team_id = team_id,
      home_team_abbreviation = team_abbreviation,
      home_win_flag = win_flag,
      home_games_before = games_before,
      home_season_win_pct_prev = season_win_pct_prev,
      home_rest_days_prev = rest_days_prev,
      home_recent_win_pct_prev_5 = recent_win_pct_prev_5,
      home_recent_pts_prev_5 = recent_pts_prev_5,
      home_recent_pts_allowed_prev_5 = recent_pts_allowed_prev_5,
      home_recent_fg_pct_prev_5 = recent_fg_pct_prev_5,
      home_recent_fg_pct_allowed_prev_5 = recent_fg_pct_allowed_prev_5,
      home_recent_ast_prev_5 = recent_ast_prev_5,
      home_recent_reb_prev_5 = recent_reb_prev_5,
      home_recent_tov_prev_5 = recent_tov_prev_5,
      home_recent_plus_minus_prev_5 = recent_plus_minus_prev_5
    )

  away_df <- team_history_df %>%
    filter(is_home == 0L) %>%
    transmute(
      game_id,
      away_team_id = team_id,
      away_team_abbreviation = team_abbreviation,
      away_games_before = games_before,
      away_season_win_pct_prev = season_win_pct_prev,
      away_rest_days_prev = rest_days_prev,
      away_recent_win_pct_prev_5 = recent_win_pct_prev_5,
      away_recent_pts_prev_5 = recent_pts_prev_5,
      away_recent_pts_allowed_prev_5 = recent_pts_allowed_prev_5,
      away_recent_fg_pct_prev_5 = recent_fg_pct_prev_5,
      away_recent_fg_pct_allowed_prev_5 = recent_fg_pct_allowed_prev_5,
      away_recent_ast_prev_5 = recent_ast_prev_5,
      away_recent_reb_prev_5 = recent_reb_prev_5,
      away_recent_tov_prev_5 = recent_tov_prev_5,
      away_recent_plus_minus_prev_5 = recent_plus_minus_prev_5
    )

  home_df %>%
    inner_join(away_df, by = "game_id") %>%
    filter(
      home_games_before >= 5,
      away_games_before >= 5
    ) %>%
    mutate(
      diff_season_win_pct_prev = home_season_win_pct_prev - away_season_win_pct_prev,
      diff_rest_days_prev = home_rest_days_prev - away_rest_days_prev,
      diff_recent_win_pct_prev_5 = home_recent_win_pct_prev_5 - away_recent_win_pct_prev_5,
      diff_recent_pts_prev_5 = home_recent_pts_prev_5 - away_recent_pts_prev_5,
      diff_recent_pts_allowed_prev_5 = home_recent_pts_allowed_prev_5 - away_recent_pts_allowed_prev_5,
      diff_recent_fg_pct_prev_5 = home_recent_fg_pct_prev_5 - away_recent_fg_pct_prev_5,
      diff_recent_fg_pct_allowed_prev_5 = home_recent_fg_pct_allowed_prev_5 - away_recent_fg_pct_allowed_prev_5,
      diff_recent_ast_prev_5 = home_recent_ast_prev_5 - away_recent_ast_prev_5,
      diff_recent_reb_prev_5 = home_recent_reb_prev_5 - away_recent_reb_prev_5,
      diff_recent_tov_prev_5 = home_recent_tov_prev_5 - away_recent_tov_prev_5,
      diff_recent_plus_minus_prev_5 = home_recent_plus_minus_prev_5 - away_recent_plus_minus_prev_5
    )
}

validate_matchup_dataset <- function(matchup_df) {
  if (nrow(matchup_df) == 0) {
    stop("The matchup dataset is empty after feature engineering.", call. = FALSE)
  }

  if (!all(matchup_df$home_win_flag %in% c(0L, 1L))) {
    stop("home_win_flag must be binary.", call. = FALSE)
  }
}

save_matchup_dataset <- function(df, output_path = "data/derived/matchup_features.csv") {
  utils::write.csv(df, output_path, row.names = FALSE)
}
