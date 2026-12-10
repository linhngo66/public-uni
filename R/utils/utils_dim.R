# Dim helpers.

# Distinct values of `cols` in each fact CSV (as text), plus `source` file name.
fact_column_values <- function(cols, files = list.files("data", pattern = "^fct_.*\\.csv$", full.names = TRUE)) {
  purrr::map(files, function(f) {
    header <- names(readr::read_csv(f, n_max = 0, show_col_types = FALSE))
    use <- intersect(cols, header)
    if (!length(use)) return(NULL)
    readr::read_csv(f, col_select = dplyr::all_of(use), col_types = readr::cols(.default = "c"), progress = FALSE) |>
      dplyr::distinct() |>
      dplyr::mutate(source = basename(f))
  }) |>
    purrr::list_rbind()
}
