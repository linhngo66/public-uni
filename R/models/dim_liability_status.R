# dim_liability_status: detailed liability status and its broad group.
# Grain: detailed_liability_status.
# Source: hard-coded, values as in fct_student_liability_status.

# ==== GOLD ====
dim_liability_status <- tibble::tribble(
  ~detailed_liability_status,                        ~broad_liability_status,           ~first_year, ~last_year,
  "Student contribution liable",                     "Commonwealth supported students", 2015L,       NA,
  "Student contribution exempt",                     "Commonwealth supported students", 2015L,       NA,
  "FEE-HELP",                                        "Domestic fee-paying students",    2015L,       NA,
  "Paid up front",                                   "Domestic fee-paying students",    2015L,       NA,
  "Tuition fee exempt",                              "Domestic fee-paying students",    2015L,       NA,
  "Non-award students",                              "Other domestic students",         2015L,       NA,
  "RTS students",                                    "Other domestic students",         2015L,       2016L,  # replaced by RTP
  "Domestic student receiving RTP with fees offset", "Other domestic students",         2017L,       NA,
  "Overseas students (not split)",                   "Overseas students",               2015L,       2016L,  # split from 2017
  "Overseas student receiving RTP with fees offset", "Overseas students",               2017L,       NA,
  "Overseas fee-paying students",                    "Overseas students",               2017L,       NA,
  "Not provided",                                    "Not provided",                    2021L,       NA
)

readr::write_csv(dim_liability_status, "data/dim_liability_status.csv", na = "")
