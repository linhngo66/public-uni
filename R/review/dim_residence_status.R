# dim_residence_status: detailed residence status and the citizenship group it rolls up to (hard-coded).
# Matches the residence_status values written by R/review/fct_student_residency.R.
source("R/review/utils_dim.R")

dim_residence_status <- tibble::tribble(
  ~residence_status,             ~citizenship,   ~first_year, ~last_year,
  "Australian citizen",          "Domestic",     2015L,       NA,
  "New Zealand citizen",         "Domestic",     2015L,       NA,
  "Other domestic",              "Domestic",     2015L,       2020L,  # split into the next two from 2021
  "Permanent resident",          "Domestic",     2021L,       NA,
  "Permanent humanitarian visa", "Domestic",     2021L,       NA,
  "Temporary entry permit",      "Overseas",     2015L,       NA,
  "Other overseas",              "Overseas",     2015L,       NA,
  "Not provided",                "Not provided", 2021L,       2023L
)

stopifnot(!anyDuplicated(dim_residence_status$residence_status))
check_dim_coverage(dim_residence_status$residence_status, list("fct_student_residency.csv" = "residence_status"))

readr::write_csv(dim_residence_status, "data/dim_residence_status.csv", na = "")
