/******************************************************************************
 Project : Beneficial ownership registries around the world
 Do-file : 03_maps.do
 Purpose : World maps of live BO registries (by income group, by public access)
 Inputs  : ${out}/bo_registries_2025.dta
           ${raw}/maps/wb_world_coords.dta, ${raw}/maps/world_map_ids.csv
           (World Bank Official Boundaries, converted with shp2dta)
 Outputs : ${fig}/map1_bo_income.png, ${fig}/map2_bo_public_access.png
 Package : spmap (ssc install spmap)
******************************************************************************/

/****** A. Map identifiers, with ISO3 codes ******/

import delimited "${raw}/maps/world_map_ids.csv", varnames(1) stringcols(2 3) clear

* The World Bank boundaries use a few older codes; translate them to ISO3
gen iso3 = wb_code
replace iso3 = "ROU" if wb_code == "ROM"
replace iso3 = "COD" if wb_code == "ZAR"
replace iso3 = "TLS" if wb_code == "TMP"
replace iso3 = "XKX" if wb_code == "KSV"
replace iso3 = "AND" if wb_code == "ADO"
replace iso3 = "IMN" if wb_code == "IMY"

merge m:1 iso3 using "${out}/bo_registries_2025.dta", ///
    keepusing(live_bo income_2 developing public_access) keep(master match)
assert _merge == 3 | missing(live_bo)
drop _merge
replace live_bo = 0       if missing(live_bo)
replace public_access = 0 if missing(public_access)

/****** B. Categories (counts computed for the legends) ******/

count if live_bo == 1 & income_2 == "High income"
local n_hi = r(N)
count if live_bo == 1 & developing == 1
local n_dev = r(N)
count if public_access == 1 & income_2 == "High income"
local n_pub_hi = r(N)
count if public_access == 1 & developing == 1
local n_pub_dev = r(N)
count if live_bo == 1 & public_access == 0
local n_nopub = r(N)

gen map_income = 3
replace map_income = 1 if live_bo == 1 & income_2 == "High income"
replace map_income = 2 if live_bo == 1 & income_2 != "High income"

gen map_access = 4
replace map_access = 3 if live_bo == 1 & public_access == 0
replace map_access = 2 if public_access == 1 & income_2 != "High income"
replace map_access = 1 if public_access == 1 & income_2 == "High income"

/****** C. Maps ******/

spmap map_income using "${raw}/maps/wb_world_coords.dta", id(id) ///
    clmethod(unique) fcolor("37 125 224" "244 114 48" "227 230 234") ///
    ocolor(white ..) osize(vthin ..) ///
    legend(order(2 "High-income countries with a registry (`n_hi')" ///
                 3 "Developing countries with a registry (`n_dev')" ///
                 4 "No live registry") position(6) rows(1) size(small)) ///
    title("Countries with a live beneficial ownership registry, by income group", size(medium)) ///
    note("Source: Open Ownership (July 2025); World Bank income groups and Official Boundaries.", size(vsmall))
graph export "${fig}/map1_bo_income.png", as(png) width(2000) replace

spmap map_access using "${raw}/maps/wb_world_coords.dta", id(id) ///
    clmethod(unique) fcolor("37 125 224" "244 114 48" "169 200 238" "227 230 234") ///
    ocolor(white ..) osize(vthin ..) ///
    legend(order(2 "Public access, high income (`n_pub_hi')" ///
                 3 "Public access, developing (`n_pub_dev')" ///
                 4 "Registry without public access (`n_nopub')" ///
                 5 "No live registry") position(6) rows(2) size(small)) ///
    title("Live beneficial ownership registries open to the general public", size(medium)) ///
    note("Source: Open Ownership (July 2025); World Bank income groups and Official Boundaries.", size(vsmall))
graph export "${fig}/map2_bo_public_access.png", as(png) width(2000) replace

/* End of dofile */
