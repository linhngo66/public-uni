# dim_type_of_attendance: full-time or part-time (hard-coded).
source("R/review/utils_dim.R")

dim_type_of_attendance <- tibble::tibble(type_of_attendance = c("Full-time", "Part-time", "Not provided"))

check_dim_coverage(dim_type_of_attendance$type_of_attendance, list(
  "fct_student_enrolment.csv"       = "type_of_attendance",
  "fct_award_course_completion.csv" = "type_of_attendance"
))

readr::write_csv(dim_type_of_attendance, "data/dim_type_of_attendance.csv")
