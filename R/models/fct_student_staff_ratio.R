# fct_student_staff_ratio: onshore student load, staff FTE and student-staff ratios.
# Grain: institution x year.
# Source: Staff Appendix 2 (2025 edition), sheets A2.01 (ratios) and A2.02 (load and FTE).
source("R/utils/utils_parse.R")
source("R/utils/utils_reference.R")

path <- "data-raw/source/staff/student-staff-ratio/2025_Staff_A2_Student_Staff_Ratios.xlsx"

# ==== BRONZE: read 2 sheets ====
# Sheet with one block of year columns per measure -> code, institution, year, measure, value_raw.
read_year_blocks <- function(sheet, year_row, measures) {
  raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text", .name_repair = "unique_quiet")
  header_year <- unlist(raw[year_row, ])
  year_cols   <- which(grepl("^\\d{4}$", header_year))
  block       <- cumsum(c(1, diff(year_cols) > 1))
  stopifnot(max(block) == length(measures))

  raw[-seq_len(year_row), c(2, 3, year_cols)] |>
    stats::setNames(c("institution_code", "institution", paste(measures[block], header_year[year_cols], sep = "__"))) |>
    dplyr::filter(grepl("^\\d{4}$", institution_code)) |>
    tidyr::pivot_longer(-c(institution_code, institution), names_to = c("measure", "year"),
                        names_sep = "__", values_to = "value_raw")
}

bronze_ratio <- read_year_blocks("A2.01", year_row = 6,
                                 c("student_staff_ratio_academic", "student_staff_ratio_professional"))
bronze_load  <- read_year_blocks("A2.02", year_row = 5,
                                 c("student_load_onshore", "staff_fte", "staff_fte_academic", "staff_fte_professional"))

# ==== SILVER: parse, wide, join, check codes ====
to_wide <- function(d) {
  d |>
    dplyr::mutate(year = as.integer(year), value = parse_value(value_raw)) |>
    dplyr::select(-value_raw) |>
    tidyr::pivot_wider(names_from = measure, values_from = value)
}

silver <- to_wide(bronze_load) |>
  dplyr::select(-staff_fte) |>
  dplyr::full_join(dplyr::select(to_wide(bronze_ratio), -institution),
                   by = c("institution_code", "year"), relationship = "one-to-one") |>
  add_institution_code(name_col = "institution", code_col = "institution_code")

# ==== GOLD ====
fct_student_staff_ratio <- silver |>
  dplyr::select(institution_code, institution, year, student_load_onshore, staff_fte_academic,
                staff_fte_professional, student_staff_ratio_academic, student_staff_ratio_professional)

grain <- c("institution_code", "year")
fct_student_staff_ratio <- add_id(fct_student_staff_ratio, grain)

readr::write_csv(fct_student_staff_ratio, "data/fct_student_staff_ratio.csv", na = "")
