# dim_help_type: HELP assistance types.
# Grain: help_type.
# Source: hard-coded. STARTUP-HELP is counted under FEE-HELP (Section 5 footnote 4.15).

# ==== GOLD ====
dim_help_type <- tibble::tribble(
  ~help_type,           ~is_loan_scheme, ~first_year,
  "HECS-HELP",          TRUE,            2015L,
  "FEE-HELP",           TRUE,            2015L,
  "OS-HELP",            TRUE,            2015L,
  "SA-HELP",            TRUE,            2015L,
  "FEE-FREE Uni Ready", FALSE,           2025L
)

readr::write_csv(dim_help_type, "data/dim_help_type.csv")
