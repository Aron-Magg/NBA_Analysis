set shell := ["zsh", "-cu"]

default:
    @echo "Available commands:"
    @echo "  just chat-log        Start the AI chat log viewer"
    @echo "  just download-dataset Download the Kaggle dataset into Dataset/"
    @echo "  just install-r-desktop Auto-install R and RStudio for the current OS"
    @echo "  just r-install       Install the R packages used by the project"
    @echo "  just team-analysis   Run the matchup heatmap workflow for winner prediction"
    @echo "  just player-analysis Run the minutes-regression feasibility audit"
    @echo "  just reports         Render the feature heatmaps report"
    @echo ""
    @echo "Open the viewer at http://localhost:8123/index.html"

chat-log port="8123":
    @echo "Open http://localhost:{{port}}/index.html"
    python3 -m http.server {{port}} --directory ai_support

download-dataset:
    uv run python scr/download_dataset.py

install-r-desktop:
    python3 scripts/install_r_rstudio.py

r-install:
    Rscript scripts/install_r_packages.R

team-analysis:
    Rscript scripts/run_team_analysis.R

player-analysis:
    Rscript scripts/run_player_analysis.R

run-all:
    Rscript scripts/run_all.R

reports:
    quarto render reports/feature_heatmaps_report.qmd
