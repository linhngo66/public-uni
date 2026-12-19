# fct_student_help_assistance: students receiving HELP, by HELP type.
# Grain: institution x year x help_type.
# Source: Section 5, Table 5.7 (2015-2025) + Table 5.9 FEE-FREE Uni Ready (2025 only).
source("R/utils/utils_student_tables.R")
source("R/utils/utils_reference.R")

folder <- "data-raw/source/student/section-5-liability-status"

# ==== BRONZE: read tables, all years ====
bronze_loans     <- read_section_table(folder, "^Table 5\\.7:")
bronze_uni_ready <- read_section_table(folder, "^Table 5\\.9:", required = FALSE)

# ==== SILVER: map labels, parse, add codes ====
help_type_lookup <- c("HECS HELP" = "HECS-HELP", "FEE HELP" = "FEE-HELP",
                      "OS HELP" = "OS-HELP", "SA HELP" = "SA-HELP")

# Total column dropped: a student can use more than one scheme.
loans <- bronze_loans |>
  dplyr::filter(!grepl("^total", label, ignore.case = TRUE)) |>
  dplyr::mutate(help_type = map_labels(label, help_type_lookup, "HELP type"),
                help_recipients = parse_value(value_raw),
                student_load = NA_real_)

uni_ready <- bronze_uni_ready |>
  dplyr::mutate(measure = map_labels(label, c("All Students" = "help_recipients", "EFTSL" = "student_load"), "Table 5.9"),
                value = parse_value(value_raw)) |>
  dplyr::select(year, institution_raw, state, measure, value) |>
  tidyr::pivot_wider(names_from = measure, values_from = value) |>
  dplyr::mutate(help_type = "FEE-FREE Uni Ready")

silver <- dplyr::bind_rows(
  dplyr::select(loans,     year, institution_raw, state, help_type, help_recipients, student_load),
  dplyr::select(uni_ready, year, institution_raw, state, help_type, help_recipients, student_load)
) |>
  add_institution_code(state_col = "state")

# ==== GOLD ====
fct_student_help_assistance <- silver |>
  dplyr::select(institution_code, institution, year, help_type, help_recipients, student_load) |>
  dplyr::arrange(dplyr::desc(year), institution, help_type)

grain <- c("institution_code", "year", "help_type")
fct_student_help_assistance <- add_id(fct_student_help_assistance, grain)

readr::write_csv(fct_student_help_assistance, "data/fct_student_help_assistance.csv", na = "")
