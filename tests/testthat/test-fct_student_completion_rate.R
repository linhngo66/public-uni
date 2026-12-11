fct <- read_data("fct_student_completion_rate")

test_that("completion window matches the cohort timeframe", {
  span <- as.integer(fct$cohort_end_year) - as.integer(fct$cohort_start_year) + 1
  expect_true(all(span == as.integer(fct$completion_window)))
})

test_that("one row per institution, cohort, population, equity group and window", {
  expect_unique_key(fct, c("institution_code", "cohort_start_year", "population", "equity_group", "completion_window"))
})
