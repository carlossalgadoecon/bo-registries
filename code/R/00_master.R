################################################################################
# Project : Beneficial ownership registries around the world
# Script  : 00_master.R
# Purpose : Run the full pipeline. Open the project folder in RStudio (or set
#           the working directory to it) and run: source("code/R/00_master.R")
# Packages: dplyr, tidyr, readxl, readr, haven, ggplot2, scales
################################################################################

raw_dir  <- "data/raw"
out_data <- "output/data"
out_fig  <- "output/figures"
dir.create(out_data, showWarnings = FALSE, recursive = TRUE)
dir.create(out_fig,  showWarnings = FALSE, recursive = TRUE)

source("code/R/01_build_data.R")   # country-level dataset
source("code/R/02_figures.R")      # cumulative launches by group
source("code/R/03_maps.R")         # world maps

### End of script ###
