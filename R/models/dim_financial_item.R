# dim_financial_item: financial statement line items (leaves only), with their statement hierarchy.
# Grain: financial_item_code.
# Source: hand-built from the Finance workbook labels (R/utils/utils_financial.R); sums checked in tests.
source("R/utils/utils_financial.R")

# ==== GOLD ====
dim_financial_item <- financial_items

readr::write_csv(dim_financial_item, "data/dim_financial_item.csv", na = "")
