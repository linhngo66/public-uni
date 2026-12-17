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
  readr::read_csv(
    here::here(paste0("data/", name, ".csv")),
    col_types = readr::cols(.default = "c"), progress = FALSE)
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
