# fct_student_first_nations: First Nations students, commencing and all.
# Grain: institution x year.
# Source: Section 6, Tables 6.2 (headcount) and 6.3 (EFTSL), 2015-2025.
# 2015-2022 split by gender; only totals are kept.
source("R/utils/utils_student_tables.R")
source("R/utils/utils_reference.R")

folder <- "data-raw/source/student/section-6-indigenous-students"

# ==== BRONZE: read tables, all years ====
bronze <- dplyr::bind_rows(
  read_section_table(folder, "^Table 6\\.2:") |> dplyr::mutate(measure = "student_enrolment"),
  read_section_table(folder, "^Table 6\\.3:") |> dplyr::mutate(measure = "student_load")
)

# ==== SILVER: parse, flag totals, add codes ====
silver <- bronze |>
  dplyr::mutate(
    block = dplyr::case_when(grepl("^Commencing", label) ~ "commencing",
                             grepl("^All", label)        ~ "all"),
    # total = "TOTAL" / "TOTAL EFTSL" column, or no gender split (2024+)
    is_total = !grepl("\\|", label) | grepl("\\| TOTAL( EFTSL)?$", label),
    value = parse_value(value_raw),
    measure = paste0(measure, ifelse(block == "commencing", "_commencing", ""))
  ) |>
  add_institution_code(state_col = "state")

# ==== GOLD ====
fct_student_first_nations <- silver |>
  dplyr::filter(is_total) |>
  dplyr::select(institution_code, institution, year, measure, value) |>
  tidyr::pivot_wider(names_from = measure, values_from = value) |>
  dplyr::select(institution_code, institution, year,
                student_enrolment_commencing, student_enrolment,
                student_load_commencing, student_load) |>
  dplyr::arrange(dplyr::desc(year), institution)

grain <- c("institution_code", "year")
fct_student_first_nations <- add_id(fct_student_first_nations, grain)

readr::write_csv(fct_student_first_nations, "data/fct_student_first_nations.csv", na = "")
