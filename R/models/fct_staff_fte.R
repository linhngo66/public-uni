# fct_staff_fte: staff count and FTE.
# Grain: year x institution x gender x duties x function x org unit x work contract.
# Source: staff pivot tables, 2021 edition (2017-2021) + 2025 edition (2021-2025).
source("R/utils/utils_pivot_cache.R")

# ==== BRONZE: read pivot caches, stack editions ====
bronze <- read_pivot_editions(c(
  "data-raw/source/staff/pivot-staff/2021_Staff_Pivot_table.xlsx",
  "data-raw/source/staff/pivot-staff/2025_Staff_Pivot_table.xlsx"
))

# ==== SILVER: trim text, blank -> NA ====
silver <- bronze |>
  dplyr::mutate(dplyr::across(dplyr::where(is.character), \(x) dplyr::na_if(trimws(x), "")))

# ==== GOLD ====
fct_staff_fte <- silver |>
  dplyr::rename(staff_fte = fte_staff_count, broad_org_unit = organisational_unit) |>
  dplyr::select(-state)

readr::write_csv(fct_staff_fte, "data/fct_staff_fte.csv", na = "")
