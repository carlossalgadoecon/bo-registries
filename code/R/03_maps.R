################################################################################
# Project : Beneficial ownership registries around the world
# Script  : 03_maps.R
# Purpose : World maps of live BO registries (by income group, by public access)
# Inputs  : output/data/bo_registries_2025.dta
#           data/raw/maps/wb_world_coords.dta, data/raw/maps/world_map_ids.csv
#           (World Bank Official Boundaries, converted with shp2dta)
# Outputs : output/figures/map1_bo_income.png, output/figures/map2_bo_public_access.png
################################################################################

suppressPackageStartupMessages({
  library(dplyr); library(haven); library(readr); library(ggplot2)
})

#*******************************************************************************
# A. Map geometry
#*******************************************************************************

# The World Bank boundaries use a few older codes; translate them to ISO3
old_codes <- c(ROM = "ROU", ZAR = "COD", TMP = "TLS", KSV = "XKX", ADO = "AND", IMY = "IMN")

ids <- read_csv(file.path(raw_dir, "maps", "world_map_ids.csv"), show_col_types = FALSE) |>
  mutate(iso3 = coalesce(unname(old_codes[wb_code]), wb_code))

# Each polygon starts after a row with missing coordinates
coords <- read_dta(file.path(raw_dir, "maps", "wb_world_coords.dta")) |>
  rename(id = `_ID`, x = `_X`, y = `_Y`) |>
  group_by(id) |>
  mutate(piece = cumsum(is.na(x))) |>
  ungroup() |>
  filter(!is.na(x), y > -60) |>                        # drop Antarctica
  mutate(polygon = paste(id, piece)) |>
  left_join(ids |> select(id, iso3), by = "id")

#*******************************************************************************
# B. Categories
#*******************************************************************************

bo <- read_dta(file.path(out_data, "bo_registries_2025.dta")) |> zap_labels()
n  <- function(cond) sum(cond, na.rm = TRUE)

lab_hi  <- paste0("High-income countries with a registry (", n(bo$live_bo == 1 & bo$income_2 == "High income"), ")")
lab_dev <- paste0("Developing countries with a registry (",  n(bo$live_bo == 1 & bo$developing == 1), ")")
lab_pub_hi  <- paste0("Public access, high income (", n(bo$public_access == 1 & bo$income_2 == "High income"), ")")
lab_pub_dev <- paste0("Public access, developing (",  n(bo$public_access == 1 & bo$developing == 1), ")")
lab_nopub   <- paste0("Registry without public access (", n(bo$live_bo == 1 & bo$public_access == 0), ")")
lab_none    <- "No live registry"

bo <- bo |>
  mutate(map_income = case_when(live_bo == 1 & income_2 == "High income" ~ lab_hi,
                                live_bo == 1 ~ lab_dev,
                                TRUE ~ lab_none),
         map_access = case_when(public_access == 1 & income_2 == "High income" ~ lab_pub_hi,
                                public_access == 1 ~ lab_pub_dev,
                                live_bo == 1 ~ lab_nopub,
                                TRUE ~ lab_none))

#*******************************************************************************
# C. Maps
#*******************************************************************************

world_map <- function(var, levels, colours, title, file) {
  df <- coords |>
    left_join(bo |> select(iso3, category = all_of(var)), by = "iso3") |>
    mutate(category = factor(coalesce(category, lab_none), levels))
  p <- ggplot(df, aes(x, y, group = polygon, fill = category)) +
    geom_polygon(colour = "white", linewidth = 0.1) +
    scale_fill_manual(values = setNames(colours, levels), name = NULL, drop = FALSE) +
    coord_quickmap(expand = FALSE) +
    labs(title = title,
         caption = "Source: Open Ownership (July 2025); World Bank income groups and Official Boundaries.") +
    theme_void(base_size = 11) +
    theme(plot.title = element_text(face = "bold", size = 13, margin = margin(b = 6)),
          plot.caption = element_text(colour = "grey45", size = 8, hjust = 0),
          plot.title.position = "plot", plot.caption.position = "plot",
          legend.position = "bottom", legend.justification = "left",
          plot.margin = margin(10, 10, 10, 10))
  ggsave(file.path(out_fig, file), p, width = 10, height = 5.6, dpi = 200, bg = "white")
}

world_map("map_income", c(lab_hi, lab_dev, lab_none), c("#257de0", "#f47230", "#e3e6ea"),
          "Countries with a live beneficial ownership registry, by income group",
          "map1_bo_income.png")

world_map("map_access", c(lab_pub_hi, lab_pub_dev, lab_nopub, lab_none),
          c("#257de0", "#f47230", "#a9c8ee", "#e3e6ea"),
          "Live beneficial ownership registries open to the general public",
          "map2_bo_public_access.png")

### End of script ###
