# Soft checks: published vs perturbed totals. Warn, never fail; details in tests/reconcile/.
inst_year <- c("institution_code", "year")

test_that("staff FTE: pivot vs student-staff ratio (professional, academic)", {
  fte <- read_data("fct_staff_fte")
  ssr <- read_data("fct_student_staff_ratio")

  report_reconcile("staff_professional", reconcile(
    agg(ssr, "staff_fte_professional", inst_year),
    agg(dplyr::mutate(fte, staff_fte = staff_fte * is_professional_staff), "staff_fte", inst_year),
    inst_year
  ))
  report_reconcile("staff_academic", reconcile(
    agg(ssr, "staff_fte_academic", inst_year),
    agg(dplyr::mutate(fte, staff_fte = staff_fte * is_academic_staff), "staff_fte", inst_year),
    inst_year
  ))
})

test_that("staff FTE: organisational unit tables vs pivot", {
  report_reconcile("staff_ou", reconcile(
    agg(read_data("fct_staff_fte_ou"), "staff_fte", inst_year),
    agg(read_data("fct_staff_fte"), "staff_fte", inst_year),
    inst_year
  ))
})

test_that("student load: liability status vs pivot, by broad liability status", {
  by <- c(inst_year, "broad_liability_status")
  liability <- read_data("fct_student_liability_status") |>
    dplyr::left_join(dplyr::select(read_data("dim_liability_status"), detailed_liability_status, broad_liability_status),
                     by = "detailed_liability_status")

  report_reconcile("student_load_liability", reconcile(
    agg(liability, "student_load", by),
    agg(read_data("fct_student_load"), "student_load", by),
    by
  ))
})

test_that("student enrolment: residency vs pivot, by citizenship (all and commencing)", {
  by <- c(inst_year, "citizenship", "measure")
  residency <- read_data("fct_student_residency") |>
    dplyr::left_join(dplyr::select(read_data("dim_residence_status"), residence_status, citizenship), by = "residence_status") |>
    tidyr::pivot_longer(c(student_enrolment, student_enrolment_commencing), names_to = "measure", values_to = "value")
  enrolment <- read_data("fct_student_enrolment")
  enrolment <- dplyr::bind_rows(
    dplyr::mutate(enrolment, measure = "student_enrolment"),
    dplyr::mutate(dplyr::filter(enrolment, commencing == "Commencing"), measure = "student_enrolment_commencing")
  )

  report_reconcile("student_enrolment_residency", reconcile(
    agg(residency, "value", by),
    agg(enrolment, "student_enrolment", by),
    by
  ))
})
