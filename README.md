# NBA_Analysis

R project template focused on feature selection heatmaps for two later modeling tasks:

- classification: predicting the winner of a game from pregame matchup indicators built from previous games
- regression: predicting player minutes played, pending a reliable player-game minutes source

## Commands

- `just install-r-desktop`: detect the current OS and start the automatic R + RStudio installation flow
- `just r-install`: install the R packages used by the project
- `just team-analysis`: build pregame matchup features and export the winner-prediction heatmaps as SVG
- `just player-analysis`: audit whether the current database supports a valid player-game minutes regression task
- `just run-all`: run both analysis pipelines
- `just reports`: render the combined heatmaps report

## Expected environment

The repository includes a bootstrap command for R and RStudio, but the actual installation still depends on the package manager available on the host OS:

- Windows: `winget`
- macOS: `brew`
- Arch Linux: `pacman`, plus `yay` or `paru` when `rstudio-desktop` is not in the configured repos
- Debian/Ubuntu: `apt-get`
- Fedora: `dnf`
- openSUSE: `zypper`

The analysis scripts assume:

- `Rscript` is installed and available in `PATH`
- the required R packages are installed
- `quarto` is installed if you want to render the reports
