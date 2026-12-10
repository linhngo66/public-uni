# dim_mode_of_attendance: how students study.
# Grain: mode_of_attendance.
# Source: hard-coded, values as in the pivot facts. Last 3 only in award course completions.

# ==== GOLD ====
dim_mode_of_attendance <- tibble::tribble(
  ~mode_of_attendance,         ~completions_only,
  "Internal",                  FALSE,
  "External",                  FALSE,
  "Multi-modal",               FALSE,
  "Not provided",              FALSE,
  "Completed through OUA",     TRUE,
  "Completed other than OUA",  TRUE,
  "Submitted original work",   TRUE
)

readr::write_csv(dim_mode_of_attendance, "data/dim_mode_of_attendance.csv")
