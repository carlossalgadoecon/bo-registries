/******************************************************************************
 Project : Beneficial ownership registries around the world
 Do-file : 00_master.do
 Purpose : Run the full pipeline
 Usage   : Set the project folder below (the folder that contains code/,
           data/ and output/), then run this do-file
******************************************************************************/

clear all
set more off
version 15

/****** Project folder ******/

* by default, the folder from which Stata is run; replace with your own path
global root "`c(pwd)'"

global raw "${root}/data/raw"
global out "${root}/output/data"
global fig "${root}/output/figures"

cap mkdir "${root}/output"
cap mkdir "${out}"
cap mkdir "${fig}"

/****** Packages ******/

capture which spmap
if _rc ssc install spmap

/****** Pipeline ******/

do "${root}/code/stata/01_build_data.do"   // country-level dataset
do "${root}/code/stata/02_figures.do"      // cumulative launches by group
do "${root}/code/stata/03_maps.do"         // world maps

/* End of dofile */
