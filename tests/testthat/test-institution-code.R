# Every fact carries a valid institution_code that joins dim_institution.
fct_files <- list.files(file.path(root, "data"), pattern = "^fct_.*\\.csv$")
dim <- read_data("dim_institution")
facts <- fact_column_values(c("institution_code", "institution"))

test_that("every fact has institution_code, with no NAs", {
  skip("until Task 12: pivot facts have no institution_code yet")
  for (f in fct_files) {
    header <- names(readr::read_csv(file.path(root, "data", f), n_max = 0, show_col_types = FALSE))
    expect("institution_code" %in% header, paste(f, "has no institution_code"))
  }
  expect_false(anyNA(facts$institution_code))
})

test_that("every fact code is in dim_institution", {
  orphans <- setdiff(facts$institution_code, dim$institution_code)
  expect(length(orphans) == 0, paste("fact codes not in dim:", paste(orphans, collapse = ", ")))
})

test_that("every dim code is used by a fact", {
  skip("until pivot facts map NUHEP rows to placeholder codes")
  unused <- setdiff(dim$institution_code, facts$institution_code)
  expect(length(unused) == 0, paste("dim codes not in any fact:", paste(unused, collapse = ", ")))
})

test_that("fact institution names match dim_institution", {
  bad <- dplyr::anti_join(dplyr::distinct(facts, institution_code, institution), dim,
                          by = c("institution_code", "institution"))
  expect(nrow(bad) == 0, paste("names differ from dim:", paste(unique(bad$institution), collapse = "; ")))
})

test_that("dim codes = TCSI Table A/B + CMU 4374 + placeholders", {
  skip("until Task 12: CMU and placeholder rows not in dim_institution yet")
  in_root(source("R/utils/utils_reference.R", local = TRUE))
  expect_setequal(dim$institution_code,
                  c(read_tcsi_providers()$institution_code, institution_placeholders$institution_code))
})
