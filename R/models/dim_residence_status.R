# dim_residence_status: detailed residence status and its citizenship group.
# Grain: residence_status.
# Source: hard-coded, values as in fct_student_residency.

# ==== GOLD ====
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

readr::write_csv(dim_residence_status, "data/dim_residence_status.csv", na = "")
