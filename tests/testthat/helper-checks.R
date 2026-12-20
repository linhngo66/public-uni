# Shared test helpers. Tests run in tests/testthat, so paths are built from the project root.
root <- normalizePath(file.path("..", ".."))

# A data/*.csv. id and institution_code are always text; text = TRUE reads every column as text.
read_data <- function(name, text = FALSE) {
  path <- file.path(root, "data", paste0(name, ".csv"))
  cols <- names(readr::read_csv(path, n_max = 0, show_col_types = FALSE))
  types <- ifelse(text | cols %in% c("id", "institution_code"), "c", "?")
  readr::read_csv(path, col_types = paste(types, collapse = ""), progress = FALSE)
}

# Fails with the first 10 rows if df has any.
expect_no_rows <- function(df, rule) {
  shown <- utils::capture.output(print(utils::head(df, 10)))
  expect(nrow(df) == 0, paste(c(paste0(rule, ": ", nrow(df), " violating rows"), shown), collapse = "\n"))
}

# Distinct values of `cols` in each fact CSV (as text), plus `source` file name.
fact_column_values <- function(cols) {
  files <- list.files(file.path(root, "data"), pattern = "^fct_.*\\.csv$", full.names = TRUE)
  purrr::map(files, function(f) {
    use <- intersect(cols, names(readr::read_csv(f, n_max = 0, show_col_types = FALSE)))
    if (!length(use)) return(NULL)
    readr::read_csv(f, col_select = dplyr::all_of(use), col_types = readr::cols(.default = "c"), progress = FALSE) |>
      dplyr::distinct() |>
      dplyr::mutate(source = basename(f))
  }) |>
    purrr::list_rbind()
}
