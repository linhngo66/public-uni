# fct_student_help_assistance: students receiving HELP, by HELP type.
# Sources (Section 5):
#   Table 5.7: Number of students receiving HELP assistance by HELP type and Higher Education Institution (2015-2025)
#   Table 5.9: Actual Student Load (EFTSL) and All Students for FEE-FREE Uni Ready Students (2025 only)
source("R/review/utils_student_tables.R")

folder <- "data-raw/source/student/section-5-liability-status"

help_type_lookup <- c(
  "HECS HELP" = "HECS-HELP",
  "FEE HELP"  = "FEE-HELP",
  "OS HELP"   = "OS-HELP",
  "SA HELP"   = "SA-HELP"
)

# Table 5.7: one column per scheme; the Total column (students receiving any HELP) is dropped,
# because a student can use more than one scheme.
help_loans <- read_section_table(folder, "^Table 5\\.7:") |>
  dplyr::filter(!grepl("^total", label, ignore.case = TRUE)) |>
  dplyr::mutate(help_type = unname(help_type_lookup[label]),
                help_recipients = parse_value(value_raw),
                student_load = NA_real_)

unknown <- unique(help_loans$label[is.na(help_loans$help_type)])
if (length(unknown)) stop("Unknown HELP type labels: ", paste(unknown, collapse = "; "))

# Table 5.9: FEE-FREE Uni Ready (2025 only): all students and EFTSL.
uni_ready <- read_section_table(folder, "^Table 5\\.9:", required = FALSE) |>
  dplyr::mutate(measure = dplyr::case_when(label == "All Students" ~ "help_recipients",
                                           label == "EFTSL"        ~ "student_load"),
                value = parse_value(value_raw))
stopifnot(!anyNA(uni_ready$measure))

uni_ready <- uni_ready |>
  dplyr::select(year, institution_raw, measure, value) |>
  tidyr::pivot_wider(names_from = measure, values_from = value) |>
  dplyr::mutate(help_type = "FEE-FREE Uni Ready")

fct_student_help_assistance <- dplyr::bind_rows(
  dplyr::select(help_loans, year, institution_raw, help_type, help_recipients, student_load),
  dplyr::select(uni_ready,  year, institution_raw, help_type, help_recipients, student_load)
) |>
  add_institution_code() |>
  dplyr::select(institution_code, institution, year, help_type, help_recipients, student_load) |>
  dplyr::arrange(dplyr::desc(year), institution, help_type)

stopifnot(!anyDuplicated(fct_student_help_assistance[c("institution_code", "year", "help_type")]))

readr::write_csv(fct_student_help_assistance, "data/fct_student_help_assistance.csv", na = "")
