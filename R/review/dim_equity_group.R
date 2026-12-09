# dim_equity_group: equity groups used in the outcome and completion rates (Section 16).
# One row per published label. Each group has several definition editions (SEIFA / ASGS 2011, 2016, 2021;
# by postcode or by SA1) that overlap in transition years, so the label is the key and
# broad_equity_group rolls editions up. Use one edition per year: do not add editions together.
source("R/review/utils_dim.R")

labels <- c(
  "All domestic students", "First Nations", "Students with a disability",
  paste0("First Address Low SES by SA1 (", c(2011, 2016, 2021), " SEIFA)"),
  paste0("First Address ", rep(c("Regional", "Remote", "Regional/Remote"), each = 3), " (", c(2011, 2016, 2021), " ASGS)"),
  paste0("First Address ", c("Regional", "Remote", "Regional/Remote"), " by SA1 (2021 ASGS)")
)

dim_equity_group <- tibble::tibble(equity_group = labels) |>
  dplyr::mutate(
    broad_equity_group = dplyr::case_when(
      grepl("Low SES", equity_group)         ~ "Low SES",
      grepl("Regional/Remote", equity_group) ~ "Regional/Remote",
      grepl("Regional", equity_group)        ~ "Regional",
      grepl("Remote", equity_group)          ~ "Remote",
      equity_group == "Students with a disability" ~ "Disability",
      TRUE                                   ~ equity_group
    ),
    edition = sub("^.*\\((\\d{4} (SEIFA|ASGS))\\)$", "\\1", equity_group),
    edition = dplyr::if_else(edition == equity_group, NA_character_, edition),
    area = dplyr::case_when(grepl("by SA1", equity_group) ~ "SA1", !is.na(edition) ~ "postcode"),
    definition = dplyr::case_when(
      broad_equity_group == "Low SES" ~ paste0("Home address (first address) in the bottom 25% of SA1 areas on the ", edition, " index."),
      !is.na(edition) ~ paste0(broad_equity_group, " area of home (first address), by ", area, ", ", edition, " remoteness areas."),
      equity_group == "First Nations" ~ "Aboriginal and/or Torres Strait Islander students.",
      equity_group == "Students with a disability" ~ "Students who report a disability.",
      equity_group == "All domestic students" ~ "All domestic students (reference group for the ratios)."
    ),
    is_latest_edition = is.na(edition) | grepl("2021", edition)
  ) |>
  dplyr::select(equity_group, broad_equity_group, definition, is_latest_edition)

stopifnot(!anyDuplicated(dim_equity_group$equity_group))
check_dim_coverage(dim_equity_group$equity_group, list(
  "fct_student_outcome_rate.csv"    = "equity_group",
  "fct_student_completion_rate.csv" = "equity_group"
))

readr::write_csv(dim_equity_group, "data/dim_equity_group.csv")
