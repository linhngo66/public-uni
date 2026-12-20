# fct_student_help_amount: HELP amounts charged, paid up front and deferred as debt.
# Grain: institution x year x loan_type.
# Source: Section 5, Table 5.8, 2015-2025.
# Note: charged_amount_aud is not always paid up front + debt in the source.
source("R/utils/utils_excel.R")
source("R/utils/utils_parse.R")
source("R/utils/utils_reference.R")

folder <- "data-raw/source/student/section-5-liability-status"

# ==== BRONZE: read Table 5.8, all years ====
measure_lookup <- c("amount charged" = "charged_amount_aud", "amount paid up front" = "upfront_amount_aud",
                    "help debt" = "debt_amount_aud")

# Table 5.8 -> long: institution_raw, loan_type, measure, value_raw.
# Two blocks (CPS, domestic fee-paying) of 3 measure columns.
read_help_amount_sheet <- function(raw) {
  header_row <- which(apply(raw, 1, function(r) any(tolower(squish(r)) %in% "amount charged")))[1]
  labels <- tolower(squish(unlist(raw[header_row, ])))
  measure_cols <- which(labels %in% names(measure_lookup))
  stopifnot(length(measure_cols) == 6)

  loan_label <- squish(unlist(raw[header_row - 1, ]))[measure_cols[c(1, 4)]]
  loan_type <- dplyr::case_when(grepl("^Commonwealth supported", loan_label) ~ "CPS",
                                grepl("^Domestic fee-paying", loan_label)    ~ "Domestic fee-paying")
  stopifnot(!anyNA(loan_type))

  # Institution = rightmost text cell left of the first measure column.
  body <- raw[(header_row + 1):nrow(raw), ]
  id_cols <- body[, seq_len(measure_cols[1] - 1)]
  institution_raw <- apply(id_cols, 1, function(r) c(NA, stats::na.omit(r)) |> utils::tail(1))

  body[, measure_cols] |>
    stats::setNames(paste(rep(loan_type, each = 3), measure_lookup[labels[measure_cols]], sep = "__")) |>
    dplyr::mutate(institution_raw = squish(institution_raw)) |>
    dplyr::filter(!is.na(.data[[paste0(loan_type[1], "__charged_amount_aud")]]),
                  !grepl("^total|^% change", institution_raw, ignore.case = TRUE)) |>
    tidyr::pivot_longer(-institution_raw, names_to = c("loan_type", "measure"), names_sep = "__",
                        values_to = "value_raw")
}

files <- list.files(folder, pattern = "\\.xlsx?$", full.names = TRUE)
bronze <- purrr::map(files, function(f) {
  tryCatch({
    s <- read_titled_sheet(f, "^Table 5\\.8")
    stopifnot(grepl("Amounts Charged", s$title))
    read_help_amount_sheet(s$raw) |> dplyr::mutate(year = s$year, .before = 1)
  }, error = function(e) stop(basename(f), ": ", conditionMessage(e), call. = FALSE))
}) |>
  purrr::list_rbind()

# ==== SILVER: drop aggregates, parse, add codes ====
silver <- bronze |>
  dplyr::filter(!grepl("Non-University|Table C", institution_raw)) |>
  dplyr::mutate(value = parse_value(value_raw)) |>
  add_institution_code()

# ==== GOLD ====
fct_student_help_amount <- silver |>
  dplyr::select(institution_code, institution, year, loan_type, measure, value) |>
  tidyr::pivot_wider(names_from = measure, values_from = value) |>
  dplyr::select(institution_code, institution, year, loan_type, charged_amount_aud, upfront_amount_aud, debt_amount_aud) |>
  dplyr::arrange(dplyr::desc(year), institution, loan_type)

grain <- c("institution_code", "year", "loan_type")
fct_student_help_amount <- add_id(fct_student_help_amount, grain)

readr::write_csv(fct_student_help_amount, "data/fct_student_help_amount.csv", na = "")
