# fct_award_course_completion: award course completions.
# Grain: year x institution x citizenship x course level x gender x attendance x special course x field.
# Source: completions pivot tables, 2021 edition (2016-2021) + 2025 edition (2021-2025).
source("R/utils/utils_pivot_cache.R")

# ==== BRONZE: read pivot caches, stack editions ====
# Per-field count columns after completions are dropped.
bronze <- read_pivot_editions(c(
  "data-raw/source/student/pivot-award-course-completion/2021_Pivot_Table_Award_Course_Completions-ACC.xlsx",
  "data-raw/source/student/pivot-award-course-completion/Award_Course_Completions_Pivot_Table_2025.xlsx"
), cols = year:completions)

# ==== SILVER: trim text, blank -> NA ====
silver <- bronze |>
  dplyr::mutate(dplyr::across(dplyr::where(is.character), \(x) dplyr::na_if(trimws(x), "")))

# ==== GOLD ====
fct_award_course_completion <- silver |>
  dplyr::select(-state)

readr::write_csv(fct_award_course_completion, "data/fct_award_course_completion.csv", na = "")
