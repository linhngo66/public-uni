# dim_special_course: courses of special interest (hard-coded, values as in the pivot facts).
source("R/review/utils_dim.R")

dim_special_course <- tibble::tribble(
  ~special_course,                                                              ~is_special_course,
  "Not a course of special interest",                                           FALSE,
  "Course providing initial teacher training",                                  TRUE,
  "General Nursing Course Required for initial registration",                   TRUE,
  "Course leading to provisional registration as a medical practitioner",       TRUE,
  "A course leading to provisional registration as a dental practitioner",      TRUE,
  "A course leading to provisional registration as a veterinary practitioner",  TRUE,
  "A course of study in clinical psychology",                                   TRUE,
  "A course in aviation",                                                       TRUE
)

stopifnot(!anyDuplicated(dim_special_course$special_course))
check_dim_coverage(dim_special_course$special_course, list(
  "fct_student_enrolment.csv"       = "special_course",
  "fct_award_course_completion.csv" = "special_course"
))

readr::write_csv(dim_special_course, "data/dim_special_course.csv")
