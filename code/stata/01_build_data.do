/******************************************************************************
 Project : Beneficial ownership registries around the world
 Do-file : 01_build_data.do
 Purpose : Build a country-level dataset of live beneficial ownership (BO)
           registries, with income group, region, OECD membership, tax haven
           status, public access and the agency in charge
 Inputs  : ${raw}/oo_all_country_data_aug_2025.xlsx  (Open Ownership)
           ${raw}/worldbank_income.xlsx, ${raw}/worldbank_population.xlsx
           ${raw}/oecd_country_list.xlsx, ${raw}/tax_havens_list.xlsx
           ${raw}/iso_codes.csv
 Output  : ${out}/bo_registries_2025.dta (and .csv), one row per country
******************************************************************************/

/****** A. ISO codes ******/

import delimited "${raw}/iso_codes.csv", varnames(1) stringcols(_all) clear
isid iso2
tempfile iso
save `iso'

/****** B. Open Ownership: live registries covering the full economy ******/

import excel "${raw}/oo_all_country_data_aug_2025.xlsx", firstrow clear
rename (*) (country_oo stage register link scope year_launched bods agency ///
            agency_type who_can_access iso2 region_oo)

* Sample rules
*  1. live registers whose scope is the full economy (sectoral registers and
*     overseas territories are excluded)
*  2. a country listed twice keeps its earliest full-economy register; if two
*     registers were launched the same year, the one with the widest access
keep if stage == "Live register" & scope == "Full-economy" & !missing(year_launched)

gen n_access = length(who_can_access) - length(subinstr(who_can_access, "|", "", .)) + 1
gsort iso2 year_launched -n_access
by iso2: keep if _n == 1

merge 1:1 iso2 using `iso', keep(master match)
assert _merge == 3
drop _merge

gen byte public_access = strpos(who_can_access, "General public") > 0
gen byte tax_agency    = agency_type == "Tax agency"

keep iso3 year_launched register agency agency_type who_can_access public_access tax_agency
isid iso3

tempfile registries
save `registries'

/****** C. Universe of countries (World Bank) ******/

import excel "${raw}/worldbank_population.xlsx", sheet("Data") firstrow clear
rename (*) (country_pop iso3 series series_code population_2024)
drop if iso3 == ""
destring population_2024, replace force
keep iso3 population_2024
isid iso3
tempfile population
save `population'

import excel "${raw}/worldbank_income.xlsx", sheet("List of economies") firstrow clear
rename (*) (country iso3 region_wb income_group lending)
drop if region_wb == ""                        // regional aggregates
drop lending
isid iso3

merge 1:1 iso3 using `population', keep(match) nogen
merge 1:1 iso3 using `registries', keep(master match)
gen byte live_bo = _merge == 3
drop _merge

* Universe: economies with more than 500,000 inhabitants in 2024, plus smaller
* countries with a live registry (Belize, Brunei, Iceland, Monaco). Greenland and
* the Isle of Man have their own registers but are dependent territories.
keep if population_2024 > 500000 | live_bo == 1
drop if inlist(iso3, "GRL", "IMN")

count
assert r(N) == 174
count if live_bo == 1
assert r(N) == 72

/****** D. Groupings ******/

* OECD members (the input list also includes Brazil, a key partner, not a member)
preserve
    import excel "${raw}/oecd_country_list.xlsx", firstrow clear
    rename (*) (country_oecd iso3 oecd_flag)
    drop if iso3 == "BRA"
    assert _N == 38
    keep iso3
    gen byte oecd = 1
    tempfile oecd
    save `oecd'
restore
merge 1:1 iso3 using `oecd', keep(master match) nogen
replace oecd = 0 if missing(oecd)

* Tax havens: Wier and Zucman (2022), Global Profit Shifting, 1975-2019
preserve
    import excel "${raw}/tax_havens_list.xlsx", firstrow clear
    rename (*) (country_haven iso3 haven_flag)
    keep if haven_flag == "yes"
    assert _N == 10
    keep iso3
    gen byte tax_haven = 1
    tempfile havens
    save `havens'
restore
merge 1:1 iso3 using `havens', keep(master match) nogen
replace tax_haven = 0 if missing(tax_haven)

gen byte developing = inlist(income_group, "Low income", "Lower middle income", "Upper middle income")
gen income_2 = ""
replace income_2 = "High income" if income_group == "High income"
replace income_2 = "Developing"  if developing == 1

gen region = region_wb
replace region = "Asia & Pacific"         if inlist(region_wb, "East Asia & Pacific", "South Asia")
replace region = "Asia & Pacific"         if inlist(iso3, "KAZ", "KGZ", "TJK", "TKM", "UZB", "RUS")
replace region = "Europe & North America" if inlist(region_wb, "Europe & Central Asia", "North America") ///
                                             & region != "Asia & Pacific"

replace public_access = 0 if missing(public_access)
replace tax_agency    = 0 if missing(tax_agency)

order country iso3 region region_wb income_group income_2 developing oecd tax_haven ///
      population_2024 live_bo year_launched public_access tax_agency agency_type ///
      agency register who_can_access
sort country

save "${out}/bo_registries_2025.dta", replace
export delimited using "${out}/bo_registries_2025.csv", replace

/* End of dofile */
