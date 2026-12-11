# Run from the project root: testthat::test_dir("tests/testthat")
# Slow checks (rebuild models): Sys.setenv(SLOW_TESTS = "true") first.
testthat::test_dir("testthat")
