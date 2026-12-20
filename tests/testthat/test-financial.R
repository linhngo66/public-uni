# Financial statements: gold facts against the Finance workbooks. Helpers: helper-financial.R.
src      <- read_financial_source()
src_is   <- src_institutions(map_financial_labels(src[["1"]], "Income statement"))
src_dual <- src_institutions(map_financial_labels(src[["2"]], "Income statement")) |>
  dplyr::mutate(sector = dplyr::recode(sector, HED = "Higher education"))
src_bs   <- src_institutions(map_financial_labels(src[["3"]], "Balance sheet"))
src_eq   <- src_institutions(src[["4"]])
src_cf   <- src_institutions(map_financial_labels(src[["5"]], "Cash flow"))

perf <- read_financial_fact("fct_financial_performance") |>
  dplyr::mutate(published = dplyr::if_else(level_1 == "Expense", -amount_aud, amount_aud))
pos  <- read_financial_fact("fct_financial_position")
cf   <- read_financial_fact("fct_financial_cash_flow")

# ---- Subtotals and leaves ----
test_that("Table 1 rows = performance summed over sectors", {
  gold <- gold_rollup(perf, c("institution_code", "year"), "published")
  expect_no_rows(rollup_mismatches(src_is, gold, c("institution_code", "year")),
                 "Table 1 leaf/subtotal != fct_financial_performance roll-up")
})

test_that("Table 2 (dual sector) rows = performance by sector", {
  gold <- dplyr::bind_rows(perf, dplyr::mutate(perf, sector = "Total Institution")) |>
    gold_rollup(c("institution_code", "year", "sector"), "published")
  expect_no_rows(rollup_mismatches(src_dual, gold, c("institution_code", "year", "sector")),
                 "Table 2 leaf/subtotal != fct_financial_performance roll-up")
})

test_that("Table 3 rows = position roll-up", {
  gold <- gold_rollup(pos, c("institution_code", "year"))
  expect_no_rows(rollup_mismatches(src_bs, gold, c("institution_code", "year")),
                 "Table 3 leaf/subtotal != fct_financial_position roll-up")
})

test_that("Table 5 rows = cash flow roll-up", {
  gold <- gold_rollup(cf, c("institution_code", "year"))
  expect_no_rows(rollup_mismatches(src_cf, gold, c("institution_code", "year")),
                 "Table 5 leaf/subtotal != fct_financial_cash_flow roll-up")
})

# ---- Total columns ----
test_that("state, Table B and All Institutions columns = sum of their institutions", {
  bad <- purrr::map(c("1", "3", "4", "5"), function(t) {
    b <- src[[t]]
    cols <- dplyr::distinct(b, year, block, institution_raw) |>
      dplyr::mutate(
        total = is_total(institution_raw),
        is_all = grepl("^All Institutions", institution_raw),
        group = cumsum(dplyr::lag(total & !is_all, default = FALSE)),
        .by = c(year, block)
      )
    b <- dplyr::left_join(b, cols, by = c("year", "block", "institution_raw"))
    inst <- dplyr::filter(b, !total)
    by_group <- dplyr::summarise(inst, expected = sum(value), .by = c(year, block, row, group))
    by_all <- dplyr::summarise(inst, expected = sum(value), .by = c(year, block, row))
    dplyr::bind_rows(
      dplyr::filter(b, total, !is_all) |> dplyr::left_join(by_group, by = c("year", "block", "row", "group")),
      dplyr::filter(b, is_all) |> dplyr::left_join(by_all, by = c("year", "block", "row"))
    ) |>
      dplyr::mutate(expected = dplyr::coalesce(expected, 0), table = t) |>
      dplyr::filter(abs(value - expected) > 1) |>
      dplyr::select(table, year, institution_raw, is_all, label, value, expected)
  }) |>
    purrr::list_rbind()
  strict <- bad$is_all & bad$table %in% c("1", "3", "5")
  expect_no_rows(bad[strict, ], "All Institutions (Tables 1, 3, 5) != sum of institution columns")
  warn_rows(bad[!strict, ], "source: total column != sum of institution columns")
})

# ---- Results ----
test_that("income statement results = sum of performance", {
  results <- function(g, by) {
    dplyr::summarise(g, before_tax = sum(amount_aud[level_1 %in% c("Revenue", "Expense")]), net = sum(amount_aud), .by = dplyr::all_of(by))
  }
  by1 <- c("institution_code", "year")
  by2 <- c(by1, "sector")
  gold1 <- results(perf, by1)
  gold2 <- results(dplyr::bind_rows(perf, dplyr::mutate(perf, sector = "Total Institution")), by2)
  expect_no_rows(result_mismatches(src_is, "Operating Result Before Income Tax", dplyr::select(gold1, -net, gold = before_tax), by1),
                 "Table 1: result before tax != Revenue + Expense")
  expect_no_rows(result_mismatches(src_is, "Net Operating Result for the Year", dplyr::select(gold1, -before_tax, gold = net), by1),
                 "Table 1: net result != sum of performance")
  expect_no_rows(result_mismatches(src_dual, "Operating Result Before Income Tax", dplyr::select(gold2, -net, gold = before_tax), by2),
                 "Table 2: result before tax != Revenue + Expense")
  expect_no_rows(result_mismatches(src_dual, "Net Operating Result for the Year", dplyr::select(gold2, -before_tax, gold = net), by2),
                 "Table 2: net result != sum of performance")
})

