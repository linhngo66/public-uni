# unique, and non-null keys for all fact tables
fct_names <- sub("\\.csv$", "", list.files(file.path(root, "data"), pattern = "^fct_.*\\.csv$"))
id_rules <- validate::validator(is_unique(id), is_complete(id))

for (name in fct_names) {
  test_that(paste(name, "has a unique, non-null id"), {
    df <- read_data(name)
    cf <- validate::confront(df, id_rules)
    s <- validate::summary(cf)
    bad <- s$fails > 0 | s$nNA > 0 | s$error
    rows <- if (any(bad) && !any(s$error)) utils::capture.output(print(utils::head(validate::violating(df, cf[bad]))))
    expect(!any(bad), paste(c(paste0(name, " fails: ", paste(s$expression[bad], collapse = ", ")), rows),
                            collapse = "\n"))
  })
}
