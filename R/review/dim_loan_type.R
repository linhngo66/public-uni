# dim_loan_type: loan types used in fct_student_help_amount (hard-coded).
source("R/review/utils_dim.R")

dim_loan_type <- tibble::tribble(
  ~loan_type,             ~description,
  "CPS",                  "Commonwealth supported students (HECS-HELP).",
  "Domestic fee-paying",  "Domestic fee-paying students (FEE-HELP)."
)

check_dim_coverage(dim_loan_type$loan_type, list("fct_student_help_amount.csv" = "loan_type"))

readr::write_csv(dim_loan_type, "data/dim_loan_type.csv")
