suppressPackageStartupMessages({
  library(dplyr)
})

load_play_by_play_scoring <- function(con) {
  DBI::dbGetQuery(
    con,
    "
    SELECT
      game_id,
      eventmsgtype,
      player1_id,
      player1_name,
      COALESCE(homedescription, visitordescription) AS event_description
    FROM play_by_play
    WHERE eventmsgtype IN (1, 3)
      AND player1_id IS NOT NULL
    "
  ) %>%
    tibble::as_tibble()
}

load_draft_history <- function(con) {
  DBI::dbReadTable(con, "draft_history") %>%
    tibble::as_tibble()
}

load_draft_combine_stats <- function(con) {
  DBI::dbReadTable(con, "draft_combine_stats") %>%
    tibble::as_tibble()
}

derive_event_points <- function(pbp_df) {
  pbp_df %>%
    mutate(
      event_description = as.character(event_description),
      is_miss = grepl("^MISS", event_description),
      is_three = grepl("3PT", event_description),
      made_fg = if_else(eventmsgtype == 1L, 1L, 0L),
      made_fg3 = if_else(eventmsgtype == 1L & is_three, 1L, 0L),
      made_ft = if_else(eventmsgtype == 3L & !is_miss, 1L, 0L),
      event_points = dplyr::case_when(
        eventmsgtype == 1L & is_three ~ 3L,
        eventmsgtype == 1L ~ 2L,
        eventmsgtype == 3L & !is_miss ~ 1L,
        TRUE ~ 0L
      )
    )
}

build_player_career_scoring <- function(pbp_scoring_df, draft_df) {
  player_scoring <- pbp_scoring_df %>%
    group_by(player_id = as.character(player1_id), player_name = as.character(player1_name)) %>%
    summarise(
      games_with_scoring_events = n_distinct(game_id),
      fgm_career = sum(made_fg, na.rm = TRUE),
      fg3m_career = sum(made_fg3, na.rm = TRUE),
      ftm_career = sum(made_ft, na.rm = TRUE),
      career_total_points = sum(event_points, na.rm = TRUE),
      .groups = "drop"
    )

  draft_clean <- draft_df %>%
    transmute(
      player_id = as.character(person_id),
      draft_season = as.character(season),
      round_number = as.integer(round_number),
      overall_pick = as.integer(overall_pick)
    ) %>%
    filter(!is.na(overall_pick)) %>%
    arrange(player_id, overall_pick) %>%
    distinct(player_id, .keep_all = TRUE)

  player_scoring %>%
    inner_join(draft_clean, by = "player_id") %>%
    mutate(
      draft_group = if_else(overall_pick <= 14L, "lottery", "non_lottery"),
      points_per_scoring_game = career_total_points / pmax(games_with_scoring_events, 1L)
    ) %>%
    arrange(draft_group, desc(career_total_points))
}

build_player_model_dataset <- function(player_scoring_df, combine_df) {
  combine_clean <- combine_df %>%
    transmute(
      player_id = as.character(player_id),
      combine_season = as.character(season),
      height_wo_shoes = as.numeric(height_wo_shoes),
      height_w_shoes = as.numeric(height_w_shoes),
      wingspan = as.numeric(wingspan),
      standing_reach = as.numeric(standing_reach),
      standing_vertical_leap = as.numeric(standing_vertical_leap),
      max_vertical_leap = as.numeric(max_vertical_leap),
      lane_agility_time = as.numeric(lane_agility_time),
      modified_lane_agility_time = as.numeric(modified_lane_agility_time),
      three_quarter_sprint = as.numeric(three_quarter_sprint),
      bench_press = as.numeric(bench_press)
    ) %>%
    arrange(player_id, combine_season) %>%
    distinct(player_id, .keep_all = TRUE)

  player_scoring_df %>%
    inner_join(combine_clean, by = "player_id") %>%
    filter(
      !is.na(career_total_points),
      !is.na(overall_pick),
      !is.na(round_number),
      !is.na(height_wo_shoes),
      !is.na(wingspan),
      !is.na(standing_reach),
      !is.na(max_vertical_leap),
      !is.na(lane_agility_time),
      !is.na(three_quarter_sprint),
      !is.na(bench_press)
    )
}

validate_player_dataset <- function(player_df) {
  if (any(is.na(player_df$overall_pick))) {
    stop("Player dataset contains NA overall_pick values.", call. = FALSE)
  }

  if (!all(player_df$draft_group %in% c("lottery", "non_lottery"))) {
    stop("Unexpected draft_group values found.", call. = FALSE)
  }
}

save_player_dataset <- function(df, output_path) {
  utils::write.csv(df, output_path, row.names = FALSE)
}
