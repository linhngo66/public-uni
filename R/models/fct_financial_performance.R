# fct_financial_performance: income statement line items (leaves) by sector.
# Source: Finance <year>.xlsx, Table 1 (each HEP) and Table 2 (dual-sector HEPs: HED and VET).
source("R/utils/utils_financial.R")
source("R/utils/utils_reference.R")

# ==== BRONZE: read tables ====
bronze_all  <- read_financial_table(1)
bronze_dual <- read_financial_table(2)

# ==== SILVER: map labels and institutions ====
leaves <- function(bronze) {
  map_financial_labels(bronze, "Income statement") |>
    dplyr::filter(!is.na(financial_item_code)) |>
    add_institution_code(name_col = "institution_raw")
}

silver_dual <- leaves(bronze_dual) |>
  dplyr::select(institution_code, institution, year, financial_item_code, sector, value) |>
  tidyr::pivot_wider(names_from = sector, values_from = value) |>
  dplyr::mutate(VET = dplyr::coalesce(VET, `Total Institution` - HED)) |>
  dplyr::select(institution_code, institution, year, financial_item_code, `Higher education` = HED, VET) |>
  tidyr::pivot_longer(c(`Higher education`, VET), names_to = "sector", values_to = "value")

silver_all <- leaves(bronze_all) |>
  dplyr::anti_join(dplyr::distinct(silver_dual, institution_code, year), by = c("institution_code", "year")) |>
  dplyr::mutate(sector = "Higher education") |>
  dplyr::select(institution_code, institution, year, financial_item_code, sector, value)

# ==== GOLD ====
fct_financial_performance <- dplyr::bind_rows(silver_all, silver_dual) |>
  dplyr::left_join(dplyr::select(financial_items, financial_item_code, financial_item, level_1, sort_order), by = "financial_item_code") |>
  dplyr::transmute(institution_code, institution, year, sector, financial_item_code, financial_item,
                   amount_aud = dplyr::if_else(level_1 == "Expense", -value, value) * 1000, sort_order) |>
  dplyr::arrange(dplyr::desc(year), institution, sector, sort_order) |>
  dplyr::select(-sort_order)

grain <- c("institution_code", "year", "sector", "financial_item_code")
fct_financial_performance <- add_id(fct_financial_performance, grain)

readr::write_csv(fct_financial_performance, "data/fct_financial_performance.csv", na = "")
