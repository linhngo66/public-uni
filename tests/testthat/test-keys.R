# Unique, non-null key for every table: `id` for facts, first column for dims.
tables <- sub("\\.csv$", "", list.files(file.path(root, "data"), pattern = "^(fct|dim)_.*\\.csv$"))
key_rules <- validate::validator(is_unique(key), is_complete(key))

for (name in tables) {
  test_that(paste(name, "has a unique, non-null key"), {
    df <- read_data(name, text = TRUE)
    key_col <- if (startsWith(name, "fct_")) "id" else names(df)[1]
    df <- dplyr::rename(df, key = dplyr::all_of(key_col))
    cf <- validate::confront(df, key_rules)
    s <- validate::summary(cf)
    bad <- s$fails > 0 | s$nNA > 0 | s$error
    rows <- if (any(bad) && !any(s$error)) utils::capture.output(print(utils::head(validate::violating(df, cf[bad]))))
    expect(!any(bad), paste(c(paste0(name, " (", key_col, ") fails: ", paste(s$expression[bad], collapse = ", ")), rows),
                            collapse = "\n"))
  })
}
