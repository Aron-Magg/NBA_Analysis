suppressPackageStartupMessages({
  library(corrplot)
  library(dplyr)
  library(ggplot2)
})

team_numeric_columns <- function(team_df, target = "win_flag") {
  numeric_df <- team_df %>%
    select(where(is.numeric))

  if (!target %in% names(numeric_df)) {
    stop(sprintf("Target column not found in numeric frame: %s", target), call. = FALSE)
  }

  numeric_df
}

compute_team_correlations <- function(team_df, target = "win_flag") {
  numeric_df <- team_numeric_columns(team_df, target = target)
  stats::cor(numeric_df, use = "pairwise.complete.obs", method = "pearson")
}

rank_team_features <- function(cor_mat, target = "win_flag") {
  if (!target %in% rownames(cor_mat)) {
    stop(sprintf("Target %s missing from correlation matrix.", target), call. = FALSE)
  }

  tibble::tibble(
    feature = rownames(cor_mat),
    correlation = unname(cor_mat[, target])
  ) %>%
    filter(feature != target) %>%
    mutate(abs_correlation = abs(correlation)) %>%
    arrange(desc(abs_correlation))
}

plot_team_correlation_heatmap <- function(cor_mat, output_path) {
  grDevices::svg(output_path, width = 14, height = 12)
  corrplot::corrplot(
    cor_mat,
    method = "color",
    type = "upper",
    order = "hclust",
    tl.col = "black",
    tl.cex = 0.75,
    addCoef.col = "black",
    number.cex = 0.45
  )
  grDevices::dev.off()
}

plot_target_correlation_heatmap <- function(ranked_df, output_path, target = "home_win_flag") {
  plot_df <- ranked_df %>%
    mutate(feature = factor(feature, levels = rev(feature)))

  plot <- ggplot2::ggplot(
    plot_df,
    ggplot2::aes(x = target, y = feature, fill = correlation)
  ) +
    ggplot2::geom_tile() +
    ggplot2::scale_fill_gradient2(low = "#b2182b", mid = "white", high = "#2166ac") +
    ggplot2::labs(
      title = "Feature correlation with target",
      x = NULL,
      y = NULL,
      fill = "Correlation"
    ) +
    ggplot2::theme_minimal(base_size = 11)

  grDevices::svg(output_path, width = 8, height = 10)
  print(plot)
  grDevices::dev.off()
}

save_team_correlation_outputs <- function(cor_mat, ranked_df) {
  utils::write.csv(
    tibble::as_tibble(cor_mat, rownames = "feature"),
    "outputs/team/correlation_matrix.csv",
    row.names = FALSE
  )
  utils::write.csv(ranked_df, "outputs/team/correlation_with_win.csv", row.names = FALSE)
}
