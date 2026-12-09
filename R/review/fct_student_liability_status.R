# fct_student_liability_status: load and headcount by detailed liability status.
# Sources (Section 5, one workbook per year, 2015-2025):
#   Table 5.4: Actual Student Load (EFTSL) for All Students by Higher Education Institution and Liability Status
#   Table 5.6: All Students by Higher Education Institution and Liability Status
source("R/review/utils_student_tables.R")

# Column labels (group | column) -> detailed_liability_status. Spelling varies by year.
# 2015-2016: research students were "RTS students" and overseas students were not split.
detail_lookup <- tibble::tribble(
  ~pattern,                                       ~detailed_liability_status,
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

match_detail <- function(label) {
  hits <- vapply(tolower(label), function(l) {
    i <- which(vapply(detail_lookup$pattern, grepl, logical(1), x = l))
    if (length(i) == 1) detail_lookup$detailed_liability_status[i] else NA_character_
  }, character(1))
  unname(hits)
}

read_liability <- function(title_pattern, measure) {
  read_section_table("data-raw/source/student/section-5-liability-status", title_pattern) |>
    dplyr::mutate(
      last_part = sub("^.* \\| ", "", label),
      # current-year grand total; "Total 2014" etc. are prior-year totals and sub-totals are dropped
      is_total = grepl("^total( eftsl| students)?$", last_part, ignore.case = TRUE),
      is_drop  = grepl("^sub-total$|^total \\d{4}$", last_part, ignore.case = TRUE),
      detailed_liability_status = match_detail(label),
      value = parse_value(value_raw),
      measure = measure
    ) |>
    dplyr::filter(!is_drop)
}

liability_long <- dplyr::bind_rows(
  read_liability("^Table 5\\.4:", "student_load"),
  read_liability("^Table 5\\.6:", "student_enrolment")
)

unknown <- unique(liability_long$label[!liability_long$is_total & is.na(liability_long$detailed_liability_status)])
if (length(unknown)) stop("Unknown liability status labels: ", paste(unknown, collapse = "; "))

# Check against the published total (only where no cell is suppressed):
# - EFTSL: statuses add up to the total (allowing for rounding).
# - Headcount: a student with more than one status is counted in each, so statuses add up to
#   at least the total (unique students). Do not sum student_enrolment across statuses.
total_check <- liability_long |>
  dplyr::group_by(year, institution_raw, measure) |>
  dplyr::summarise(parts = sum(value[!is_total]), total = sum(value[is_total]), .groups = "drop") |>
  dplyr::filter(!is.na(parts), !is.na(total),
                (measure == "student_load" & abs(parts - total) > 5) |
                  (measure == "student_enrolment" & parts < total))
if (nrow(total_check)) warning(nrow(total_check), " university-years that do not reconcile with the total")

fct_student_liability_status <- liability_long |>
  dplyr::filter(!is_total) |>
  add_institution_code() |>
  dplyr::select(institution_code, institution, year, detailed_liability_status, measure, value) |>
  tidyr::pivot_wider(names_from = measure, values_from = value) |>
  dplyr::select(institution_code, institution, year, detailed_liability_status, student_load, student_enrolment) |>
  dplyr::arrange(dplyr::desc(year), institution, detailed_liability_status)

stopifnot(!anyDuplicated(fct_student_liability_status[c("institution_code", "year", "detailed_liability_status")]))

readr::write_csv(fct_student_liability_status, "data/fct_student_liability_status.csv", na = "")
