path <- "data-raw/source/rd-income.xlsx"

# ---- dim_research_income_category (hard-coded, HERDC categories) --------------
dim_research_income_category <- tibble::tribble(
  ~category_code, ~category_name,                              ~description,
  1L, "Australian competitive grant R&D income", "Income from competitive research grant schemes, e.g. ARC, NHMRC, MRFF.",
  2L, "Other public sector R&D income",          "Income from Australian government bodies that is not a competitive grant.",
  3L, "Industry and other R&D income",           "Income from businesses, not-for-profits, philanthropy and international sources.",
  4L, "CRC R&D income",                          "Income received through participation in Cooperative Research Centres."
)

# ---- dim_research_income_subcategory (hard-coded) -----------------------------
# subcategory_name matches the "Sub-Category" label in the source exactly.
dim_research_income_subcategory <- tibble::tribble(
  ~subcategory_code, ~category_code, ~subcategory_name, ~first_year, ~last_year, ~is_current, ~comparable_group,
  "C1_NHMRC",          1L, "Commonwealth National Health and Medical Research Council", 1992L, 2024L, TRUE,  "C1 NHMRC",
  "C1_ARC",            1L, "Commonwealth Australian Research Council",                  1992L, 2024L, TRUE,  "C1 ARC",
  "C1_RURAL",          1L, "Commonwealth Rural R&D",                                    1992L, 2024L, TRUE,  "C1 Rural R&D",
  "C1_CWLTH_OTHER",    1L, "Commonwealth other",                                        1992L, 2024L, TRUE,  "C1 Commonwealth other",
  "C1_OTHER_ACG",      1L, "Other Australian Competitive Grants",                       1992L, 2024L, TRUE,  "C1 Other competitive grants",
  "C1_STATE",          1L, "State/Territory Government",                                2010L, 2024L, TRUE,  "C1 State/Territory",
  "C1_MRFF",           1L, "Medical Research Future Fund",                              2017L, 2024L, TRUE,  "C1 MRFF",
  "C2_CWLTH_OWN",      2L, "Commonwealth (own purpose)",                                2017L, 2024L, TRUE,  "C2 Commonwealth",
  "C2_CWLTH_OTHER",    2L, "Commonwealth (other)",                                      2017L, 2024L, TRUE,  "C2 Commonwealth",
  "C2_CWLTH_GOV",      2L, "Commonwealth Government",                                   1992L, 2016L, FALSE, "C2 Commonwealth",
  "C2_STL_OWN",        2L, "State/Territory/Local (own purpose)",                       2017L, 2024L, TRUE,  "C2 State and local",
  "C2_STL_OTHER",      2L, "State/Territory/Local (other)",                             2017L, 2024L, TRUE,  "C2 State and local",
  "C2_STATE_GOV",      2L, "State Government",                                          1992L, 2016L, FALSE, "C2 State and local",
  "C2_LOCAL_GOV",      2L, "Local Government",                                          1992L, 2016L, FALSE, "C2 State and local",
  "C3_AU_FORPROFIT",   3L, "Australian for-profit organisations",                       2017L, 2024L, TRUE,  "C3 Category total",
  "C3_AU_NFP",         3L, "Australian not-for profit organisations",                   2017L, 2024L, TRUE,  "C3 Category total",
  "C3_AU_PHIL",        3L, "Australian philanthropy",                                   2017L, 2024L, TRUE,  "C3 Category total",
  "C3_INTL_FORPROFIT", 3L, "International for-profit organisations",                    2017L, 2024L, TRUE,  "C3 Category total",
  "C3_INTL_NFP",       3L, "International not-for profit organisations",                2017L, 2024L, TRUE,  "C3 Category total",
  "C3_INTL_PHIL",      3L, "International philanthropy",                                2017L, 2024L, TRUE,  "C3 Category total",
  "C3_INTL_GOV_OWN",   3L, "International government (own purpose)",                    2017L, 2024L, TRUE,  "C3 Category total",
  "C3_INTL_GOV_OTHER", 3L, "International government (other)",                          2017L, 2024L, TRUE,  "C3 Category total",
  "C3_AU_CONTRACTS",   3L, "Australian Contracts",                                      1992L, 2016L, FALSE, "C3 Category total",
  "C3_AU_GRANTS",      3L, "Australian Grants",                                         1992L, 2016L, FALSE, "C3 Category total",
  "C3_AU_DONATIONS",   3L, "Australian Donations Bequests and Foundations",             1992L, 2016L, FALSE, "C3 Category total",
  "C3_INTL_COMP",      3L, "International Competitive",                                 2007L, 2016L, FALSE, "C3 Category total",
  "C3_INTL_OTHER",     3L, "International other",                                       2007L, 2016L, FALSE, "C3 Category total",
  "C3_AU_HDR_FEES",    3L, "Australian Domestic HDR Fees",                              2011L, 2016L, FALSE, "C3 Category total",
  "C3_INTL_HDR_FEES",  3L, "International HDR fees",                                    2011L, 2016L, FALSE, "C3 Category total",
  "C3_INTL_UNCLASS",   3L, "International Unclassified",                                1992L, 2006L, FALSE, "C3 Category total",
  "C3_SYNDICATED",     3L, "Syndicated Research and Development",                       1995L, 2003L, FALSE, "C3 Category total",
  "C3_OTHER",          3L, "Other Category 3 Funding",                                  1992L, 1993L, FALSE, "C3 Category total",
  "C4_CRC_GOV",        4L, "CRC Australian Government Funding",                         2000L, 2024L, TRUE,  "C4 CRC Australian Government",
  "C4_CRC_PRIVATE",    4L, "CRC private industry income",                               2017L, 2024L, TRUE,  "C4 CRC other sources",
  "C4_CRC_OTHER",      4L, "CRC other income",                                          2017L, 2024L, TRUE,  "C4 CRC other sources",
  "C4_CRC_PARTNER",    4L, "CRC Partner Funding",                                       2000L, 2016L, FALSE, "C4 CRC other sources",
  "C4_CRC_NONPARTNER", 4L, "CRC Non-partner Funding",                                   2000L, 2016L, FALSE, "C4 CRC other sources"
)

