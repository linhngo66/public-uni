# Shared test helpers. Tests run in tests/testthat; models and utils expect the project root.
root <- normalizePath(file.path("..", ".."))

in_root <- function(code) {
  old <- setwd(root)
  on.exit(setwd(old))
  force(code)
}

in_root(source("R/utils/utils_dim.R", local = TRUE))

# A data/*.csv, all columns as text.
read_data <- function(name) {
  readr::read_csv(file.path(root, "data", paste0(name, ".csv")),
                  col_types = readr::cols(.default = "c"), progress = FALSE)
}

expect_unique_key <- function(df, keys) {
  n <- sum(duplicated(df[keys]))
  expect(n == 0, sprintf("%d duplicate rows on (%s)", n, paste(keys, collapse = ", ")))
}

# Fact values in `uses` (file -> columns) must all be in `dim_values`.
expect_dim_covers <- function(dim_values, uses) {
  for (file in names(uses)) {
    vals <- fact_column_values(uses[[file]], files = file.path(root, "data", file))
    for (col in intersect(uses[[file]], names(vals))) {
      missing <- setdiff(stats::na.omit(unique(vals[[col]])), dim_values)
      expect(length(missing) == 0,
             sprintf("%s$%s not in dim: %s", file, col, paste(missing, collapse = "; ")))
    }
  }
}

# Sum of parts vs total per group, where neither has a suppressed cell.
parts_vs_total <- function(df, by) {
  df |>
    dplyr::group_by(dplyr::across(dplyr::all_of(by))) |>
    dplyr::summarise(parts = sum(value[!is_total]), total = sum(value[is_total]), .groups = "drop") |>
    dplyr::filter(!is.na(parts), !is.na(total))
}

# Rebuild a model and return its environment (bronze, silver, ...). Slow: needs SLOW_TESTS=true.
.models <- new.env()
model_env <- function(name) {
  testthat::skip_if_not(Sys.getenv("SLOW_TESTS") == "true", "slow test: set SLOW_TESTS=true")
  if (is.null(.models[[name]])) {
    env <- new.env(parent = globalenv())
    in_root(sys.source(file.path("R/models", paste0(name, ".R")), envir = env))
    .models[[name]] <- env
  }
  .models[[name]]
}
