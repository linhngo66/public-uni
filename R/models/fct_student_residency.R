# fct_student_residency: enrolments by detailed residence status, commencing and all.
# Grain: institution x year x residence_status.
# Source: Table 1.10 / 1.12 (commencing, Section 1) and 2.10 / 2.12 (all, Section 2), 2015-2025.
source("R/utils/utils_student_tables.R")
source("R/utils/utils_reference.R")

# ==== BRONZE: read tables, all years ====
bronze <- dplyr::bind_rows(
  read_section_table("data-raw/source/student/section-1-commencing-students",
                     "^Table 1\\.1[02]: Commencing Students by State, Higher Education Institution, Citizenship and Residence Status") |>
    dplyr::mutate(measure = "student_enrolment_commencing"),
  read_section_table("data-raw/source/student/section-2-all-student",
                     "^Table 2\\.1[02]: All Students by State, Higher Education Institution, Citizenship and Residence Status") |>
    dplyr::mutate(measure = "student_enrolment")
)

# ==== SILVER: map labels, parse, flag totals, add codes ====
# Label -> status. "Other domestic" split in 2021; labels reworded in 2023.
status_lookup <- c(
  "Australian citizen"                                      = "Australian citizen",
  "New Zealand citizen"                                     = "New Zealand citizen",
  "Other domestic"                                          = "Other domestic",
  "Permanent resident"                                      = "Permanent resident",
  "Permanent humanitarian visa"                             = "Permanent humanitarian visa",
  "Temporary entry permit"                                  = "Temporary entry permit",
  "Temporary entry permit and resides in Australia"         = "Temporary entry permit",
  "Other overseas"                                          = "Other overseas",
  "Other overseas student who resides outside of Australia" = "Other overseas",
  "Not provided"                                            = "Not provided"
)

silver <- bronze |>
  dplyr::mutate(detail = sub("^.* \\| ", "", label)) |>
  dplyr::filter(!grepl("International concentration", detail)) |>
  dplyr::mutate(
    is_total = grepl("^total$", detail, ignore.case = TRUE),
    residence_status = map_labels(detail, status_lookup, "residence status", ignore = detail[is_total]),
    value = parse_value(value_raw)
  ) |>
  add_institution_code(state_col = "state")

# ==== GOLD ====
fct_student_residency <- silver |>
  dplyr::filter(!is_total) |>
  dplyr::select(institution_code, institution, year, residence_status, measure, value) |>
  tidyr::pivot_wider(names_from = measure, values_from = value) |>
  dplyr::select(institution_code, institution, year, residence_status,
                student_enrolment_commencing, student_enrolment) |>
  dplyr::arrange(dplyr::desc(year), institution, residence_status)

grain <- c("institution_code", "year", "residence_status")
fct_student_residency <- add_id(fct_student_residency, grain)

readr::write_csv(fct_student_residency, "data/fct_student_residency.csv", na = "")
