path <- "data-raw/source/staff/student-staff-ratio/2025_Staff_A2_Student_Staff_Ratios.xlsx"

read_year_blocks <- function(path, sheet, year_row, measures) {
  raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE,
                            col_types = "text", .name_repair = "unique_quiet")

  header_year <- unlist(raw[year_row, ])
  year_cols   <- which(grepl("^\\d{4}$", header_year))
  block       <- cumsum(c(1, diff(year_cols) > 1))
  stopifnot(max(block) == length(measures))
  measure     <- measures[block]

  raw[-seq_len(year_row), c(2, 3, year_cols)] |>
    stats::setNames(c("institution_code", "institution",
                      paste(measure, header_year[year_cols], sep = "__"))) |>
    dplyr::filter(grepl("^\\d{4}$", institution_code)) |>
    tidyr::pivot_longer(-c(institution_code, institution),
                        names_to = c("measure", "year"), names_sep = "__") |>
    dplyr::mutate(
      year  = as.integer(year),
      value = as.numeric(dplyr::na_if(value, "-"))
    ) |>
    tidyr::pivot_wider(names_from = measure, values_from = value)
}

student_staff_ratio <- read_year_blocks(
  path, sheet = "A2.01", year_row = 6,
  measures = c("student_staff_ratio_academic", "student_staff_ratio_professional")
)

student_staff_load <- read_year_blocks(
  path, sheet = "A2.02", year_row = 5,
  measures = c("student_load_onshore", "staff_fte", "staff_fte_academic", "staff_fte_professional")
) |>
  dplyr::select(-staff_fte)

student_staff <- student_staff_load |>
  dplyr::full_join(
    dplyr::select(student_staff_ratio, -institution),
    by = c("institution_code", "year"),
    relationship = "one-to-one"
  )

readr::write_csv(student_staff, "data/fct_student_staff_ratio.csv")
