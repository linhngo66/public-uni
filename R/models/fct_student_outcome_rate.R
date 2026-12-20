# fct_student_outcome_rate: attrition, retention, success, access and participation rates.
# Grain: institution x year x population x equity_group x metric.
# Source (2025 publication):
#   Section 15: 15.1-15.9, commencing bachelor students, no equity split (equity_group = NA)
#   Section 16: 16.1-16.3 equity rates, 16.8-16.10 equity ratios, domestic students
source("R/utils/utils_student_tables.R")
source("R/utils/utils_reference.R")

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

# ==== BRONZE: read sheets ====
# One sheet -> long: institution (with code), label (Section 16 only), year, value_raw.
# Years as columns. Section 16 keeps only series the National row publishes.
read_outcome_sheet <- function(path, sheet) {
  raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text", .name_repair = "unique_quiet")
  header_row <- which(apply(raw, 1, function(r) any(grepl("^\\d{4}$", r))))[1]
  year_cols  <- which(grepl("^\\d{4}$", unlist(raw[header_row, ])))
  years      <- unlist(raw[header_row, year_cols])
  body       <- raw[-seq_len(header_row), ]

  if (ncol(body) > length(year_cols) + 2) {   # Section 16: Group | Category | Label | years
    to_long <- function(d, id) {
      names(d) <- c(id, years)
      tidyr::pivot_longer(d, -dplyr::all_of(id), names_to = "year", values_to = "value_raw")
    }
    national <- to_long(body[body[[2]] %in% "National", c(3, year_cols)], "label")
    inst     <- to_long(body[body[[1]] %in% "Higher Education Institution", c(2, 3, year_cols)], c("institution", "label"))
    keep_published_series(inst, national, by = c("label", "year"), value_col = "value_raw")
  } else {                                     # Section 15: State | Institution | years
    inst <- body[grepl("\\(\\d{4}\\)", body[[2]]), c(2, year_cols)]
    names(inst) <- c("institution", years)
    tidyr::pivot_longer(inst, -institution, names_to = "year", values_to = "value_raw") |>
      dplyr::filter(value_raw != "0") |>
      dplyr::mutate(label = NA_character_)
  }
}

bronze <- sheets |>
  dplyr::mutate(data = purrr::map2(path, sheet, read_outcome_sheet)) |>
  tidyr::unnest(data)

# ==== SILVER: parse, standardise, add codes ====
silver <- bronze |>
  dplyr::mutate(
    year = as.integer(year),
    equity_group = standardise_equity_group(label),
    value = parse_value(value_raw)
  ) |>
  add_institution_code(name_col = "institution")

# ==== GOLD ====
fct_student_outcome_rate <- silver |>
  dplyr::select(institution_code, institution, year, population, equity_group, metric, unit, metric_value = value) |>
  dplyr::arrange(institution_code, year, population, metric, equity_group)

grain <- c("institution_code", "year", "population", "equity_group", "metric")
fct_student_outcome_rate <- add_id(fct_student_outcome_rate, grain)

readr::write_csv(fct_student_outcome_rate, "data/fct_student_outcome_rate.csv", na = "")
