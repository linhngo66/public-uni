test_that("gender columns add up to the total (EFTSL rounded, tol 2)", {
  silver <- model_env("fct_student_first_nations")$silver
  off <- silver |>
    dplyr::group_by(year, institution_code, measure) |>
    dplyr::filter(any(!is_total)) |>
    dplyr::ungroup() |>
    parts_vs_total(c("year", "institution_code", "measure")) |>
    dplyr::filter(abs(parts - total) > 2)
  expect_equal(nrow(off), 0)
})
