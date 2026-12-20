# fct_financial_cash_flow: cash flow line items (leaves). Signed: inflows positive, outflows negative.
# Grain: institution x year x financial_item_code.
# Source: Finance <year>.xlsx, Table 5. Opening and closing cash are not stored (checked in tests).
source("R/utils/utils_financial.R")
source("R/utils/utils_reference.R")

# ==== BRONZE: read table ====
bronze <- read_financial_table(5)

# ==== SILVER: map labels and institutions ====
silver <- map_financial_labels(bronze, "Cash flow") |>
  dplyr::filter(!is.na(financial_item_code)) |>
  dplyr::select(year, institution_raw, financial_item_code, value) |>
  add_institution_code(name_col = "institution_raw")

# ==== GOLD ====
fct_financial_cash_flow <- silver |>
  dplyr::left_join(dplyr::select(financial_items, financial_item_code, financial_item, sort_order), by = "financial_item_code") |>
  dplyr::transmute(institution_code, institution, year, financial_item_code, financial_item, amount_aud = value * 1000, sort_order) |>
  dplyr::arrange(dplyr::desc(year), institution, sort_order) |>
  dplyr::select(-sort_order)

grain <- c("institution_code", "year", "financial_item_code")
fct_financial_cash_flow <- add_id(fct_financial_cash_flow, grain)

readr::write_csv(fct_financial_cash_flow, "data/fct_financial_cash_flow.csv", na = "")
