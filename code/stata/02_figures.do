/******************************************************************************
 Project : Beneficial ownership registries around the world
 Do-file : 02_figures.do
 Purpose : Cumulative number of countries with a live BO registry, 2014-2025,
           by income group, region, public access and tax haven status
 Input   : ${out}/bo_registries_2025.dta
 Outputs : ${fig}/fig1-fig4 (.png), ${out}/bo_cumulative.csv
******************************************************************************/

/****** Cumulative launches for one grouping, appended to bo_cumulative.dta ******/

* Labels show "countries with a registry / countries in the group", or / denom
* when a fixed denominator is given (e.g. all 72 live registries)
capture program drop cumulative
program define cumulative
    syntax varname(string), grouping(string) [denom(integer 0)]
    preserve
        keep if `varlist' != ""
        gen group = `varlist'
        bysort group: gen n_group = _N
        bysort group: egen n_bo = total(live_bo)
        if `denom' > 0 replace n_group = `denom'
        expand 12
        bysort iso3 group: gen year = 2013 + _n
        gen byte launched = live_bo == 1 & year_launched <= year
        collapse (sum) countries = launched (first) n_group n_bo, by(group year)
        gen label = group + " (" + string(n_bo) + " / " + string(n_group) + ")"
        gen grouping = "`grouping'"
        capture append using "${out}/bo_cumulative.dta"
        save "${out}/bo_cumulative.dta", replace
    restore
end

/****** One line chart: groups in the order given, fixed colours ******/

capture program drop bo_lines
program define bo_lines
    syntax, groups(string asis) title(string) subtitle(string) file(string) ymax(integer)

    local colors `" "37 125 224" "244 114 48" "0 184 148" "242 166 0" "238 127 172" "'
    local patterns solid dash longdash dash_dot shortdash

    local plots ""
    local order ""
    local i = 0
    foreach g of local groups {
        local ++i
        local c : word `i' of `colors'
        local p : word `i' of `patterns'
        levelsof label if group == "`g'", local(lab) clean
        local plots `"`plots' (connected countries year if group == "`g'", lcolor("`c'") mcolor("`c'") lpattern(`p') lwidth(medthick) msymbol(circle) msize(small))"'
        local order `"`order' `i' "`lab'""'
    }

    twoway `plots', ///
        title("`title'", size(medium) position(11) justification(left)) ///
        subtitle("`subtitle'", size(small) position(11) justification(left)) ///
        ytitle("Number of countries") xtitle("") ///
        xlabel(2014(1)2025, labsize(small)) ///
        ylabel(0(10)`ymax', angle(0) labsize(small) glcolor(gs14)) ///
        legend(order(`order') position(12) cols(2) size(small) region(lcolor(white))) ///
        note("Source: Open Ownership (July 2025); World Bank; Wier and Zucman (2022). Countries with more than 500,000 inhabitants.", size(vsmall)) ///
        graphregion(color(white)) plotregion(color(white))

    graph export "${fig}/`file'", as(png) width(1600) replace
end

/****** A. Cumulative series ******/

use "${out}/bo_registries_2025.dta", clear
capture erase "${out}/bo_cumulative.dta"

count if live_bo == 1
local n_live = r(N)
count if developing == 1
local n_dev = r(N)

gen access_group = ""
replace access_group = "Public access"    if live_bo == 1 & public_access == 1
replace access_group = "No public access" if live_bo == 1 & public_access == 0
gen dev_public = "Developing countries with public access" if live_bo == 1 & developing == 1 & public_access == 1
gen haven_group = cond(tax_haven == 1, "Tax havens", "Other countries")

cumulative income_2,     grouping("income")
cumulative region,       grouping("region")
cumulative access_group, grouping("access") denom(`n_live')
cumulative dev_public,   grouping("access") denom(`n_dev')
cumulative haven_group,  grouping("haven")

use "${out}/bo_cumulative.dta", clear
sort grouping group year
export delimited using "${out}/bo_cumulative.csv", replace

/****** B. Figures ******/

preserve
    keep if grouping == "income"
    bo_lines, groups("High income" "Developing") ymax(40) file("fig1_bo_income.png") ///
        title("Countries with a live beneficial ownership registry, by income group") ///
        subtitle("Cumulative number of countries, by year the registry was launched")
restore

preserve
    keep if grouping == "region"
    bo_lines, groups("Europe & North America" "Sub-Saharan Africa" "Latin America & Caribbean" ///
                     "Asia & Pacific" "Middle East & North Africa") ymax(40) file("fig2_bo_region.png") ///
        title("Countries with a live beneficial ownership registry, by region") ///
        subtitle("Cumulative number of countries, by year the registry was launched")
restore

preserve
    keep if grouping == "access"
    bo_lines, groups("Public access" "No public access" "Developing countries with public access") ///
        ymax(40) file("fig3_bo_public_access.png") ///
        title("Who can see the registry? Public access among live registries") ///
        subtitle("Cumulative number of countries; developing countries shown out of all 119 developing countries")
restore

preserve
    keep if grouping == "haven"
    bo_lines, groups("Tax havens" "Other countries") ymax(70) file("fig4_bo_tax_havens.png") ///
        title("Countries with a live beneficial ownership registry, by tax haven status") ///
        subtitle("Cumulative number of countries, by year the registry was launched")
restore

erase "${out}/bo_cumulative.dta"

/* End of dofile */
