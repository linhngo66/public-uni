# fct_student_completion_rate: 4 / 6 / 9 year completion rates.
# Grain: institution x cohort x population x equity_group x completion_window.
# Source (2025 publication):
#   Section 16: 16.5-16.7, domestic undergraduates by equity group
#   Section 17: 17.3, commencing domestic bachelor, no equity split (equity_group = NA)
source("R/utils/utils_student_tables.R")
source("R/utils/utils_reference.R")

path16 <- "data-raw/source/student/section-16-equity-performance/2025_Section16_Equity_Performance_Data.xlsx"
path17 <- "data-raw/source/student/section-17-completion-rate/2025_Section17_Completion_Rates.xlsx"

sheets <- tibble::tribble(
  ~path,   ~sheet,  ~population,
  path16,  "16.5",  "Domestic undergraduate",
  path16,  "16.6",  "Domestic undergraduate",
  path16,  "16.7",  "Domestic undergraduate",
  path17,  "17.3",  "Domestic commencing bachelor"
)

# ==== BRONZE: read sheets ====
# Header -> measure name (spelling differs by section).
measure_lookup <- c(
  "Completed in any year"                   = "pct_completed",
  "Completed, in any year"                  = "pct_completed",
  "Never came back after the first year"    = "pct_never_returned",
  "Re-enrolled, but dropped out"            = "pct_reenrolled_dropped_out",
  "Re-enrolled but dropped out"             = "pct_reenrolled_dropped_out",
  "Still enrolled at the end of the period" = "pct_still_enrolled"
)

# One sheet -> institution (with code), label (Section 16 only), Duration, Timeframe, pct_* (text).
# Section 16: Group | Category | Label | Duration | Timeframe | measures
# Section 17: State | Institution | Duration | Timeframe | measures
read_completion_sheet <- function(path, sheet) {
  raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text", .name_repair = "unique_quiet")
  header_row <- which(apply(raw, 1, function(r) any(r %in% "Timeframe")))[1]
  headers    <- trimws(unlist(raw[header_row, ]))
  body       <- raw[-seq_len(header_row), ]
  names(body) <- dplyr::coalesce(measure_lookup[headers], headers)
  stopifnot(all(unname(measure_lookup) %in% names(body)))

  if ("Label" %in% names(body)) {
    national <- dplyr::filter(body, Category %in% "National")
    body |>
      dplyr::filter(Group %in% "Higher Education Institution") |>
      keep_published_series(national, by = c("Label", "Duration", "Timeframe"), value_col = "pct_completed") |>
      dplyr::mutate(institution = Category, label = Label)
  } else {
    body |>
      dplyr::filter(grepl("\\(\\d{4}\\)", Institution)) |>   # university rows have a code
      dplyr::mutate(institution = Institution, label = NA_character_)
  }
}

bronze <- sheets |>
  dplyr::mutate(data = purrr::map2(path, sheet, read_completion_sheet)) |>
  tidyr::unnest(data)

# ==== SILVER: parse, standardise, add codes ====
silver <- bronze |>
  dplyr::mutate(
    cohort_start_year = as.integer(sub("^(\\d{4})\\D+(\\d{4})$", "\\1", Timeframe)),   # "2011–2014" or "2011-2014"
    cohort_end_year   = as.integer(sub("^(\\d{4})\\D+(\\d{4})$", "\\2", Timeframe)),
    completion_window = map_labels(Duration, c("Four Years" = 4L, "Six Years" = 6L, "Nine Years" = 9L), "duration"),
    equity_group = standardise_equity_group(label),
    dplyr::across(dplyr::starts_with("pct_"), parse_value)
  ) |>
  add_institution_code(name_col = "institution")

# ==== GOLD ====
fct_student_completion_rate <- silver |>
  dplyr::select(institution_code, institution, cohort_start_year, cohort_end_year, population, equity_group,
                completion_window, pct_completed, pct_never_returned, pct_reenrolled_dropped_out, pct_still_enrolled) |>
  dplyr::arrange(institution_code, population, equity_group, completion_window, cohort_start_year)

grain <- c("institution_code", "cohort_start_year", "population", "equity_group",
           "completion_window")
fct_student_completion_rate <- add_id(fct_student_completion_rate, grain)

readr::write_csv(fct_student_completion_rate, "data/fct_student_completion_rate.csv", na = "")
