# fct_staff_fte: staff count and FTE.
# Grain: year x institution x gender x duties x staff_function x org unit x work contract.
# Source: staff pivot tables, 2021 edition (2017-2021) + 2025 edition (2021-2025).
source("R/utils/utils_pivot_cache.R")
source("R/utils/utils_reference.R")   # add_institution_code()

# ==== BRONZE: read pivot caches, stack editions ====
bronze <- read_pivot_editions(c(
  "data-raw/source/staff/pivot-staff/2021_Staff_Pivot_table.xlsx",
  "data-raw/source/staff/pivot-staff/2025_Staff_Pivot_table.xlsx"
))

# ==== SILVER: trim text, blank -> NA, add institution code ====
silver <- bronze |>
  dplyr::mutate(dplyr::across(dplyr::where(is.character), \(x) dplyr::na_if(trimws(x), ""))) |>
  add_institution_code(name_col = "institution", state_col = "state") |>
  dplyr::select(-state) |>
  dplyr::summarise(dplyr::across(c(staff_count, fte_staff_count), sum), .by = -c(staff_count, fte_staff_count))

# ==== GOLD ====
fct_staff_fte <- silver |>
  dplyr::rename(staff_fte = fte_staff_count, broad_org_unit = organisational_unit, staff_function = `function`) |>
  dplyr::relocate(institution_code, .after = year) |>
  dplyr::mutate(
    is_professional_staff = current_duties_classification %in% c("Professional", "Non-academic classification level group"),
    is_academic_staff = staff_function %in% c("Teaching only function", "Teaching and research function") &
      broad_org_unit == "Academic Organisational Units"
  )

grain <- c("institution_code", "year", "current_duties_classification", "staff_function", "gender",
           "broad_org_unit", "work_contract")
fct_staff_fte <- add_id(fct_staff_fte, grain)

readr::write_csv(fct_staff_fte, "data/fct_staff_fte.csv", na = "")
