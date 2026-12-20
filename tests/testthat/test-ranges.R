# Value ranges. Perturbed pivots publish some -1 counts; research income has negative adjustments (no rule).
# fct_financial_metric: results, margins, growth and investment share can be negative (no rule).
ranges <- tibble::tribble(
  ~fact,                           ~column,                            ~min, ~max,
  "fct_financial_metric",          "total_revenue_aud",                 0,    Inf,
  "fct_financial_metric",          "total_expenses_aud",                0,    Inf,
  "fct_financial_metric",          "revenue_aus_gov_pct",               0,    100,
  "fct_financial_metric",          "revenue_cth_grants_pct",            0,    100,
  "fct_financial_metric",          "revenue_help_pct",                  0,    100,
  "fct_financial_metric",          "revenue_state_local_pct",           0,    100,
  "fct_financial_metric",          "revenue_international_pct",         0,    100,
  "fct_financial_metric",          "revenue_domestic_students_pct",     0,    100,
  "fct_financial_metric",          "revenue_philanthropy_pct",          0,    100,
  "fct_financial_metric",          "revenue_commercial_pct",            0,    100,
  "fct_financial_metric",          "revenue_concentration_hhi",         0,    1,
  "fct_financial_metric",          "employee_costs_revenue_pct",        0,    Inf,
  "fct_financial_metric",          "academic_costs_revenue_pct",        0,    Inf,
  "fct_financial_metric",          "non_academic_costs_revenue_pct",    0,    Inf,
  "fct_financial_metric",          "employee_costs_expenses_pct",       0,    100,
  "fct_financial_metric",          "academic_costs_expenses_pct",       0,    100,
  "fct_financial_metric",          "non_academic_costs_expenses_pct",   0,    100,
  "fct_financial_metric",          "scholarships_expenses_pct",         0,    100,
  "fct_financial_metric",          "current_ratio",                     0,    Inf,
  "fct_financial_metric",          "debt_ratio",                        0,    Inf,
  "fct_financial_metric",          "debt_service_ratio",                0,    Inf,
  "fct_financial_metric",          "revenue_per_eftsl_aud",             1,    Inf,
  "fct_financial_metric",          "expense_per_eftsl_aud",             1,    Inf,
  "fct_financial_metric",          "international_revenue_per_eftsl_aud", 1,  Inf,
  "fct_financial_metric",          "domestic_revenue_per_eftsl_aud",    1,    Inf,
  "fct_financial_metric",          "employee_cost_per_fte_aud",         1,    Inf,
  "fct_financial_metric",          "academic_cost_per_fte_aud",         1,    Inf,
  "fct_financial_metric",          "non_academic_cost_per_fte_aud",     1,    Inf,
  "fct_financial_metric",          "revenue_per_fte_aud",               1,    Inf,
  "fct_financial_metric",          "research_income_revenue_pct",       0,    100,
  "fct_financial_metric",          "block_grant_revenue_pct",           0,    100,
  "fct_financial_metric",          "research_income_per_fte_aud",       1,    Inf,
  "fct_financial_metric",          "international_research_subsidy_ratio", 0, Inf,
  "fct_award_course_completion",   "completions",                       0,    Inf,
  "fct_research_block_grant",      "amount_aud",                        0,    Inf,
  "fct_staff_fte",                 "staff_count",                      -1,    Inf,
  "fct_staff_fte",                 "staff_fte",                         0,    Inf,
  "fct_staff_fte_ou",              "staff_fte",                         0,    Inf,
  "fct_staff_fte_ou",              "staff_fte_casual",                  0,    Inf,
  "fct_student_completion_rate",   "pct_completed",                     0,    100,
  "fct_student_completion_rate",   "pct_never_returned",                0,    100,
  "fct_student_completion_rate",   "pct_reenrolled_dropped_out",        0,    100,
  "fct_student_completion_rate",   "pct_still_enrolled",                0,    100,
  "fct_student_enrolment",         "student_enrolment",                -1,    Inf,
  "fct_student_first_nations",     "student_enrolment_commencing",      0,    Inf,
  "fct_student_first_nations",     "student_enrolment",                 0,    Inf,
  "fct_student_first_nations",     "student_load_commencing",           0,    Inf,
  "fct_student_first_nations",     "student_load",                      0,    Inf,
  "fct_student_help_amount",       "charged_amount_aud",                0,    Inf,
  "fct_student_help_amount",       "upfront_amount_aud",                0,    Inf,
  "fct_student_help_amount",       "debt_amount_aud",                   0,    Inf,
  "fct_student_help_assistance",   "help_recipients",                   0,    Inf,
  "fct_student_help_assistance",   "student_load",                      0,    Inf,
  "fct_student_liability_status",  "student_load",                      0,    Inf,
  "fct_student_liability_status",  "student_enrolment",                 0,    Inf,
  "fct_student_load",              "student_load",                      0,    Inf,
  "fct_student_residency",         "student_enrolment_commencing",      0,    Inf,
  "fct_student_residency",         "student_enrolment",                 0,    Inf,
  "fct_student_staff_ratio",       "student_load_onshore",              0,    Inf,
  "fct_student_staff_ratio",       "staff_fte_academic",                0,    Inf,
  "fct_student_staff_ratio",       "staff_fte_professional",            0,    Inf,
  "fct_student_staff_ratio",       "student_staff_ratio_academic",      0,    Inf,
  "fct_student_staff_ratio",       "student_staff_ratio_professional",  0,    Inf
)

for (fact in unique(ranges$fact)) {
  df <- read_data(fact)
  for (r in which(ranges$fact == fact)) {
    col <- ranges$column[r]; lo <- ranges$min[r]; hi <- ranges$max[r]
    test_that(paste0(fact, ": ", col, " in [", lo, ", ", hi, "]"), {
      # Fail if the column was renamed or dropped, instead of passing with nothing checked.
      expect(col %in% names(df), paste(fact, "has no column", col))
      # Fail on any value below min or above max. NA (suppressed) cells are not compared.
      expect_no_rows(dplyr::filter(df, .data[[col]] < lo | .data[[col]] > hi),
                     paste0(fact, ": ", col, " outside [", lo, ", ", hi, "]"))
    })
  }
}

test_that("fct_student_outcome_rate: percent in [0, 100], ratio >= 0", {
  o <- read_data("fct_student_outcome_rate")
  # A new unit would skip both checks below
  expect_no_rows(dplyr::filter(o, !unit %in% c("percent", "ratio")), "fct_student_outcome_rate: unknown unit")
  expect_no_rows(dplyr::filter(o, unit == "percent", metric_value < 0 | metric_value > 100), "fct_student_outcome_rate: percent outside [0, 100]")
  # Ratios can exceed 1 (e.g. participation ratio up to ~237)
  expect_no_rows(dplyr::filter(o, unit == "ratio", metric_value < 0), "fct_student_outcome_rate: ratio < 0")
})
