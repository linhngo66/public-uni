# dim_special_course: courses of special interest.
# Grain: special_course.
# Source: hard-coded, values as in the pivot facts.

# ==== GOLD ====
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

readr::write_csv(dim_special_course, "data/dim_special_course.csv")
