# fct_staff_fte_ou: staff FTE (all and casual) by organisational unit.
# Grain: institution x year x detailed_org_unit.
# Source: Staff Appendix 1 (actual staff FTE), one workbook per year (2014-2024). 4 sheets each:
#   all / casual staff  x  by type of OU / by function in an academic OU.
source("R/utils/utils_staff_tables.R")
source("R/utils/utils_reference.R")

# ==== BRONZE: read 4 sheets per workbook, all years ====
bronze <- read_ou_workbooks("data-raw/source/staff/actual-staff")

# ==== SILVER: parse, map org units, add codes ====
# Codes printed from 2023; earlier years matched by name.
silver <- bronze |>
  dplyr::mutate(dplyr::across(c(staff_fte, staff_fte_casual), parse_value)) |>
  dplyr::left_join(org_unit_labels, by = "label", relationship = "many-to-one") |>
  add_institution_code(name_col = "institution", code_col = "institution_code")

# ==== GOLD ====
fct_staff_fte_ou <- silver |>
  dplyr::filter(!is.na(detailed_org_unit)) |>
  dplyr::select(institution_code, institution, year, broad_org_unit, detailed_org_unit,
                staff_fte, staff_fte_casual) |>
  dplyr::arrange(year, institution_code, broad_org_unit, detailed_org_unit)

grain <- c("institution_code", "year", "detailed_org_unit")
fct_staff_fte_ou <- add_id(fct_staff_fte_ou, grain)

readr::write_csv(fct_staff_fte_ou, "data/fct_staff_fte_ou.csv", na = "")
