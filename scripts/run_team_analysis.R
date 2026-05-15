source("R/utils_db.R")
source("R/team_data_prep.R")
source("R/matchup_feature_analysis.R")
source("R/team_correlation_analysis.R")

dir.create("data/derived", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/team", recursive = TRUE, showWarnings = FALSE)

con <- get_db_connection()
on.exit(close_db_connection(con), add = TRUE)

assert_required_tables(con, c("game"))

game_df <- load_game_table(con)
if (nrow(game_df) == 0) {
  stop("Table `game` is empty.", call. = FALSE)
}

team_df <- build_team_game_dataset(game_df)
complete_games <- sum(!is.na(game_df$wl_home) & !is.na(game_df$wl_away))
validate_team_game_dataset(team_df, complete_games)
save_team_game_dataset(team_df)

team_history_df <- add_team_history_features(team_df, recent_games = 5)
matchup_df <- build_matchup_dataset(team_history_df)
validate_matchup_dataset(matchup_df)
save_matchup_dataset(matchup_df)

matchup_cor_mat <- compute_team_correlations(matchup_df, target = "home_win_flag")
ranked_df <- rank_team_features(matchup_cor_mat, target = "home_win_flag")

save_team_correlation_outputs(matchup_cor_mat, ranked_df)
plot_team_correlation_heatmap(matchup_cor_mat, "outputs/team/correlation_heatmap.svg")
plot_target_correlation_heatmap(ranked_df, "outputs/team/target_correlation_heatmap.svg")

message("Team matchup heatmaps completed. Outputs written to outputs/team/.")
