test_that("statuses add up to the published total", {
  off <- model_env("fct_student_residency")$silver |>
    parts_vs_total(c("year", "institution_code", "measure")) |>
    dplyr::filter(abs(parts - total) > 0.5)
  expect_equal(nrow(off), 0)
})
