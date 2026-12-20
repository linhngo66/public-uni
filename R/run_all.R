# Build every model in R/models/ and write data/*.csv.

derived <- "R/models/fct_financial_metric.R"
models <- list.files("R/models", "\\.R$", full.names = TRUE)
models <- c(
  sort(setdiff(grep("/fct_", models, value = TRUE), derived)),
  sort(grep("/dim_", models, value = TRUE)),
  derived
)

for (f in models) {
  message("Building ", basename(f))
  source(f, local = new.env())
}
