source("R/utils_db.R")

dir.create("outputs/player", recursive = TRUE, showWarnings = FALSE)

con <- get_db_connection()
on.exit(close_db_connection(con), add = TRUE)

tables_df <- tibble::tibble(table_name = DBI::dbListTables(con))

feasibility_df <- tibble::tibble(
  required_component = c(
    "player_game_boxscore",
    "minutes_played_target",
    "player_previous_game_features",
    "game_identifier",
    "player_identifier",
    "substitution_events_only"
  ),
  available = c(
    any(tables_df$table_name %in% c("player_game_boxscore", "player_boxscore", "player_stats")),
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    TRUE
  ),
  detail = c(
    "No player-level boxscore table exists in the current SQLite schema.",
    "Minutes are not stored explicitly in any available table.",
    "Without player-game minutes/stat lines, lagged player performance features cannot be built reliably.",
    "The schema contains `game_id` in `play_by_play` and `inactive_players`.",
    "The schema contains player ids in `play_by_play`, `inactive_players`, and `common_player_info`.",
    "Substitutions exist in `play_by_play`, but starters/full stint reconstruction is incomplete without player boxscores or lineups."
  )
)

utils::write.csv(
  feasibility_df,
  "outputs/player/minutes_regression_feasibility.csv",
  row.names = FALSE
)

writeLines(
  c(
    "Minutes regression task status: blocked by current dataset schema.",
    "Reason: the SQLite database lacks a player-game boxscore table with minutes played.",
    "Implication: no reliable player-game heatmap for feature selection is produced in this version."
  ),
  "outputs/player/minutes_regression_note.txt"
)

message("Player minutes feasibility audit completed. Outputs written to outputs/player/.")
