# Build every model in R/models/ and write data/*.csv.
# Facts first, then dims: dim_institution reads the fact CSVs.
# Each model runs in its own environment so nothing leaks between files.

models <- list.files("R/models", "\\.R$", full.names = TRUE)
models <- c(
  sort(grep("/fct_", models, value = TRUE)),
  sort(grep("/dim_", models, value = TRUE))
)

for (f in models) {
  message("Building ", basename(f))
  source(f, local = new.env())
}
