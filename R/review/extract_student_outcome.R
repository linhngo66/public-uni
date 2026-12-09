# Student outcome rates by university, year, population and equity group
# Sources (2025 publication):
#   Section 15: attrition, retention and success rates for commencing bachelor students
#               (domestic / overseas / all). No equity breakdown: equity_group = NA.
#   Section 16: 16.1 - 16.3 equity rates and 16.8 - 16.10 equity ratios for domestic students
# Output: fct_student_outcome_rate (schema: fct_student_outcome_rate)

path15 <- "data-raw/source/student/section-15-attrition-success-retention/2025_Section15_Attrition_Retention_And_Success.xlsx"
path16 <- "data-raw/source/student/section-16-equity-performance/2025_Section16_Equity_Performance_Data.xlsx"

sheets <- tibble::tribble(
  ~path,   ~sheet,  ~metric,         ~population,                     ~unit,
  path15,  "15.1",  "attrition",     "Domestic commencing bachelor",  "percent",
  path15,  "15.2",  "attrition",     "Overseas commencing bachelor",  "percent",
  path15,  "15.3",  "attrition",     "All commencing bachelor",       "percent",
  path15,  "15.4",  "retention",     "Domestic commencing bachelor",  "percent",
  path15,  "15.5",  "retention",     "Overseas commencing bachelor",  "percent",
  path15,  "15.6",  "retention",     "All commencing bachelor",       "percent",
  path15,  "15.7",  "success",       "Domestic commencing bachelor",  "percent",
  path15,  "15.8",  "success",       "Overseas commencing bachelor",  "percent",
  path15,  "15.9",  "success",       "All commencing bachelor",       "percent",
  path16,  "16.1",  "access",        "Domestic undergraduate",        "percent",
  path16,  "16.2",  "participation", "Domestic undergraduate",        "percent",
  path16,  "16.3",  "retention",     "Domestic undergraduate",        "percent",
  path16,  "16.8",  "participation", "Total domestic",                "ratio",
  path16,  "16.9",  "retention",     "Total domestic",                "ratio",
  path16,  "16.10", "success",       "Total domestic",                "ratio"
)

strip_footnotes <- function(x) trimws(gsub("\\(\\d+\\.\\d+\\)", "", x))   # e.g. "(5.04)", "(1.08)"

# Reads one sheet into long form: institution_code, institution, equity_group, year, value.
read_outcome_sheet <- function(path, sheet) {
  raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text",
                            .name_repair = "unique_quiet")

  header_row <- which(apply(raw, 1, function(r) any(grepl("^\\d{4}$", r))))[1]
  year_cols  <- which(grepl("^\\d{4}$", unlist(raw[header_row, ])))
  years      <- unlist(raw[header_row, year_cols])
  body       <- raw[-seq_len(header_row), ]
  is_sec16   <- ncol(body) > length(year_cols) + 2

  if (is_sec16) {
    national <- body[body[[2]] %in% "National", c(3, year_cols)]
    inst     <- body[body[[1]] %in% "Higher Education Institution", c(2, 3, year_cols)]
    names(national) <- c("label", years)
    names(inst)     <- c("institution", "label", years)

    valid_years <- national |>
      tidyr::pivot_longer(-label, names_to = "year", values_to = "national") |>
      dplyr::filter(!is.na(national), national != "0") |>
      dplyr::select(label, year)

    long <- inst |>
      tidyr::pivot_longer(-c(institution, label), names_to = "year") |>
      dplyr::semi_join(valid_years, by = c("label", "year")) |>
      dplyr::mutate(equity_group = strip_footnotes(label),
                    equity_group = dplyr::if_else(equity_group == "Total Domestic", "All domestic students", equity_group))
  } else {
    inst <- body[grepl("\\(\\d{4}\\)", body[[2]]), c(2, year_cols)]
    names(inst) <- c("institution", years)

    long <- inst |>
      tidyr::pivot_longer(-institution, names_to = "year") |>
      dplyr::filter(value != "0") |>
      dplyr::mutate(equity_group = NA_character_)
  }

  long |>
    dplyr::mutate(
      institution_code = sub(".*\\((\\d{4})\\).*", "\\1", institution),
      institution      = trimws(sub("\\s*\\(\\d{4}\\).*$", "", institution)),
      year             = as.integer(year),
      value            = as.numeric(dplyr::na_if(value, "np"))
    ) |>
    dplyr::select(institution_code, institution, year, equity_group, value)
}

fct_student_outcome_rate <- sheets |>
  dplyr::mutate(data = purrr::map2(path, sheet, read_outcome_sheet)) |>
  dplyr::select(-path, -sheet) |>
  tidyr::unnest(data) |>
  dplyr::select(institution_code, institution, year, population, equity_group, metric, unit, value) |>
  dplyr::arrange(institution_code, year, population, metric, equity_group)

readr::write_csv(fct_student_outcome_rate, "data/fct_student_outcome_rate.csv", na = "")
