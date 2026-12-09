# Student completion rates by university, cohort, population, equity group and completion window
# Sources (2025 publication):
#   Section 16.5 - 16.7: four / six / nine year completion rates for domestic undergraduates by equity group
#   Section 17.3:        four / six / nine year completion rates for commencing domestic bachelor students
#                        (no equity breakdown: equity_group = NA)
# Output: fct_student_completion_rate (schema: fct_student_completion_rate)

path16 <- "data-raw/source/student/section-16-equity-performance/2025_Section16_Equity_Performance_Data.xlsx"
path17 <- "data-raw/source/student/section-17-completion-rate/2025_Section17_Completion_Rates.xlsx"

sheets <- tibble::tribble(
  ~path,   ~sheet,  ~population,
  path16,  "16.5",  "Domestic undergraduate",
  path16,  "16.6",  "Domestic undergraduate",
  path16,  "16.7",  "Domestic undergraduate",
  path17,  "17.3",  "Domestic commencing bachelor"
)

# Source column headers -> schema measure names (headers differ slightly between sections)
measure_lookup <- c(
  "Completed in any year"                   = "pct_completed",
  "Completed, in any year"                  = "pct_completed",
  "Never came back after the first year"    = "pct_never_returned",
  "Re-enrolled, but dropped out"            = "pct_reenrolled_dropped_out",
  "Re-enrolled but dropped out"             = "pct_reenrolled_dropped_out",
  "Still enrolled at the end of the period" = "pct_still_enrolled"
)
window_lookup <- c("Four Years" = 4L, "Six Years" = 6L, "Nine Years" = 9L)

strip_footnotes <- function(x) trimws(gsub("\\(\\d+\\.\\d+\\)", "", x))   # e.g. "(5.04)", "(1.08)"

# Reads one sheet: institution, equity_group, duration, timeframe and the 4 measures.
# Section 16: Group | Category | Label | Duration | Timeframe | measures
# Section 17: State | Institution | Duration | Timeframe | measures
read_completion_sheet <- function(path, sheet) {
  raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text",
                            .name_repair = "unique_quiet")

  header_row <- which(apply(raw, 1, function(r) any(r %in% "Timeframe")))[1]
  headers    <- trimws(unlist(raw[header_row, ]))
  body       <- raw[-seq_len(header_row), ]
  names(body) <- dplyr::coalesce(measure_lookup[headers], headers)
  stopifnot(all(unname(measure_lookup) %in% names(body)))

  if ("Label" %in% names(body)) {
    # Equity labels have one series per definition edition (e.g. 2011/2016/2021 SEIFA);
    # keep only the timeframes where the National row for that label has data
    valid <- body |>
      dplyr::filter(Category %in% "National", !is.na(pct_completed), pct_completed != "0") |>
      dplyr::distinct(Label, Duration, Timeframe)

    body <- body |>
      dplyr::filter(Group %in% "Higher Education Institution") |>
      dplyr::semi_join(valid, by = c("Label", "Duration", "Timeframe")) |>
      dplyr::mutate(institution  = Category,
                    equity_group = strip_footnotes(Label),
                    equity_group = dplyr::if_else(equity_group == "Total Domestic", "All domestic students", equity_group))
  } else {
    body <- body |>
      dplyr::filter(grepl("\\(\\d{4}\\)", Institution)) |>        # university rows have a code
      dplyr::mutate(institution = Institution, equity_group = NA_character_)
  }

  body |>
    dplyr::mutate(
      institution_code  = sub(".*\\((\\d{4})\\).*", "\\1", institution),
      institution       = trimws(sub("\\s*\\(\\d{4}\\).*$", "", institution)),
      cohort_start_year = as.integer(sub("^(\\d{4})\\D+(\\d{4})$", "\\1", Timeframe)),   # "2011–2014" or "2011-2014"
      cohort_end_year   = as.integer(sub("^(\\d{4})\\D+(\\d{4})$", "\\2", Timeframe)),
      completion_window = unname(window_lookup[Duration]),
      dplyr::across(dplyr::starts_with("pct_"), \(v) as.numeric(dplyr::na_if(v, "np")))   # np = not published
    ) |>
    dplyr::select(institution_code, institution, cohort_start_year, cohort_end_year, equity_group,
                  completion_window, dplyr::starts_with("pct_"))
}

fct_student_completion_rate <- sheets |>
  dplyr::mutate(data = purrr::map2(path, sheet, read_completion_sheet)) |>
  dplyr::select(-path, -sheet) |>
  tidyr::unnest(data) |>
  dplyr::select(institution_code, institution, cohort_start_year, cohort_end_year, population, equity_group,
                completion_window, pct_completed, pct_never_returned, pct_reenrolled_dropped_out, pct_still_enrolled) |>
  dplyr::arrange(institution_code, population, equity_group, completion_window, cohort_start_year)

# Checks: window matches the timeframe, and one row per university, cohort, population, equity group and window
stopifnot(
  with(fct_student_completion_rate, all(cohort_end_year - cohort_start_year + 1 == completion_window)),
  !anyDuplicated(fct_student_completion_rate[c("institution_code", "cohort_start_year", "population",
                                               "equity_group", "completion_window")])
)

readr::write_csv(fct_student_completion_rate, "data/fct_student_completion_rate.csv", na = "")
