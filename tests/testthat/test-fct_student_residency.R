test_that("one row per institution, year and residence status", {
  expect_unique_key(read_data("fct_student_residency"), c("institution_code", "year", "residence_status"))
})

test_that("statuses add up to the published total", {
  off <- model_env("fct_student_residency")$silver |>
    parts_vs_total(c("year", "institution_code", "measure")) |>
    dplyr::filter(abs(parts - total) > 0.5)
  expect_equal(nrow(off), 0)
})
