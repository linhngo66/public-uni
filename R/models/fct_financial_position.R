# fct_financial_position: balance sheet line items (leaves) at year end.
# Grain: institution x year x financial_item_code.
# Source: Finance <year>.xlsx, Table 3. Borrowings and current provisions are split into the
#   published "of which" line and a derived remainder (parent - "of which").
source("R/utils/utils_financial.R")
source("R/utils/utils_reference.R")

# ==== BRONZE: read table ====
bronze <- read_financial_table(3)

# ==== SILVER: map labels, derive remainder leaves ====
mapped <- map_financial_labels(bronze, "Balance sheet")

remainders <- tibble::tribble(
  ~parent,                  ~published_code,                ~financial_item_code,
  "Current Borrowings",     "LIA_CUR_BORROWINGS_INTEREST",  "LIA_CUR_BORROWINGS_OTHER",
  "Non-Current Borrowings", "LIA_NC_BORROWINGS_INTEREST",   "LIA_NC_BORROWINGS_OTHER",
  "Current Provisions",     "LIA_CUR_PROVISIONS_OVER_12M",  "LIA_CUR_PROVISIONS_WITHIN_12M"
)

derived <- mapped |>
  dplyr::filter(label %in% remainders$parent) |>
  dplyr::select(year, institution_raw, parent = label, parent_value = value) |>
  dplyr::inner_join(remainders, by = "parent") |>
  dplyr::inner_join(dplyr::select(mapped, year, institution_raw, published_code = financial_item_code, value),
                    by = c("year", "institution_raw", "published_code")) |>
  dplyr::transmute(year, institution_raw, financial_item_code, value = parent_value - value)
if (nrow(derived) != 3 * nrow(dplyr::distinct(mapped, year, institution_raw))) {
  stop("Balance sheet: a borrowings or provisions line is missing", call. = FALSE)
}

silver <- mapped |>
  dplyr::filter(!is.na(financial_item_code)) |>
  dplyr::select(year, institution_raw, financial_item_code, value) |>
  dplyr::bind_rows(derived) |>
  add_institution_code(name_col = "institution_raw")

# ==== GOLD ====
fct_financial_position <- silver |>
  dplyr::left_join(dplyr::select(financial_items, financial_item_code, financial_item, sort_order), by = "financial_item_code") |>
  dplyr::transmute(institution_code, institution, year, financial_item_code, financial_item, amount_aud = value * 1000, sort_order) |>
  dplyr::arrange(dplyr::desc(year), institution, sort_order) |>
  dplyr::select(-sort_order)

grain <- c("institution_code", "year", "financial_item_code")
fct_financial_position <- add_id(fct_financial_position, grain)

readr::write_csv(fct_financial_position, "data/fct_financial_position.csv", na = "")
