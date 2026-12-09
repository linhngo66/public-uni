# dim_help_type: HELP assistance types (hard-coded).
# STARTUP-HELP is not reported separately: it is counted under FEE-HELP (Section 5 footnote 4.15).
source("R/review/utils_dim.R")

dim_help_type <- tibble::tribble(
  ~help_type,           ~is_loan_scheme, ~first_year,
  "HECS-HELP",          TRUE,            2015L,
  "FEE-HELP",           TRUE,            2015L,
  "OS-HELP",            TRUE,            2015L,
  "SA-HELP",            TRUE,            2015L,
  "FEE-FREE Uni Ready", FALSE,           2025L
)

stopifnot(!anyDuplicated(dim_help_type$help_type))
check_dim_coverage(dim_help_type$help_type, list("fct_student_help_assistance.csv" = "help_type"))

readr::write_csv(dim_help_type, "data/dim_help_type.csv")
