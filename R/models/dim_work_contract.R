# dim_work_contract: work contract types in fct_staff_fte.
# Grain: work_contract.
# Source: hard-coded, values as in the pivot facts.

# ==== GOLD ====
dim_work_contract <- tibble::tribble(
  ~work_contract,                        ~is_casual,
  "Full-Time and Fractional Full-Time",  FALSE,
  "Actual Casual",                       TRUE
)

readr::write_csv(dim_work_contract, "data/dim_work_contract.csv")
