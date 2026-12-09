# dim_mode_of_attendance: how students study (hard-coded, values as in the pivot facts).
# The last three values only appear in award course completions.
source("R/review/utils_dim.R")

dim_mode_of_attendance <- tibble::tribble(
  ~mode_of_attendance,         ~completions_only,
  "Internal",                  FALSE,
  "External",                  FALSE,
  "Multi-modal",               FALSE,
  "Not provided",              FALSE,
  "Completed through OUA",     TRUE,
  "Completed other than OUA",  TRUE,
  "Submitted original work",   TRUE
)

stopifnot(!anyDuplicated(dim_mode_of_attendance$mode_of_attendance))
check_dim_coverage(dim_mode_of_attendance$mode_of_attendance, list(
  "fct_student_enrolment.csv"       = "mode_of_attendance",
  "fct_award_course_completion.csv" = "mode_of_attendance"
))

readr::write_csv(dim_mode_of_attendance, "data/dim_mode_of_attendance.csv")
