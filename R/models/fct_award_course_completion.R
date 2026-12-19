# fct_award_course_completion: award course completions.
# Grain: year x institution x citizenship x course level x gender x attendance x special course x field.
# Source: completions pivot tables, 2021 edition (2016-2021) + 2025 edition (2021-2025).
source("R/utils/utils_pivot_cache.R")
source("R/utils/utils_reference.R")   # add_institution_code()

# ==== BRONZE: read pivot caches, stack editions ====
# Per-field count columns after completions are dropped.
bronze <- read_pivot_editions(c(
  "data-raw/source/student/pivot-award-course-completion/2021_Pivot_Table_Award_Course_Completions-ACC.xlsx",
  "data-raw/source/student/pivot-award-course-completion/Award_Course_Completions_Pivot_Table_2025.xlsx"
), cols = year:completions)

# ==== SILVER: trim text, blank -> NA, add institution code ====
# state only picks the NUHEP_<state> code; dropped in gold.
silver <- bronze |>
  dplyr::mutate(dplyr::across(dplyr::where(is.character), \(x) dplyr::na_if(trimws(x), ""))) |>
  add_institution_code(name_col = "institution", state_col = "state") |>
  dplyr::mutate(dplyr::across(dplyr::starts_with("broad_field_of_education"), fix_field_of_education))

# ==== GOLD ====
fct_award_course_completion <- silver |>
  dplyr::relocate(institution_code, .after = year) |>
  dplyr::select(-state) |>
  tidyr::replace_na(list(broad_field_of_education_secondary = "Not a Combined Course")) |> 
  dplyr::mutate(type_of_attendance = dplyr::recode(type_of_attendance, "Not Provided" = "Not provided"))

grain <- c("institution_code", "year", "citizenship", "detailed_course_level",
           "broad_field_of_education_primary", "broad_field_of_education_secondary", "gender",
           "mode_of_attendance", "type_of_attendance", "special_course")
fct_award_course_completion <- add_id(fct_award_course_completion, grain)

readr::write_csv(fct_award_course_completion, "data/fct_award_course_completion.csv", na = "")
