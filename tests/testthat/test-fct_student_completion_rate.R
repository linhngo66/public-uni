fct <- read_data("fct_student_completion_rate")

test_that("completion window matches the cohort timeframe", {
  span <- as.integer(fct$cohort_end_year) - as.integer(fct$cohort_start_year) + 1
  expect_true(all(span == as.integer(fct$completion_window)))
})
