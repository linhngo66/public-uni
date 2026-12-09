# dim_course_level: detailed course level and its broad level (hard-coded, values as in the pivot facts).
source("R/review/utils_dim.R")

dim_course_level <- tibble::tribble(
  ~detailed_course_level,       ~broad_course_level,
  "Postgraduate research",      "Postgraduate",
  "Postgraduate other",         "Postgraduate",
  "Bachelor",                   "Undergraduate",
  "Undergraduate other",        "Undergraduate",
  "Enabling",                   "Enabling",
  "Non-Award",                  "Non-Award",                  # to 2020 (enrolments) / 2023 (load)
  "Non-Award/Microcredentials", "Non-Award/Microcredentials", # renamed from 2021 (enrolments) / 2024 (load)
  "Not provided",               "Not provided"
)

stopifnot(!anyDuplicated(dim_course_level$detailed_course_level))
check_dim_coverage(dim_course_level$detailed_course_level, list(
  "fct_student_enrolment.csv"       = "detailed_course_level",
  "fct_student_load.csv"            = "detailed_course_level",
  "fct_award_course_completion.csv" = "detailed_course_level"
))

# The facts also carry broad_course_level; flag pairs that disagree with the dimension.
for (f in c("fct_student_enrolment.csv", "fct_student_load.csv", "fct_award_course_completion.csv")) {
  pairs <- readr::read_csv(file.path("data", f), col_select = c("detailed_course_level", "broad_course_level"),
                           col_types = readr::cols(.default = "c"), progress = FALSE) |> dplyr::distinct()
  bad <- dplyr::anti_join(pairs, dim_course_level, by = c("detailed_course_level", "broad_course_level"))
  if (nrow(bad)) warning(f, ": course level pairs not in the dimension: ",
                         paste(bad$detailed_course_level, "->", bad$broad_course_level, collapse = "; "), call. = FALSE)
}

readr::write_csv(dim_course_level, "data/dim_course_level.csv")
