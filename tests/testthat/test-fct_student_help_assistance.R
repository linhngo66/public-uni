test_that("one row per institution, year and HELP type", {
  expect_unique_key(read_data("fct_student_help_assistance"), c("institution_code", "year", "help_type"))
})
