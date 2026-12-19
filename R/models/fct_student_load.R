# fct_student_load: equivalent full-time student load (EFTSL).
# Grain: year x institution x citizenship x course level x field x gender x liability status x commencing.
# Source: student load pivot tables, 2021 edition (2016-2021) + 2025 edition (2021-2025).
source("R/utils/utils_pivot_cache.R")
source("R/utils/utils_reference.R") 

# ==== BRONZE: read pivot caches, stack editions ====
bronze <- read_pivot_editions(c(
  "data-raw/source/student/pivot-student-load/2021_Pivot_Table_Student_Load.xlsx",
  "data-raw/source/student/pivot-student-load/Student_Load_Pivot_Table_2025.xlsx"
))

# ==== SILVER: trim text, blank -> NA, add institution code ====
silver <- bronze |>
  dplyr::mutate(dplyr::across(dplyr::where(is.character), \(x) dplyr::na_if(trimws(x), ""))) |>
  add_institution_code(name_col = "institution", state_col = "state") |>
  dplyr::select(-state) |>
  dplyr::mutate(
    discipline = fix_field_of_education(discipline),
    liability_status = dplyr::recode(liability_status, "Overseas fee-paying students" = "Overseas students"),
    liability_status = dplyr::if_else(citizenship == "Overseas", "Overseas students", liability_status, missing = liability_status),
    dplyr::across(c(detailed_course_level, broad_course_level),
                  \(x) dplyr::recode(x, "Non-Award" = "Non-Award/Microcredentials"))
  ) |>
  dplyr::summarise(student_load = sum(student_load), .by = -student_load)

# ==== GOLD ====
fct_student_load <- silver |>
  dplyr::rename(broad_field_of_education = discipline, broad_liability_status = liability_status) |>
  dplyr::relocate(institution_code, .after = year)

grain <- c("institution_code", "year", "citizenship", "commencing", "detailed_course_level",
           "broad_field_of_education", "gender", "broad_liability_status")
fct_student_load <- add_id(fct_student_load, grain)

readr::write_csv(fct_student_load, "data/fct_student_load.csv", na = "")