# ---- fct_research_income ----------------
raw <- readxl::read_excel(path, sheet = "3. Accessible column format", col_names = FALSE,
                          col_types = "text", .name_repair = "unique_quiet")
header_row <- which(raw[[1]] %in% "HEP Code")

rd_income <- raw[-seq_len(header_row), ] |>
  stats::setNames(unlist(raw[header_row, ])) |>
  dplyr::filter(grepl("^\\d{4}$", `HEP Code`)) |>
  dplyr::transmute(
    institution_code = `HEP Code`,
    institution      = `Higher Education Provider`,
    year             = as.integer(Year),
    category_code    = as.integer(Category),
    subcategory_name = trimws(`Sub-Category`),
    amount_aud       = as.numeric(`Amount ($)`)
  )

fct_research_income <- rd_income |>
  dplyr::filter(!is.na(amount_aud)) |>
  dplyr::left_join(dplyr::select(dim_research_income_subcategory, category_code, subcategory_name, subcategory_code),
                   by = c("category_code", "subcategory_name"), relationship = "many-to-one") |>
  dplyr::select(institution_code, institution, year, category_code, subcategory_code, subcategory_name, amount_aud) |>
  dplyr::arrange(dplyr::desc(year), institution, subcategory_code)

readr::write_csv(fct_research_income, "data/fct_research_income.csv", na = "")
readr::write_csv(dim_research_income_category, "data/dim_research_income_category.csv", na = "")
readr::write_csv(dim_research_income_subcategory, "data/dim_research_income_subcategory.csv", na = "")
