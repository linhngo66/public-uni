# fct_financial_metric: financial health metrics, one column per metric.
# Grain: institution x year.
# Source: data/fct_financial_performance, _position, _cash_flow, fct_student_load, fct_staff_fte, fct_research_income,
# fct_research_block_grant (built first by run_all.R).
# A-F use the whole institution; G-H use Higher education amounts (student and staff data exclude VET).
# J uses HERDC research income and RBG RTP + RSP, not finance lines.
source("R/utils/utils_financial.R")
source("R/utils/utils_reference.R")

by <- c("institution_code", "year")
read_fact <- function(name) {
  readr::read_csv(file.path("data", paste0(name, ".csv")), col_types = readr::cols(institution_code = "c", .default = "?"),
                  progress = FALSE)
}
with_levels <- function(df) {
  dplyr::left_join(df, dplyr::select(financial_items, financial_item_code, level_1:level_3), by = "financial_item_code")
}

# ==== BRONZE: gold facts ====
performance <- with_levels(read_fact("fct_financial_performance"))
position    <- with_levels(read_fact("fct_financial_position"))
cash_flow   <- with_levels(read_fact("fct_financial_cash_flow"))
load        <- read_fact("fct_student_load")
staff       <- read_fact("fct_staff_fte")
herdc       <- read_fact("fct_research_income")
rbg         <- read_fact("fct_research_block_grant")

# ==== SILVER: amounts per institution-year ====
domestic_codes  <- c("REV_CGS", "REV_HECS_HELP", "REV_FEE_HELP", "REV_UPFRONT_CONTRIBUTIONS", "REV_FEE_DOMESTIC_PG",
                     "REV_FEE_DOMESTIC_UG", "REV_FEE_DOMESTIC_NON_AWARD", "REV_FEE_DOMESTIC_OTHER")

# Expenses are stored negative; costs here are positive.
income_amounts <- function(df) {
  dplyr::summarise(df,
    revenue          = sum(amount_aud[level_1 == "Revenue"]),
    expense          = -sum(amount_aud[level_1 == "Expense"]),
    aus_gov          = sum(amount_aud[level_2 == "Australian Government Financial Assistance"]),
    cth_grants       = sum(amount_aud[level_3 == "Australian Government Grants"]),
    help             = sum(amount_aud[level_3 == "HELP Australian Government Payments"]),
    state_local      = sum(amount_aud[level_2 == "State and Local Government Financial Assistance"]),
    international    = sum(amount_aud[financial_item_code == "REV_FEE_OVERSEAS"]),
    domestic         = sum(amount_aud[financial_item_code %in% domestic_codes]),
    investment       = sum(amount_aud[financial_item_code == "REV_INVESTMENT"]),
    philanthropy     = sum(amount_aud[financial_item_code == "REV_DONATIONS"]),
    commercial       = sum(amount_aud[financial_item_code %in% c("REV_CONSULTANCY", "REV_ROYALTIES")]),
    employee         = -sum(amount_aud[level_2 == "Employee Benefits and On-Costs"]),
    academic         = -sum(amount_aud[level_3 == "Academic Employee Benefits"]),
    non_academic     = -sum(amount_aud[level_3 == "Non-Academic Employee Benefits"]),
    scholarships     = -sum(amount_aud[financial_item_code == "EXP_SCHOLARSHIPS"]),
    .by = dplyr::all_of(by)
  )
}
income <- income_amounts(performance)
income_he <- income_amounts(dplyr::filter(performance, sector == "Higher education"))

# HHI over level_2 revenue groups; negative groups count as 0.
hhi <- performance |>
  dplyr::filter(level_1 == "Revenue") |>
  dplyr::summarise(amount = max(sum(amount_aud), 0), .by = c(dplyr::all_of(by), level_2)) |>
  dplyr::summarise(revenue_concentration_hhi = sum((amount / sum(amount))^2), .by = dplyr::all_of(by))

balance <- dplyr::summarise(position,
  current_assets      = sum(amount_aud[level_2 == "Current Assets"]),
  current_liabilities = sum(amount_aud[level_2 == "Current Liabilities"]),
  assets              = sum(amount_aud[level_1 == "Assets"]),
  liabilities         = sum(amount_aud[level_1 == "Liabilities"]),
  .by = dplyr::all_of(by)
)

# Cash outflows are stored negative.
cash <- dplyr::summarise(cash_flow,
  operating_cash = sum(amount_aud[level_1 == "Operating Activities"]),
  ppe_payments   = -sum(amount_aud[financial_item_code == "CF_INV_PPE"]),
  debt_service   = -sum(amount_aud[financial_item_code %in% c("CF_OP_INTEREST_PAID", "CF_FIN_BORROWINGS_REPAID", "CF_FIN_LEASES_REPAID")]),
  .by = dplyr::all_of(by)
)

students <- dplyr::summarise(load,
  eftsl          = sum(student_load),
  eftsl_overseas = sum(student_load[broad_liability_status == "Overseas students"]),
  eftsl_domestic = sum(student_load[broad_liability_status != "Overseas students"]),
  .by = dplyr::all_of(by)
)

