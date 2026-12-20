# dim_staff_function: main type of work in fct_staff_fte.
# Grain: staff_function.
# Source: hard-coded, values as in the pivot facts.

# ==== GOLD ====
dim_staff_function <- tibble::tribble(
  ~staff_function,                    ~is_teaching_function,
  "Teaching only function",          TRUE,
  "Teaching and research function",  TRUE,
  "Research only function",          FALSE,
  "Other function",                  FALSE
)

readr::write_csv(dim_staff_function, "data/dim_staff_function.csv")
