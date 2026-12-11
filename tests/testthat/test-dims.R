dim_files <- list.files(file.path(root, "data"), pattern = "^dim_.*\\.csv$")

test_that("every dim has a unique key (first column)", {
  for (f in dim_files) {
    d <- read_data(sub("\\.csv$", "", f))
    expect(!anyDuplicated(d[[1]]), paste0(f, ": duplicate ", names(d)[1]))
  }
})

pivot_student <- c("fct_student_enrolment.csv", "fct_award_course_completion.csv")
fields <- c("field_of_education_primary", "field_of_education_secondary",
            "broad_field_of_education_primary", "broad_field_of_education_secondary")

test_that("fact values are covered by their dim", {
  dim_col <- function(name, col = 1) read_data(name)[[col]]

  expect_dim_covers(dim_col("dim_course_level"),
                    purrr::set_names(rep(list("detailed_course_level"), 3), c(pivot_student, "fct_student_load.csv")))
  expect_dim_covers(dim_col("dim_equity_group"),
                    list("fct_student_outcome_rate.csv" = "equity_group", "fct_student_completion_rate.csv" = "equity_group"))
  expect_dim_covers(dim_col("dim_field_of_education"),
                    c(purrr::set_names(rep(list(fields), 2), pivot_student), list("fct_student_load.csv" = "field_of_education")))
  expect_dim_covers(dim_col("dim_gender"),
                    purrr::set_names(rep(list("gender"), 4), c(pivot_student, "fct_student_load.csv", "fct_staff_fte.csv")))
  expect_dim_covers(dim_col("dim_help_type"), list("fct_student_help_assistance.csv" = "help_type"))
  expect_dim_covers(dim_col("dim_liability_status"), list("fct_student_liability_status.csv" = "detailed_liability_status"))
  expect_dim_covers(dim_col("dim_liability_status", "broad_liability_status"),
                    list("fct_student_load.csv" = "broad_liability_status"))
  expect_dim_covers(dim_col("dim_loan_type"), list("fct_student_help_amount.csv" = "loan_type"))
  expect_dim_covers(dim_col("dim_mode_of_attendance"), purrr::set_names(rep(list("mode_of_attendance"), 2), pivot_student))
  expect_dim_covers(dim_col("dim_residence_status"), list("fct_student_residency.csv" = "residence_status"))
  expect_dim_covers(dim_col("dim_special_course"), purrr::set_names(rep(list("special_course"), 2), pivot_student))
  expect_dim_covers(dim_col("dim_type_of_attendance"), purrr::set_names(rep(list("type_of_attendance"), 2), pivot_student))
})

test_that("fact course level pairs match dim_course_level", {
  dim <- read_data("dim_course_level")
  for (f in c(pivot_student, "fct_student_load.csv")) {
    pairs <- fact_column_values(c("detailed_course_level", "broad_course_level"), files = file.path(root, "data", f))
    bad <- dplyr::anti_join(pairs, dim, by = c("detailed_course_level", "broad_course_level"))
    expect(nrow(bad) == 0, paste0(f, ": pairs not in dim: ",
                                  paste(bad$detailed_course_level, "->", bad$broad_course_level, collapse = "; ")))
  }
})

test_that("dim_institution has short_name and provider_table for every code", {
  d <- read_data("dim_institution")
  missing <- d$institution_code[is.na(d$short_name) | is.na(d$provider_table)]
  expect(length(missing) == 0, paste("missing manual attributes:", paste(missing, collapse = ", ")))
})
