# Shared helper for the dim_* scripts in R/review.

# Warns about values in fact tables that are missing from a dimension.
# `uses` is a named list: fact CSV in data/ -> column(s) that should join to the dimension.
check_dim_coverage <- function(dim_values, uses) {
  for (file in names(uses)) {
    path <- file.path("data", file)
    if (!file.exists(path)) next
    header <- names(readr::read_csv(path, n_max = 0, show_col_types = FALSE))
    cols <- intersect(uses[[file]], header)
    if (!length(cols)) next
    d <- readr::read_csv(path, col_select = dplyr::all_of(cols), col_types = readr::cols(.default = "c"),
                         progress = FALSE)
    for (col in cols) {
      missing <- setdiff(stats::na.omit(unique(d[[col]])), dim_values)
      if (length(missing)) {
        warning(file, "$", col, " has values not in the dimension: ", paste(missing, collapse = "; "), call. = FALSE)
      }
    }
  }
  invisible(TRUE)
}
