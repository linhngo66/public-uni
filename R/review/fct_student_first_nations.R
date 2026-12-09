# fct_student_first_nations: First Nations (Indigenous) students, commencing and all.
# Sources (Section 6, one workbook per year, 2015-2025):
#   Table 6.2: Commencing and All First Nations Students by State and Higher Education Institution
#   Table 6.3: Actual Student Load (EFTSL) for Commencing and All First Nations Students ...
# 2015-2022 split each block by gender (Males, Females, from 2020 Indeterminate/Intersex/Unspecified, TOTAL);
# 2023-2025 publish totals only. Only the totals are kept.
source("R/review/utils_student_tables.R")

read_first_nations <- function(title_pattern, measure_prefix) {
  read_section_table("data-raw/source/student/section-6-indigenous-students", title_pattern) |>
    dplyr::mutate(
      block = dplyr::case_when(
        grepl("^Commencing", label) ~ "commencing",
        grepl("^All", label)        ~ "all"
      ),
      # A column is a total if it is labelled TOTAL / TOTAL EFTSL or has no gender label (2024-2025).
      is_total = !grepl("\\|", label) | grepl("\\| TOTAL( EFTSL)?$", label),
      value = parse_value(value_raw)
    ) |>
    dplyr::mutate(measure = paste0(measure_prefix, ifelse(block == "commencing", "_commencing", "")))
}

first_nations_long <- dplyr::bind_rows(
  read_first_nations("^Table 6\\.2:", "student_enrolment"),
  read_first_nations("^Table 6\\.3:", "student_load")
)
stopifnot(!anyNA(first_nations_long$block))

# Check: gender columns add up to the total (only where no cell is suppressed; EFTSL is rounded).
gender_check <- first_nations_long |>
  dplyr::group_by(year, institution_raw, measure) |>
  dplyr::filter(any(!is_total)) |>
  dplyr::summarise(parts = sum(value[!is_total]), total = sum(value[is_total]), .groups = "drop") |>
  dplyr::filter(!is.na(parts), !is.na(total), abs(parts - total) > 2)
if (nrow(gender_check)) warning(nrow(gender_check), " rows where gender columns differ from the total by more than 2")

fct_student_first_nations <- first_nations_long |>
  dplyr::filter(is_total) |>
  add_institution_code() |>
  dplyr::select(institution_code, institution, year, measure, value) |>
  tidyr::pivot_wider(names_from = measure, values_from = value) |>
  dplyr::select(institution_code, institution, year,
                student_enrolment_commencing, student_enrolment,
                student_load_commencing, student_load) |>
  dplyr::arrange(dplyr::desc(year), institution)

stopifnot(!anyDuplicated(fct_student_first_nations[c("institution_code", "year")]))

readr::write_csv(fct_student_first_nations, "data/fct_student_first_nations.csv", na = "")
