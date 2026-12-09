# dim_field_of_education: ASCED broad fields of education (hard-coded, 2021+ spelling).
source("R/review/utils_dim.R")

dim_field_of_education <- tibble::tribble(
  ~field_of_education,                              ~asced_code,
  "Natural and Physical Sciences",                  "01",
  "Information Technology",                         "02",
  "Engineering and Related Technologies",           "03",
  "Architecture and Building",                      "04",
  "Agriculture, Environmental and Related Studies", "05",
  "Health",                                         "06",
  "Education",                                      "07",
  "Management and Commerce",                        "08",
  "Society and Culture",                            "09",
  "Creative Arts",                                  "10",
  "Food, Hospitality and Personal Services",        "11",
  "Mixed Field Programmes",                         "12",
  "Non-award course",                               NA,
  "Not provided",                                   NA
)

stopifnot(!anyDuplicated(dim_field_of_education$field_of_education))
check_dim_coverage(dim_field_of_education$field_of_education, list(
  "fct_student_enrolment.csv"       = c("field_of_education_primary", "field_of_education_secondary",
                                        "broad_field_of_education_primary", "broad_field_of_education_secondary"),
  "fct_student_load.csv"            = "field_of_education",
  "fct_award_course_completion.csv" = c("field_of_education_primary", "field_of_education_secondary",
                                        "broad_field_of_education_primary", "broad_field_of_education_secondary")
))

readr::write_csv(dim_field_of_education, "data/dim_field_of_education.csv", na = "")
