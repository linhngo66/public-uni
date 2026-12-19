test_that("completion rate components sum to 100", {
  cr <- read_data("fct_student_completion_rate")
  bad <- cr |>
    dplyr::mutate(total = pct_completed + pct_never_returned + pct_reenrolled_dropped_out + pct_still_enrolled) |>
    dplyr::filter(!is.na(total), abs(total - 100) > 0.05)
  expect_no_rows(bad, "fct_student_completion_rate: components != 100 (tol 0.05)")
})

test_that("commencing <= all", {
  res <- read_data("fct_student_residency")
  expect_no_rows(dplyr::filter(res, student_enrolment_commencing > student_enrolment),
                 "fct_student_residency: commencing enrolment > all")

  fn <- read_data("fct_student_first_nations")
  expect_no_rows(dplyr::filter(fn, student_enrolment_commencing > student_enrolment),
                 "fct_student_first_nations: commencing enrolment > all")
  expect_no_rows(dplyr::filter(fn, student_load_commencing > student_load),
                 "fct_student_first_nations: commencing load > all")
})

test_that("casual staff FTE <= all staff FTE", {
  ou <- read_data("fct_staff_fte_ou")
  expect_no_rows(dplyr::filter(ou, staff_fte_casual > staff_fte + 1e-9),
                 "fct_staff_fte_ou: staff_fte_casual > staff_fte")
})
