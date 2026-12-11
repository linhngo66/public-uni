test_that("one row per institution, year and status", {
  expect_unique_key(read_data("fct_student_liability_status"), c("institution_code", "year", "detailed_liability_status"))
})

test_that("statuses reconcile with the published total", {
  # EFTSL adds up (tol 5). Headcount: a student with 2+ statuses counts in each, so parts >= total.
  off <- model_env("fct_student_liability_status")$silver |>
    parts_vs_total(c("year", "institution_code", "measure")) |>
    dplyr::filter((measure == "student_load" & abs(parts - total) > 5) |
                    (measure == "student_enrolment" & parts < total))
  expect_equal(nrow(off), 0)
})
