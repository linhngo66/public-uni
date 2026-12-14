# fct_student_enrolment: student enrolment count.
# Grain: year x institution x citizenship x commencing x course level x gender x attendance x special course x field.
# Source: enrolment pivot tables, 2021 edition (2017-2021) + 2025 edition (2021-2025).
source("R/utils/utils_pivot_cache.R")

# ==== BRONZE: read pivot caches, stack editions ====
# Per-field count columns after enrolment_count are dropped.
bronze <- read_pivot_editions(c(
  "data-raw/source/student/pivot-student-enrollment/2021_Pivot_Table_Student_Enrolment.xlsx",
  "data-raw/source/student/pivot-student-enrollment/Student_Enrolment_Pivot_Table_2025.xlsx"
), cols = year:enrolment_count)

# ==== SILVER: trim text, blank -> NA ====
silver <- bronze |>
  dplyr::mutate(dplyr::across(dplyr::where(is.character), \(x) dplyr::na_if(trimws(x), "")))

# ==== GOLD ====
fct_student_enrolment <- silver |>
  dplyr::rename(student_enrolment = enrolment_count) |>
  dplyr::select(-state)

readr::write_csv(fct_student_enrolment, "data/fct_student_enrolment.csv", na = "")
