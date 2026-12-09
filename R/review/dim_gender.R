# dim_gender: gender categories used in student and staff tables (hard-coded).
# Year ranges are as found in the pivot-based facts (student 2016-2025, staff 2017-2025).
source("R/review/utils_dim.R")

dim_gender <- tibble::tribble(
  ~gender,                              ~label_history,
  "Male",                               "Published as \"Males\" in the older summary tables.",
  "Female",                             "Published as \"Females\" in the older summary tables.",
  "Indeterminate/Intersex/Unspecified", "Student data to 2020 (replaced by Other Genders and Not provided from 2021); staff data to 2024.",
  "Other Genders",                      "Student data from 2021.",
  "Not provided",                       "Student data from 2020; staff data from 2024."
)

stopifnot(!anyDuplicated(dim_gender$gender))
check_dim_coverage(dim_gender$gender, list(
  "fct_student_enrolment.csv"       = "gender",
  "fct_student_load.csv"            = "gender",
  "fct_award_course_completion.csv" = "gender",
  "fct_staff_fte.csv"               = "gender"
))

readr::write_csv(dim_gender, "data/dim_gender.csv")
