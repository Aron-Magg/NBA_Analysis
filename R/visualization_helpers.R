suppressPackageStartupMessages({
  library(ggplot2)
})

project_theme <- function() {
  ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      plot.title = element_text(face = "bold"),
      panel.grid.minor = element_blank()
    )
}
