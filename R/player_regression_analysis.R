suppressPackageStartupMessages({
  library(dplyr)
  library(ggplot2)
})

split_player_groups <- function(player_df) {
  list(
    train = player_df %>% filter(draft_group == "lottery"),
    test = player_df %>% filter(draft_group == "non_lottery")
  )
}

fit_lottery_model <- function(train_df) {
  stats::lm(
    career_total_points ~ overall_pick + round_number + height_wo_shoes +
      wingspan + standing_reach + max_vertical_leap + lane_agility_time +
      three_quarter_sprint + bench_press,
    data = train_df
  )
}

predict_non_lottery <- function(model, test_df) {
  test_df %>%
    mutate(
      predicted_career_total_points = stats::predict(model, newdata = test_df),
      residual = career_total_points - predicted_career_total_points
    )
}

evaluate_predictions <- function(pred_df) {
  actual <- pred_df$career_total_points
  predicted <- pred_df$predicted_career_total_points
  residuals <- actual - predicted
  sse <- sum(residuals^2, na.rm = TRUE)
  sst <- sum((actual - mean(actual, na.rm = TRUE))^2, na.rm = TRUE)

  tibble::tibble(
    rmse = sqrt(mean(residuals^2, na.rm = TRUE)),
    mae = mean(abs(residuals), na.rm = TRUE),
    rsq = if (sst == 0) NA_real_ else 1 - (sse / sst)
  )
}

build_player_group_summary <- function(player_df) {
  player_df %>%
    group_by(draft_group) %>%
    summarise(
      players = n(),
      avg_points = mean(career_total_points, na.rm = TRUE),
      median_points = median(career_total_points, na.rm = TRUE),
      avg_fgm = mean(fgm_career, na.rm = TRUE),
      avg_games = mean(games_with_scoring_events, na.rm = TRUE),
      .groups = "drop"
    )
}

plot_player_group_comparison <- function(player_df, output_path) {
  plot <- ggplot(
    player_df,
    aes(x = draft_group, y = career_total_points, fill = draft_group)
  ) +
    geom_boxplot(alpha = 0.8, outlier.alpha = 0.2) +
    scale_y_continuous(labels = scales::label_number(big.mark = ",")) +
    labs(
      title = "Career total points by draft group",
      x = "Draft group",
      y = "Career total points"
    ) +
    theme_minimal(base_size = 12) +
    theme(legend.position = "none")

  grDevices::svg(output_path, width = 9, height = 6)
  print(plot)
  grDevices::dev.off()
}

save_player_outputs <- function(summary_df, model, pred_df, metrics_df) {
  coefficient_df <- as.data.frame(summary(model)$coefficients)
  coefficient_df$term <- rownames(coefficient_df)
  rownames(coefficient_df) <- NULL

  utils::write.csv(summary_df, "outputs/player/player_group_summary.csv", row.names = FALSE)
  utils::write.csv(coefficient_df, "outputs/player/lottery_lm_coefficients.csv", row.names = FALSE)
  utils::write.csv(pred_df, "outputs/player/non_lottery_predictions.csv", row.names = FALSE)
  utils::write.csv(metrics_df, "outputs/player/non_lottery_metrics.csv", row.names = FALSE)
}
