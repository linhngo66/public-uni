# Helpers for test-financial.R. Functions only; reading the workbooks happens in the test file.
withr::with_dir(root, {
  source("R/utils/utils_financial.R")
  source("R/utils/utils_reference.R")
})

# Separately rounded published figures ($'000) can differ by a few thousand dollars.
rounding <- 5000

is_total <- function(x) x %in% financial_total_headers | grepl("^All Institutions", x)

# Tables 1-5 for every year, totals kept: list named "1".."5".
read_financial_source <- function() {
  tables <- c("1", "2", "3", "4", "5")
  by_file <- withr::with_dir(root, purrr::map(financial_files(), function(path) {
    tops <- sheet_tops(path, top_n = 8)
    purrr::map(purrr::set_names(tables), \(t) read_financial_sheet(path, as.integer(t), keep_totals = TRUE, tops = tops))
  }))
  purrr::map(purrr::set_names(tables), \(t) purrr::list_rbind(purrr::map(by_file, t)))
}

# Institution columns only, with institution_code.
src_institutions <- function(b) {
  withr::with_dir(root, add_institution_code(dplyr::filter(b, !is_total(institution_raw)), name_col = "institution_raw"))
}

# A gold finance fact with its dim_financial_item levels.
read_financial_fact <- function(name) {
  item_levels <- dplyr::select(financial_items, financial_item_code, statement, level_1:level_4, first_year, last_year, is_derived)
  dplyr::left_join(read_data(name), item_levels, by = "financial_item_code")
}

# Gold sums for every leaf code and every dim level value.
gold_rollup <- function(g, by, amount = "amount_aud") {
  g |>
    dplyr::select(dplyr::all_of(by), amount = dplyr::all_of(amount), financial_item_code, level_1:level_4) |>
    tidyr::pivot_longer(c(financial_item_code, level_1:level_4), names_to = "rollup_level", values_to = "rollup_value") |>
    dplyr::summarise(gold = sum(amount), .by = c(dplyr::all_of(by), rollup_level, rollup_value))
}

# Source leaf and subtotal rows whose value differs from the gold roll-up.
rollup_mismatches <- function(s, gold, by) {
  s |>
    dplyr::filter(!is.na(financial_item_code) | !is.na(rollup_level)) |>
    dplyr::mutate(rollup_level = dplyr::if_else(is.na(financial_item_code), rollup_level, "financial_item_code"),
                  rollup_value = dplyr::coalesce(financial_item_code, rollup_value)) |>
    dplyr::left_join(gold, by = c(by, "rollup_level", "rollup_value")) |>
    dplyr::mutate(gold = dplyr::coalesce(gold, 0)) |>
    dplyr::filter(abs(value * 1000 - gold) > 1) |>
    dplyr::select(dplyr::all_of(by), label, occurrence, source = value, gold)
}

# Source rows with a given label (per institution-year[-sector]) whose value differs from `gold`.
result_mismatches <- function(s, label_value, gold, by) {
  s |>
    dplyr::filter(label == label_value) |>
    dplyr::select(dplyr::all_of(by), source = value) |>
    dplyr::left_join(gold, by = by) |>
    dplyr::filter(is.na(gold) | abs(source * 1000 - gold) > 1)
}

# Source inconsistency (not a warehouse error): warn with the first 10 rows, never fail.
warn_rows <- function(df, rule) {
  if (nrow(df)) {
    shown <- utils::capture.output(print(utils::head(df, 10)))
    warning(paste(c(paste0(rule, ": ", nrow(df), " rows"), shown), collapse = "\n"), call. = FALSE)
  }
  succeed()
}
