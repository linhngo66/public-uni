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