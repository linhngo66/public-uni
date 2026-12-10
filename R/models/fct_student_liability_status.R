# fct_student_liability_status: EFTSL and headcount by detailed liability status.
# Grain: institution x year x detailed_liability_status.
# Source: Section 5, Tables 5.4 (EFTSL) and 5.6 (headcount), 2015-2025.
# Headcount: a student with 2+ statuses is counted in each, so do not sum across statuses.
source("R/utils/utils_student_tables.R")
source("R/utils/utils_reference.R")

folder <- "data-raw/source/student/section-5-liability-status"

# ==== BRONZE: read tables, all years ====
bronze <- dplyr::bind_rows(
  read_section_table(folder, "^Table 5\\.4:") |> dplyr::mutate(measure = "student_load"),
  read_section_table(folder, "^Table 5\\.6:") |> dplyr::mutate(measure = "student_enrolment")
)

# ==== SILVER: map labels, parse, flag totals, add codes ====
# Label (group | column) pattern -> status. Spelling varies by year.
# 2015-2016: "RTS students", and overseas not split.
status_patterns <- tibble::tribble(
  ~pattern,                                       ~value,
  "contribution liable",                          "Student contribution liable",
  "contribution exempt",                          "Student contribution exempt",
  "fee-help",                                     "FEE-HELP",
  "paid up.front",                                "Paid up front",
  "tuition fee exempt",                           "Tuition fee exempt",
  "non-award students",                           "Non-award students",
  "^other domestic students \\| rts students",    "RTS students",
  "domestic student receiving rtp",               "Domestic student receiving RTP with fees offset",
  "overseas student receiving rtp",               "Overseas student receiving RTP with fees offset",
  "overseas fee-paying students",                 "Overseas fee-paying students",
  "^overseas students$",                          "Overseas students (not split)",
  "not provided$",                                "Not provided"
)

# Value of the one pattern that matches (case-insensitive); NA if none or 2+.
match_patterns <- function(x, lookup) {
  hits <- vapply(tolower(x), function(l) {
    i <- which(vapply(lookup$pattern, grepl, logical(1), x = l))
    if (length(i) == 1) lookup$value[i] else NA_character_
  }, character(1))
  unname(hits)
}

silver <- bronze |>
  dplyr::mutate(
    last_part = sub("^.* \\| ", "", label),
    # grand total kept (flagged); sub-totals and prior-year totals ("Total 2014") dropped
    is_total = grepl("^total( eftsl| students)?$", last_part, ignore.case = TRUE),
    is_drop  = grepl("^sub-total$|^total \\d{4}$", last_part, ignore.case = TRUE),
    detailed_liability_status = match_patterns(label, status_patterns),
    value = parse_value(value_raw)
  ) |>
  dplyr::filter(!is_drop) |>
  add_institution_code()

unknown <- unique(silver$label[!silver$is_total & is.na(silver$detailed_liability_status)])
if (length(unknown)) stop("Unknown liability status labels: ", paste(unknown, collapse = "; "))

# ==== GOLD ====
fct_student_liability_status <- silver |>
  dplyr::filter(!is_total) |>
  dplyr::select(institution_code, institution, year, detailed_liability_status, measure, value) |>
  tidyr::pivot_wider(names_from = measure, values_from = value) |>
  dplyr::select(institution_code, institution, year, detailed_liability_status, student_load, student_enrolment) |>
  dplyr::arrange(dplyr::desc(year), institution, detailed_liability_status)

readr::write_csv(fct_student_liability_status, "data/fct_student_liability_status.csv", na = "")
