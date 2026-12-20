# Run all tests and print a summary: Rscript tests/testthat.R (from the project root or tests/).
tests <- if (dir.exists("tests/testthat")) "tests" else "."
res <- as.data.frame(testthat::test_dir(file.path(tests, "testthat"), reporter = "summary", stop_on_failure = FALSE))

by_file <- dplyr::summarise(res, tests = dplyr::n(), passed = sum(passed), failed = sum(failed),
                            errors = sum(error), warnings = sum(warning), .by = file)
cat("\n== Tests by file\n")
print(by_file, row.names = FALSE)

summary_path <- file.path(tests, "reconcile", "summary.csv")
if (file.exists(summary_path)) {
  cat("\n== Reconciliation (rows by status; details in tests/reconcile/)\n")
  print(as.data.frame(readr::read_csv(summary_path, show_col_types = FALSE)), row.names = FALSE)
}

if (any(res$failed > 0 | res$error)) quit(status = 1)
