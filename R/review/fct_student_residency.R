# fct_student_residency: enrolments by detailed residence status.
# Sources (one workbook per year, 2015-2025):
#   Commencing: Table 1.10 (2015-2023) / Table 1.12 (2024-2025), Section 1
#   All:        Table 2.10 (2015-2023) / Table 2.12 (2024-2025), Section 2
source("R/review/utils_student_tables.R")

# Column labels -> residence_status. Labels changed in 2021 ("Other domestic" was split)
# and were reworded in 2023; reworded labels map to the same status.
status_lookup <- c(
  "Australian citizen"                                    = "Australian citizen",
  "New Zealand citizen"                                   = "New Zealand citizen",
  "Other domestic"                                        = "Other domestic",
  "Permanent resident"                                    = "Permanent resident",
  "Permanent humanitarian visa"                           = "Permanent humanitarian visa",
  "Temporary entry permit"                                = "Temporary entry permit",
  "Temporary entry permit and resides in Australia"       = "Temporary entry permit",
  "Other overseas"                                        = "Other overseas",
  "Other overseas student who resides outside of Australia" = "Other overseas",
  "Not provided"                                          = "Not provided"
)

read_residency <- function(folder, title_pattern, measure) {
  read_section_table(folder, title_pattern) |>
    dplyr::mutate(detail = sub("^.* \\| ", "", label)) |>
    dplyr::filter(!grepl("International concentration", detail)) |>
    dplyr::mutate(
      is_total = grepl("^total$", detail, ignore.case = TRUE),
      residence_status = unname(status_lookup[detail]),
      value = parse_value(value_raw),
      measure = measure
    )
}

residency_long <- dplyr::bind_rows(
  read_residency("data-raw/source/student/section-1-commencing-students",
                 "^Table 1\\.1[02]: Commencing Students by State, Higher Education Institution, Citizenship and Residence Status",
                 "student_enrolment_commencing"),
  read_residency("data-raw/source/student/section-2-all-student",
                 "^Table 2\\.1[02]: All Students by State, Higher Education Institution, Citizenship and Residence Status",
                 "student_enrolment")
)

unknown <- unique(residency_long$detail[!residency_long$is_total & is.na(residency_long$residence_status)])
if (length(unknown)) stop("Unknown residence status labels: ", paste(unknown, collapse = "; "))

# Check: statuses add up to the published total (only where no cell is suppressed).
total_check <- residency_long |>
  dplyr::group_by(year, institution_raw, measure) |>
  dplyr::summarise(parts = sum(value[!is_total]), total = sum(value[is_total]), .groups = "drop") |>
  dplyr::filter(!is.na(parts), !is.na(total), abs(parts - total) > 0.5)
if (nrow(total_check)) warning(nrow(total_check), " university-years where statuses do not add up to the total")

fct_student_residency <- residency_long |>
  dplyr::filter(!is_total) |>
  add_institution_code() |>
  dplyr::select(institution_code, institution, year, residence_status, measure, value) |>
  tidyr::pivot_wider(names_from = measure, values_from = value) |>
  dplyr::select(institution_code, institution, year, residence_status,
                student_enrolment_commencing, student_enrolment) |>
  dplyr::arrange(dplyr::desc(year), institution, residence_status)

stopifnot(!anyDuplicated(fct_student_residency[c("institution_code", "year", "residence_status")]))

readr::write_csv(fct_student_residency, "data/fct_student_residency.csv", na = "")
