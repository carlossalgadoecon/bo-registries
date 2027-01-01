################################################################################
# Project : Beneficial ownership registries around the world
# Script  : 01_build_data.R
# Purpose : Build a country-level dataset of live beneficial ownership (BO)
#           registries, with income group, region, OECD membership, tax haven
#           status, public access and the agency in charge
# Inputs  : data/raw/oo_all_country_data_aug_2025.xlsx  (Open Ownership)
#           data/raw/worldbank_income.xlsx, data/raw/worldbank_population.xlsx
#           data/raw/oecd_country_list.xlsx, data/raw/tax_havens_list.xlsx
#           data/raw/iso_codes.csv
# Output  : output/data/bo_registries_2025.(csv|dta), one row per country
################################################################################

suppressPackageStartupMessages({
  library(dplyr); library(readxl); library(readr); library(haven)
})

#*******************************************************************************
# A. Open Ownership: live registries covering the full economy
#*******************************************************************************

# na = "" keeps Namibia's ISO2 code ("NA") from being read as missing
oo <- read_excel(file.path(raw_dir, "oo_all_country_data_aug_2025.xlsx"), na = "")
names(oo) <- c("country_oo", "stage", "register", "link", "scope", "year_launched",
               "bods", "agency", "agency_type", "who_can_access", "iso2", "region_oo")

iso <- read_csv(file.path(raw_dir, "iso_codes.csv"), na = "", show_col_types = FALSE)

# Sample rules
#  1. live registers whose scope is the full economy (sectoral registers and
#     overseas territories are excluded)
#  2. a country listed twice keeps its earliest full-economy register; if two
#     registers were launched the same year, the one with the widest access
n_access <- function(x) lengths(strsplit(x, "|", fixed = TRUE))

registries <- oo |>
  filter(stage == "Live register", scope == "Full-economy", !is.na(year_launched)) |>
  mutate(year_launched = as.integer(year_launched), n_access = n_access(who_can_access)) |>
  arrange(iso2, year_launched, desc(n_access)) |>
  distinct(iso2, .keep_all = TRUE) |>
  left_join(iso, by = "iso2") |>
  transmute(iso3, year_launched, register, agency, agency_type, who_can_access,
            public_access = grepl("General public", who_can_access, fixed = TRUE),
            tax_agency    = agency_type %in% "Tax agency")

stopifnot(!anyNA(registries$iso3), !anyDuplicated(registries$iso3))

#*******************************************************************************
# B. Universe of countries (World Bank)
#*******************************************************************************

income <- read_excel(file.path(raw_dir, "worldbank_income.xlsx"),
                     sheet = "List of economies", na = "") |>
  filter(!is.na(Region)) |>                                # drop regional aggregates
  transmute(country = Economy, iso3 = Code, region_wb = Region, income_group = `Income group`)

population <- read_excel(file.path(raw_dir, "worldbank_population.xlsx"),
                         sheet = "Data", na = c("", "..")) |>
  filter(!is.na(`Country Code`)) |>
  transmute(iso3 = `Country Code`, population_2024 = as.numeric(`2024 [YR2024]`))

# Universe: economies with more than 500,000 inhabitants in 2024, plus smaller
# countries with a live registry (Belize, Brunei, Iceland, Monaco). Greenland and
# the Isle of Man have their own registers but are dependent territories.
territories <- c("GRL", "IMN")

countries <- income |>
  inner_join(population, by = "iso3") |>
  left_join(registries, by = "iso3") |>
  filter(population_2024 > 5e5 | !is.na(year_launched), !iso3 %in% territories)

stopifnot(!anyDuplicated(countries$iso3))

#*******************************************************************************
# C. Groupings
#*******************************************************************************

# OECD members (the input list also includes Brazil, a key partner, not a member)
oecd <- read_excel(file.path(raw_dir, "oecd_country_list.xlsx")) |>
  filter(`ISO 3 Code` != "BRA") |>
  pull(`ISO 3 Code`)
stopifnot(length(oecd) == 38)

# Tax havens: Wier and Zucman (2022), Global Profit Shifting, 1975-2019
havens <- read_excel(file.path(raw_dir, "tax_havens_list.xlsx")) |>
  filter(tax_haven %in% "yes") |>
  pull(`ISO 3`)
stopifnot(length(havens) == 10)

central_asia <- c("KAZ", "KGZ", "TJK", "TKM", "UZB", "RUS")

bo <- countries |>
  mutate(
    live_bo   = !is.na(year_launched),
    developing = income_group %in% c("Low income", "Lower middle income", "Upper middle income"),
    income_2  = case_when(income_group == "High income" ~ "High income",
                          developing ~ "Developing", TRUE ~ NA_character_),
    region    = case_when(
      iso3 %in% central_asia ~ "Asia & Pacific",
      region_wb %in% c("East Asia & Pacific", "South Asia") ~ "Asia & Pacific",
      region_wb %in% c("Europe & Central Asia", "North America") ~ "Europe & North America",
      TRUE ~ region_wb),
    oecd      = iso3 %in% oecd,
    tax_haven = iso3 %in% havens,
    public_access = coalesce(public_access, FALSE),
    tax_agency    = coalesce(tax_agency, FALSE)) |>
  select(country, iso3, region, region_wb, income_group, income_2, developing, oecd,
         tax_haven, population_2024, live_bo, year_launched, public_access, tax_agency,
         agency_type, agency, register, who_can_access) |>
  arrange(country)

stopifnot(nrow(bo) == 174, sum(bo$live_bo) == 72)

write_csv(bo, file.path(out_data, "bo_registries_2025.csv"), na = "")
write_dta(bo |> mutate(across(where(is.logical), as.integer)),
          file.path(out_data, "bo_registries_2025.dta"))

### End of script ###
