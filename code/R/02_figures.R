################################################################################
# Project : Beneficial ownership registries around the world
# Script  : 02_figures.R
# Purpose : Cumulative number of countries with a live BO registry, 2014-2025,
#           by income group, region, public access and tax haven status
# Input   : output/data/bo_registries_2025.dta
# Outputs : output/figures/fig1-fig4 (.png), output/data/bo_cumulative.csv
################################################################################

suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(haven); library(readr); library(ggplot2)
})

#*******************************************************************************
# A. Cumulative launches by group
#*******************************************************************************

bo <- read_dta(file.path(out_data, "bo_registries_2025.dta")) |> zap_labels()
years <- 2014:2025

# For each group: number of countries whose registry was launched by each year.
# Labels show "countries with a registry / countries in the group", or / denom
# when a fixed denominator is given (e.g. all 72 live registries).
cumulative <- function(df, group_var, grouping, denom = NULL) {
  df |>
    filter(!is.na(.data[[group_var]]), .data[[group_var]] != "") |>
    group_by(group = .data[[group_var]]) |>
    mutate(label = paste0(group, " (", sum(live_bo), " / ",
                          if (is.null(denom)) n() else denom, ")")) |>
    group_by(group, label) |>
    reframe(year = years,
            countries = sapply(years, function(y) sum(year_launched <= y, na.rm = TRUE))) |>
    mutate(grouping = grouping)
}

bo <- bo |>
  mutate(access_group = case_when(live_bo == 1 & public_access == 1 ~ "Public access",
                                  live_bo == 1 ~ "No public access"),
         haven_group  = if_else(tax_haven == 1, "Tax havens", "Other countries"))

series <- bind_rows(
  cumulative(bo, "income_2", "income"),
  cumulative(bo, "region", "region"),
  cumulative(bo |> filter(live_bo == 1), "access_group", "access", denom = sum(bo$live_bo)),
  cumulative(bo |> filter(live_bo == 1, developing == 1, public_access == 1) |>
               mutate(g = "Developing countries with public access"), "g", "access",
             denom = sum(bo$developing)),
  cumulative(bo, "haven_group", "haven")
)

write_csv(series, file.path(out_data, "bo_cumulative.csv"))

#*******************************************************************************
# B. Common style
#*******************************************************************************

pal   <- c("#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac")
ltype <- c("solid", "dashed", "longdash", "dotdash", "dotted")
source_note <- "Source: Open Ownership (July 2025); World Bank; Wier and Zucman (2022). Countries with more than 500,000 inhabitants."

line_chart <- function(df, title, subtitle, file, ymax) {
  g <- levels(df$label)
  p <- ggplot(df, aes(year, countries, colour = label, linetype = label)) +
    geom_line(linewidth = 0.8) +
    geom_point(size = 1.6) +
    scale_colour_manual(values = setNames(pal[seq_along(g)], g), name = NULL) +
    scale_linetype_manual(values = setNames(ltype[seq_along(g)], g), name = NULL) +
    scale_x_continuous(breaks = years) +
    scale_y_continuous(limits = c(0, ymax), expand = expansion(mult = c(0, 0.02))) +
    labs(title = title, subtitle = subtitle, x = NULL, y = "Number of countries",
         caption = source_note) +
    guides(colour = guide_legend(ncol = 2), linetype = guide_legend(ncol = 2)) +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(face = "bold", size = 13),
          plot.subtitle = element_text(colour = "grey35"),
          plot.caption = element_text(colour = "grey45", size = 8, hjust = 0),
          plot.title.position = "plot", plot.caption.position = "plot",
          panel.grid.minor = element_blank(),
          panel.grid.major.x = element_blank(),
          panel.grid.major.y = element_line(colour = "grey90"),
          axis.title.y = element_text(colour = "grey35", size = 9),
          axis.text = element_text(colour = "grey30"),
          legend.position = "top", legend.justification = "left",
          legend.key.width = unit(1.8, "lines"))
  ggsave(file.path(out_fig, file), p, width = 8, height = 5, dpi = 200, bg = "white")
}

order_by <- function(df, levels) df |> mutate(label = factor(label, unique(label[order(match(group, levels))])))

#*******************************************************************************
# C. Figures
#*******************************************************************************

line_chart(series |> filter(grouping == "income") |> order_by(c("High income", "Developing")),
           "Countries with a live beneficial ownership registry, by income group",
           "Cumulative number of countries, by year the registry was launched",
           "fig1_bo_income.png", ymax = 45)

line_chart(series |> filter(grouping == "region") |>
             order_by(c("Europe & North America", "Sub-Saharan Africa", "Latin America & Caribbean",
                        "Asia & Pacific", "Middle East & North Africa")),
           "Countries with a live beneficial ownership registry, by region",
           "Cumulative number of countries, by year the registry was launched",
           "fig2_bo_region.png", ymax = 40)

line_chart(series |> filter(grouping == "access") |>
             order_by(c("Public access", "No public access", "Developing countries with public access")),
           "Who can see the registry? Public access among live registries",
           "Cumulative number of countries; developing countries shown out of all 119 developing countries",
           "fig3_bo_public_access.png", ymax = 40)

line_chart(series |> filter(grouping == "haven") |> order_by(c("Tax havens", "Other countries")),
           "Countries with a live beneficial ownership registry, by tax haven status",
           "Cumulative number of countries, by year the registry was launched",
           "fig4_bo_tax_havens.png", ymax = 70)

### End of script ###
