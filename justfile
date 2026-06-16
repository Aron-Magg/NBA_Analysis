set shell := ["zsh", "-cu"]

# Show all available recipes
default:
    @just --list

# Restore the R project environment with renv
restore-r-env:
    Rscript -e "options(repos = c(CRAN = 'https://cloud.r-project.org')); if (!requireNamespace('renv', quietly = TRUE)) install.packages('renv'); renv::restore(prompt = FALSE)"

# Download the Kaggle dataset into Dataset/
download-dataset:
    Rscript scr/01_download_dataset_v1.R --copy-only

# Execute all chunks in Main.rmd via knitr (also builds the cleaned datasets)
run-main-knit:
    Rscript -e "knitr::knit('Main.rmd', output = tempfile(fileext = '.md'), quiet = FALSE)"

# Render Main.rmd to HTML if pandoc is available
render-main:
    Rscript -e "if (!rmarkdown::pandoc_available()) stop('Pandoc is not available on this machine.'); rmarkdown::render('Main.rmd', quiet = FALSE)"

# Render presentation.qmd to HTML (Quarto reveal.js)
render-presentation:
    quarto render presentation.qmd

# Restore the R environment and verify Main.rmd runs end to end
all: restore-r-env run-main-knit
