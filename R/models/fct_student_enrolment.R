# fct_student_enrolment: student enrolment count.
# Grain: year x institution x citizenship x commencing x course level x gender x attendance x special course x field.
# Source: enrolment pivot tables, 2021 edition (2017-2021) + 2025 edition (2021-2025).
source("R/utils/utils_pivot_cache.R")
source("R/utils/utils_reference.R")   # add_institution_code()

# ==== BRONZE: read pivot caches, stack editions ====
bronze <- read_pivot_editions(c(
  "data-raw/source/student/pivot-student-enrollment/2021_Pivot_Table_Student_Enrolment.xlsx",
  "data-raw/source/student/pivot-student-enrollment/Student_Enrolment_Pivot_Table_2025.xlsx"
), cols = year:enrolment_count)

# ==== SILVER: trim text, blank -> NA, add institution code ====
silver <- bronze |>
  dplyr::mutate(dplyr::across(dplyr::where(is.character), \(x) dplyr::na_if(trimws(x), ""))) |>
  add_institution_code(name_col = "institution", state_col = "state") |>
  dplyr::select(-state) |>
  dplyr::mutate(
    dplyr::across(dplyr::starts_with("broad_field_of_education"), fix_field_of_education),
    dplyr::across(c(detailed_course_level, broad_course_level),
                  \(x) dplyr::recode(x, "Non-Award" = "Non-Award/Microcredentials"))
  ) |>
  dplyr::summarise(enrolment_count = sum(enrolment_count), .by = -enrolment_count)

# ==== GOLD ====
fct_student_enrolment <- silver |>
  dplyr::rename(student_enrolment = enrolment_count) |>
  dplyr::relocate(institution_code, .after = year) |>
  tidyr::replace_na(list(broad_field_of_education_secondary = "Not a Combined Course"))

grain <- c("institution_code", "year", "citizenship", "commencing", "detailed_course_level",
           "broad_field_of_education_primary", "broad_field_of_education_secondary", "gender",
           "mode_of_attendance", "type_of_attendance", "special_course")
fct_student_enrolment <- add_id(fct_student_enrolment, grain)

readr::write_csv(fct_student_enrolment, "data/fct_student_enrolment.csv", na = "")
