folder_path <- "data-raw/source/student/section-5-liability-status"

squish <- function(x) trimws(gsub("[[:space:]]+", " ", x))

# Strips footnote markers such as "(a)", "(1.03)" and the provider code "(3013)".
clean_name <- function(x) squish(gsub("\\((\\d{4}|\\d\\.\\d{2}|[a-z])\\)", "", x))

measure_lookup <- c(
  "amount charged"       = "amount_charged",
  "amount paid up front" = "amount_paid_upfront",
  "help debt"            = "debt_amount"
)

# Reads Table 5.8 from one yearly workbook into long form:
# institution_raw, year, loan_type, measure, value.
read_help_sheet <- function(path) {
  sheets <- readxl::excel_sheets(path)
  sheet <- sheets[sheets %in% c("5.8", "8")]
  stopifnot(length(sheet) == 1)

  raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text", .name_repair = "unique_quiet")
  title <- squish(raw[[1]][grepl("^Table 5\\.8", raw[[1]])])
  stopifnot(length(title) == 1, grepl("Amounts Charged", title))
  year <- as.integer(regmatches(title, gregexpr("\\d{4}", title))[[1]] |> utils::tail(1))

  # Header row holds the measure labels; the row above holds the loan types.
  header_row <- which(apply(raw, 1, function(r) any(tolower(squish(r)) %in% "amount charged")))[1]
  labels <- tolower(squish(unlist(raw[header_row, ])))
  measure_cols <- which(labels %in% names(measure_lookup))
  stopifnot(length(measure_cols) == 6)

  loan_label <- squish(unlist(raw[header_row - 1, ]))
  block_start <- measure_cols[c(1, 4)]
  loan_type <- ifelse(grepl("^Commonwealth supported", loan_label[block_start]), "CPS",
                      ifelse(grepl("^Domestic fee-paying", loan_label[block_start]), "Domestic fee-paying", NA))
  stopifnot(!anyNA(loan_type))

  # Institution = rightmost text cell left of the first measure column.
  id_cols <- raw[(header_row + 1):nrow(raw), seq_len(measure_cols[1] - 1)]
  institution_raw <- apply(id_cols, 1, function(r) c(NA, stats::na.omit(r)) |> utils::tail(1))

  raw[(header_row + 1):nrow(raw), measure_cols] |>
    stats::setNames(paste(rep(loan_type, each = 3), measure_lookup[labels[measure_cols]], sep = "__")) |>
    dplyr::mutate(institution_raw = squish(institution_raw), year = year) |>
    dplyr::filter(!is.na(.data[[paste0(loan_type[1], "__amount_charged")]]),
                  !grepl("^total|^% change", institution_raw, ignore.case = TRUE)) |>
    tidyr::pivot_longer(-c(institution_raw, year), names_to = c("loan_type", "measure"), names_sep = "__") |>
    dplyr::mutate(value = as.numeric(value))
}

files <- list.files(folder_path, pattern = "\\.xlsx?$", full.names = TRUE)
help_long <- purrr::map(files, function(f) {
  tryCatch(read_help_sheet(f), error = function(e) stop(basename(f), ": ", conditionMessage(e), call. = FALSE))
}) |>
  purrr::list_rbind() |>
  # Aggregates of non-university providers are not universities.
  dplyr::filter(!grepl("Non-University|Table C", institution_raw))

# ---- Institution codes ----------------------------------------------------------
# Only the 2025 file prints the provider code, e.g. "Monash University (3035)".
# Earlier years are matched by name; older spellings are mapped here.
name_aliases <- tibble::tribble(
  ~name,                                                  ~institution_code,
  "Batchelor Institute of Indigenous Tertiary Education", "2246",
  "Central Queensland University",                        "2200",
  "Curtin University of Technology",                      "2236",
  "The University of New South Wales",                    "3013",
  "The University of Wollongong",                         "1058",
  "Torrens University Australia Limited",                 "4449",
  "University of Sydney",                                 "3040"
)

coded_names <- help_long |>
  dplyr::filter(grepl("\\(\\d{4}\\)", institution_raw)) |>
  dplyr::distinct(institution_raw) |>
  dplyr::transmute(name = clean_name(institution_raw),
                   institution_code = sub("^.*\\((\\d{4})\\).*$", "\\1", institution_raw))

code_lookup <- dplyr::bind_rows(coded_names, name_aliases)
stopifnot(!anyDuplicated(code_lookup$name))

# Each code takes its latest published name; Batchelor (last listed 2017) keeps its own.
institution_names <- coded_names |>
  dplyr::bind_rows(dplyr::anti_join(name_aliases, coded_names, by = "institution_code")) |>
  dplyr::rename(institution = name)

help_coded <- help_long |>
  dplyr::mutate(name = clean_name(institution_raw)) |>
  dplyr::left_join(code_lookup, by = "name", relationship = "many-to-one")

missing_code <- unique(help_coded$name[is.na(help_coded$institution_code)])
if (length(missing_code) > 0) stop("No code for: ", paste(missing_code, collapse = "; "))

# ---- fct_student_help_amount ----------------------------------------------------
fct_student_help_amount <- help_coded |>
  dplyr::select(institution_code, year, loan_type, measure, value) |>
  tidyr::pivot_wider(names_from = measure, values_from = value) |>
  dplyr::left_join(institution_names, by = "institution_code", relationship = "many-to-one") |>
  dplyr::select(institution_code, institution, year, loan_type, amount_charged, amount_paid_upfront, debt_amount) |>
  dplyr::arrange(dplyr::desc(year), institution, loan_type)

stopifnot(
  !anyDuplicated(fct_student_help_amount[c("institution_code", "year", "loan_type")]),
  !anyNA(fct_student_help_amount)
)

# Note: amount_charged is not always paid up front + debt in the source (about half
# the rows differ, by up to ~$4m). Parsed values reconcile to each sheet's grand total.

readr::write_csv(fct_student_help_amount, "data/fct_student_help_amount.csv", na = "")
