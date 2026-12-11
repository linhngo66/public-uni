test_that("every org unit joins dim_org_unit", {
  fct <- read_data("fct_staff_fte_ou")
  expect_true(all(fct$detailed_org_unit %in% read_data("dim_org_unit")$detailed_org_unit))
})

test_that("academic subgroups add up to Academic OUs (to 2021 rounded to whole FTE, tol 3)", {
  off <- model_env("fct_staff_fte_ou")$silver |>
    dplyr::filter(broad_org_unit == "Academic Organisational Units") |>
    dplyr::mutate(part = ifelse(is.na(detailed_org_unit), "parent", "subgroups")) |>
    dplyr::group_by(institution_code, year, part) |>
    dplyr::summarise(staff_fte = sum(staff_fte), staff_fte_casual = sum(staff_fte_casual), .groups = "drop") |>
    tidyr::pivot_wider(names_from = part, values_from = c(staff_fte, staff_fte_casual)) |>
    dplyr::filter(abs(staff_fte_parent - staff_fte_subgroups) > 3 |
                    abs(staff_fte_casual_parent - staff_fte_casual_subgroups) > 3)
  expect_equal(nrow(off), 0)
})
