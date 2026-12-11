fct <- read_data("fct_student_help_amount")

test_that("one row per institution, year and loan type", {
  expect_unique_key(fct, c("institution_code", "year", "loan_type"))
})

test_that("no missing values", {
  expect_false(anyNA(fct))
})
