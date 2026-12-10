# dim_loan_type: loan types in fct_student_help_amount.
# Grain: loan_type.
# Source: hard-coded.

# ==== GOLD ====
dim_loan_type <- tibble::tribble(
  ~loan_type,             ~description,
  "CPS",                  "Commonwealth supported students (HECS-HELP).",
  "Domestic fee-paying",  "Domestic fee-paying students (FEE-HELP)."
)

readr::write_csv(dim_loan_type, "data/dim_loan_type.csv")
