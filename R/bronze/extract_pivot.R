source("inst/get_pivot_data.R")

# Files to extract: subject, year, path
pivot_files <- tibble::tribble(
  ~subject,                          ~year, ~path,
  "staff",                           2021,  "data-raw/source/staff/pivot-staff/2021_Staff_Pivot_table.xlsx",
  "staff",                           2025,  "data-raw/source/staff/pivot-staff/2025_Staff_Pivot_table.xlsx",
  "student_enrollment",              2021,  "data-raw/source/student/pivot-student-enrollment/2021_Pivot_Table_Student_Enrolment.xlsx",
  "student_enrollment",              2025,  "data-raw/source/student/pivot-student-enrollment/Student_Enrolment_Pivot_Table_2025.xlsx",
  "student_load",                    2021,  "data-raw/source/student/pivot-student-load/2021_Pivot_Table_Student_Load.xlsx",
  "student_load",                    2025,  "data-raw/source/student/pivot-student-load/Student_Load_Pivot_Table_2025.xlsx",
  "student_award_course_completion", 2021,  "data-raw/source/student/pivot-award-course-completion/2021_Pivot_Table_Award_Course_Completions-ACC.xlsx",
  "student_award_course_completion", 2025,  "data-raw/source/student/pivot-award-course-completion/Award_Course_Completions_Pivot_Table_2025.xlsx"
)

# Extract every pivot cache in one file. Cache 1 only
extract_pivot_file <- function(subject, year, path, out_dir = "data-raw/bronze") {
  df <- get_pivot_data(path, cache = 1)

  csv_path <- file.path(out_dir, paste0("stg_", subject, "_", year, ".csv"))
  write_csv(df, csv_path, na = "")
  message(basename(path), " -> ", csv_path, " (", nrow(df), " rows)")

  tibble(subject = subject, year = year, path = path, csv = csv_path)
}

# Run for all files
extracted <- purrr::pmap_dfr(pivot_files, extract_pivot_file)
extracted