test_that("balance sheet: assets - liabilities = equity = NET ASSETS", {
  by <- c("institution_code", "year")
  gold <- dplyr::summarise(pos,
                           net_assets = sum(amount_aud[level_1 == "Assets"]) - sum(amount_aud[level_1 == "Liabilities"]),
                           equity = sum(amount_aud[level_1 == "Equity"]), .by = dplyr::all_of(by))
  expect_no_rows(dplyr::filter(gold, abs(net_assets - equity) > 1), "assets - liabilities != equity")
  expect_no_rows(result_mismatches(src_bs, "NET ASSETS", dplyr::select(gold, dplyr::all_of(by), gold = net_assets), by),
                 "Table 3: NET ASSETS != assets - liabilities")
})

test_that("asset, liability and derived leaves are not negative", {
  expect_no_rows(dplyr::filter(pos, is_derived, amount_aud < 0), "derived leaf < 0")
  warn_rows(dplyr::filter(pos, level_1 %in% c("Assets", "Liabilities"), amount_aud < 0) |>
              dplyr::select(institution_code, institution, year, financial_item_code, amount_aud),
            "source: asset or liability leaf < 0")
})

test_that("cash flow: activities, opening and closing cash link up", {
  by <- c("institution_code", "year")
  label_value <- function(l) dplyr::filter(src_cf, label == l) |> dplyr::transmute(institution_code, year, value = value * 1000)
  net <- dplyr::summarise(cf, gold = sum(amount_aud[level_1 != "Exchange Rate Effects"]), fx = sum(amount_aud[level_1 == "Exchange Rate Effects"]), .by = dplyr::all_of(by))
  expect_no_rows(result_mismatches(src_cf, "Net Increase/(Decrease) in Cash and Cash Equivalents", dplyr::select(net, -fx), by),
                 "Table 5: net increase != operating + investing + financing")

  cash <- label_value("Net Increase/(Decrease) in Cash and Cash Equivalents") |>
    dplyr::rename(increase = value) |>
    dplyr::inner_join(dplyr::rename(label_value("Cash and Cash Equivalents at Beginning of Year"), opening = value), by = by) |>
    dplyr::inner_join(dplyr::rename(label_value("Cash and Cash Equivalents at End of Year"), closing = value), by = by) |>
    dplyr::left_join(dplyr::select(net, dplyr::all_of(by), fx), by = by)
  expect_no_rows(dplyr::filter(cash, abs(opening + increase + dplyr::coalesce(fx, 0) - closing) > 1),
                 "Table 5: opening + net increase + FX != closing")

  bs_cash <- dplyr::filter(pos, financial_item_code == "AST_CASH") |> dplyr::select(dplyr::all_of(by), bs_cash = amount_aud)
  warn_rows(dplyr::inner_join(cash, bs_cash, by = by) |> dplyr::filter(abs(closing - bs_cash) > rounding),
            "source: closing cash != balance sheet cash")
  prior <- dplyr::mutate(bs_cash, year = year + 1L)
  warn_rows(dplyr::inner_join(cash, prior, by = by) |> dplyr::filter(abs(opening - bs_cash) > rounding),
            "source: opening cash != prior year balance sheet cash")
})

test_that("equity sheet: closing equity and net result match the statements", {
  by <- c("institution_code", "year")
  eq <- dplyr::filter(src_eq, label == paste("Total Equity at end of", year)) |> dplyr::select(dplyr::all_of(by), equity = value)
  gold_equity <- dplyr::summarise(pos, gold = sum(amount_aud[level_1 == "Equity"]), .by = dplyr::all_of(by))
  expect_no_rows(dplyr::left_join(eq, gold_equity, by = by) |> dplyr::filter(is.na(gold) | abs(equity * 1000 - gold) > rounding),
                 "Table 4: closing equity != balance sheet equity")

  nr <- dplyr::filter(src_eq, label == paste("Net Operating Result for", year)) |> dplyr::select(dplyr::all_of(by), net = value)
  gold_net <- dplyr::summarise(perf, gold = sum(amount_aud), .by = dplyr::all_of(by))
  expect_no_rows(dplyr::left_join(nr, gold_net, by = by) |> dplyr::filter(is.na(gold) | abs(net * 1000 - gold) > rounding),
                 "Table 4: net result != income statement net result")
  expect_equal(nrow(eq), nrow(gold_equity))
})

# ---- Item years ----
test_that("items appear only from first_year (to last_year)", {
  bad <- dplyr::bind_rows(perf, pos, cf) |>
    dplyr::filter(year < first_year | (!is.na(last_year) & year > last_year)) |>
    dplyr::distinct(financial_item_code, year, first_year, last_year)
  expect_no_rows(bad, "item outside first_year/last_year")
})

# ---- Metrics ----
test_that("fct_financial_metric: revenue, expenses and margin match the performance fact", {
  m <- read_data("fct_financial_metric")
  calc <- dplyr::summarise(perf, revenue = sum(amount_aud[level_1 == "Revenue"]), expense = -sum(amount_aud[level_1 == "Expense"]),
                           .by = c(institution_code, year)) |>
    dplyr::mutate(margin = round(100 * (revenue - expense) / revenue, 2))
  expect_equal(nrow(m), nrow(calc))
  expect_no_rows(dplyr::inner_join(m, calc, by = c("institution_code", "year")) |>
                   dplyr::filter(abs(total_revenue_aud - revenue) > 1 | abs(total_expenses_aud - expense) > 1 |
                                   abs(operating_margin_pct - margin) > 0.01),
                 "fct_financial_metric != recomputed from fct_financial_performance")
})
