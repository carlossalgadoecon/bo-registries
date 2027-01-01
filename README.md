# Beneficial Ownership Registries Around the World

**Which countries have launched beneficial ownership registries, who can access them, and how far behind are developing countries?**

A beneficial ownership (BO) registry records the people who ultimately own or control a company, as opposed to its legal owners. Registries are a key tool against tax evasion, money laundering and the use of shell companies. This repository builds a country-level dataset from the Open Ownership map (July 2025), combines it with World Bank income groups and population, OECD membership and the list of tax havens of Wier and Zucman (2022), and produces four figures and two maps.

*Prepared as background research at the International Tax Observatory.*

The full pipeline is available in **R** and in **Stata**.

## Key findings (July 2025)

- **72 of 174 countries (41%) have a live registry covering the whole economy.** The first was launched by Ukraine in 2015, and almost half (34) were launched between 2018 and 2020, after the EU's Fourth Anti-Money Laundering Directive required member states to set one up.
- **Developing countries lag behind.** 40 of 54 high-income countries have a registry, against 32 of 119 developing countries. By region, coverage ranges from 80% in Europe and North America to 24% in Sub-Saharan Africa.
- **Only half of the registries are open to the public.** 36 of the 72 registries can be consulted by the general public. Among developing countries, only 16 have a public registry, or 13% of all developing countries.
- **Tax havens have registries, but none is public.** Six of the eight tax havens in the sample (Belgium, Ireland, Luxembourg, Malta, the Netherlands and Singapore) have a live registry, and none of them gives access to the general public.
- **Tax authorities rarely run the registry.** The tax agency manages the registry in six countries: Hungary and Iceland, where it is public, and Argentina, Brazil, Colombia and Türkiye, where it is not.

## Figures

| | |
|---|---|
| ![By income group](output/figures/fig1_bo_income.png) | ![By region](output/figures/fig2_bo_region.png) |
| ![Public access](output/figures/fig3_bo_public_access.png) | ![Tax havens](output/figures/fig4_bo_tax_havens.png) |

![Map by income group](output/figures/map1_bo_income.png)
![Map of public access](output/figures/map2_bo_public_access.png)

## Data

| File | Content | Source |
|---|---|---|
| `oo_all_country_data_aug_2025.xlsx` | Countries with live BO registers: launch year, scope, agency in charge, who can access | [Open Ownership map](https://www.openownership.org/en/map/), downloaded 30 July 2025 |
| `worldbank_income.xlsx` | Income groups and regions, fiscal year 2025 | [World Bank country classifications](https://blogs.worldbank.org/en/opendata/world-bank-country-classifications-by-income-level-for-2024-2025) |
| `worldbank_population.xlsx` | Total population, 2024 | [World Bank Population estimates](https://databank.worldbank.org/source/population-estimates-and-projections) |
| `oecd_country_list.xlsx` | OECD member countries | OECD |
| `tax_havens_list.xlsx` | The ten main tax havens | [Wier and Zucman (2022), *Global Profit Shifting, 1975–2019*](https://www.nber.org/papers/w30673) |
| `iso_codes.csv` | ISO 3166-1 country codes (to match Open Ownership to the World Bank) | ISO 3166-1, via the `pycountry` library |
| `maps/` | Country boundaries, converted to Stata format with `shp2dta` | [World Bank Official Boundaries](https://datacatalog.worldbank.org/search/dataset/0038272/World-Bank-Official-Boundaries) |

## Method

**Registries.** The sample keeps live registers whose scope is the full economy, so sectoral registers (extractives, procurement, land) and the registers of overseas territories are excluded. When a country appears twice, it keeps its earliest full-economy register, and if both were launched in the same year, the one with the widest access. A registry has public access when "General public" is among the users who can consult it.

**Countries.** The universe has 174 countries: the World Bank economies with more than 500,000 inhabitants in 2024, plus four smaller countries that have a live registry (Belize, Brunei, Iceland and Monaco). Greenland and the Isle of Man have their own registers but are dependent territories, so they are excluded. *Developing* countries are the low, lower-middle and upper-middle income groups (119 countries); Venezuela has no income classification in 2025.

**Regions.** World Bank regions, with two changes: East Asia and Pacific and South Asia form *Asia & Pacific*, together with six Central Asian countries (Kazakhstan, Kyrgyz Republic, Russia, Tajikistan, Turkmenistan and Uzbekistan), and the rest of Europe and Central Asia is merged with North America.

**Tax havens.** Eight of the ten tax havens of Wier and Zucman (2022) are in the universe; Bermuda and Puerto Rico are outside it.

**OECD.** 31 of the 38 OECD members have a live registry.

## Repository structure

```
bo-registries/
├── code/
│   ├── R/
│   │   ├── 00_master.R        runs the full pipeline
│   │   ├── 01_build_data.R    country-level dataset
│   │   ├── 02_figures.R       cumulative launches by group
│   │   └── 03_maps.R          world maps
│   └── stata/
│       ├── 00_master.do
│       ├── 01_build_data.do
│       ├── 02_figures.do
│       └── 03_maps.do
├── data/raw/                  inputs (and maps/)
└── output/
    ├── data/                  bo_registries_2025 (.csv, .dta), bo_cumulative.csv
    └── figures/               .png figures and maps
```

## How to reproduce

**R** (packages: `dplyr`, `tidyr`, `readxl`, `readr`, `haven`, `ggplot2`, `scales`)

```r
# from the project folder
source("code/R/00_master.R")
```

**Stata** (version 15 or later; the master file installs `spmap` if needed)

```stata
cd "path/to/bo-registries"
do "code/stata/00_master.do"
```

The figures in this repository were produced with the R code, and the results were checked against the original Stata analysis (same 174 countries, same 72 registries and the same launch years). All counts in the legends are computed from the data, so the figures update with a new Open Ownership download.

## Output dataset

`bo_registries_2025` has one row per country (174) with: region, income group, OECD membership, tax haven status, population, whether it has a live registry, the launch year, public access, whether the tax agency runs it, and the name of the registry and agency in charge.

## Author

**Carlos Salgado García**, pre-doctoral researcher at the International Tax Observatory, Paris School of Economics (2024–2026).
[Website](https://carlossalgadoecon.github.io) · [Other project: Effective Tax Rates in Africa](https://github.com/carlossalgadoecon/atlas-etr-africa) · carlosesalgadogarcia@gmail.com

## License

Code: MIT License. Figures and derived data: CC BY 4.0. The input data remain subject to the terms of their original sources.
