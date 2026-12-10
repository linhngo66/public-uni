# dim_type_of_attendance: full-time or part-time.
# Grain: type_of_attendance.
# Source: hard-coded.

# ==== GOLD ====
dim_type_of_attendance <- tibble::tibble(type_of_attendance = c("Full-time", "Part-time", "Not provided"))

readr::write_csv(dim_type_of_attendance, "data/dim_type_of_attendance.csv")
