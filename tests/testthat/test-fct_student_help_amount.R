fct <- read_data("fct_student_help_amount")

test_that("no missing values", {
  expect_false(anyNA(fct))
})