# Academic = not professional, to match the finance split by classification.
fte <- dplyr::summarise(staff,
  fte              = sum(staff_fte),
  fte_academic     = sum(staff_fte[!is_professional_staff]),
  fte_non_academic = sum(staff_fte[is_professional_staff]),
  fte_research     = sum(staff_fte[staff_function %in% c("Research only function", "Teaching and research function")]),
  .by = dplyr::all_of(by)
)

research <- dplyr::summarise(herdc, research_income = sum(amount_aud), .by = dplyr::all_of(by))
block_grant <- dplyr::summarise(dplyr::filter(rbg, program_code %in% c("RTP", "RSP")), block_grant = sum(amount_aud),
                                .by = dplyr::all_of(by))

# ==== GOLD ====
pct   <- function(n, d) dplyr::if_else(d > 0, round(100 * n / d, 2), NA_real_)
ratio <- function(n, d) dplyr::if_else(d > 0, round(n / d, 4), NA_real_)
per   <- function(n, d) dplyr::if_else(d > 0, round(n / d), NA_real_)

fct_financial_metric <- income |>
  dplyr::left_join(dplyr::rename_with(income_he, \(x) paste0(x, "_he"), -dplyr::all_of(by)), by = by) |>
  dplyr::left_join(hhi, by = by) |>
  dplyr::left_join(balance, by = by) |>
  dplyr::left_join(cash, by = by) |>
  dplyr::left_join(students, by = by) |>
  dplyr::left_join(fte, by = by) |>
  dplyr::left_join(research, by = by) |>
  dplyr::left_join(block_grant, by = by) |>
  dplyr::arrange(institution_code, year) |>
  dplyr::mutate(
    prior_revenue = dplyr::if_else(dplyr::lag(year) == year - 1L, dplyr::lag(revenue), NA_real_),
    prior_expense = dplyr::if_else(dplyr::lag(year) == year - 1L, dplyr::lag(expense), NA_real_),
    .by = institution_code
  ) |>
  dplyr::transmute(
    institution_code, year,
    # A. Size and growth
    total_revenue_aud  = revenue,
    total_expenses_aud = expense,
    revenue_growth_pct = pct(revenue - prior_revenue, prior_revenue),
    expense_growth_pct = pct(expense - prior_expense, prior_expense),
    # B. Profitability
    operating_result_aud  = revenue - expense,
    operating_margin_pct  = pct(revenue - expense, revenue),
    # C. Revenue mix
    revenue_aus_gov_pct           = pct(aus_gov, revenue),
    revenue_cth_grants_pct        = pct(cth_grants, revenue),
    revenue_help_pct              = pct(help, revenue),
    revenue_state_local_pct       = pct(state_local, revenue),
    revenue_international_pct     = pct(international, revenue),
    revenue_domestic_students_pct = pct(domestic, revenue),
    revenue_investment_pct        = pct(investment, revenue),
    revenue_philanthropy_pct      = pct(philanthropy, revenue),
    revenue_commercial_pct        = pct(commercial, revenue),
    revenue_concentration_hhi     = round(revenue_concentration_hhi, 4),
    # D. Cost structure
    employee_costs_revenue_pct      = pct(employee, revenue),
    academic_costs_revenue_pct      = pct(academic, revenue),
    non_academic_costs_revenue_pct  = pct(non_academic, revenue),
    employee_costs_expenses_pct     = pct(employee, expense),
    academic_costs_expenses_pct     = pct(academic, expense),
    non_academic_costs_expenses_pct = pct(non_academic, expense),
    scholarships_expenses_pct       = pct(scholarships, expense),
    # E. Liquidity and solvency
    current_ratio = ratio(current_assets, current_liabilities),
    debt_ratio    = ratio(liabilities, assets),
    # F. Cash flow
    operating_cash_margin_pct = pct(operating_cash, revenue),
    free_cash_flow_aud        = operating_cash - ppe_payments,
    debt_service_ratio        = ratio(debt_service, operating_cash),
    # G. Per student (Higher education)
    revenue_per_eftsl_aud               = per(revenue_he, eftsl),
    expense_per_eftsl_aud               = per(expense_he, eftsl),
    international_revenue_per_eftsl_aud = per(international_he, eftsl_overseas),
    domestic_revenue_per_eftsl_aud      = per(domestic_he, eftsl_domestic),
    # H. Per staff FTE (Higher education)
    employee_cost_per_fte_aud     = per(employee_he, fte),
    academic_cost_per_fte_aud     = per(academic_he, fte_academic),
    non_academic_cost_per_fte_aud = per(non_academic_he, fte_non_academic),
    revenue_per_fte_aud           = per(revenue_he, fte),
    # J. Finance + research
    research_income_revenue_pct          = pct(research_income, revenue),
    block_grant_revenue_pct              = pct(block_grant, revenue),
    research_income_per_fte_aud          = per(research_income, fte_research),
    international_research_subsidy_ratio = ratio(international_he, research_income)
  ) |>
  dplyr::left_join(dplyr::distinct(performance, institution_code, year, institution), by = by) |>
  dplyr::relocate(institution, .after = institution_code) |>
  dplyr::arrange(dplyr::desc(year), institution)

grain <- c("institution_code", "year")
fct_financial_metric <- add_id(fct_financial_metric, grain)

readr::write_csv(fct_financial_metric, "data/fct_financial_metric.csv", na = "")
