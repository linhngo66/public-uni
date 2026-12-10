# dim_research_income_category: HERDC research income categories.
# Grain: category_code.
# Source: hard-coded.

# ==== GOLD ====
dim_research_income_category <- tibble::tribble(
  ~category_code, ~category_name,                              ~description,
  1L, "Australian competitive grant R&D income", "Income from competitive research grant schemes, e.g. ARC, NHMRC, MRFF.",
  2L, "Other public sector R&D income",          "Income from Australian government bodies that is not a competitive grant.",
  3L, "Industry and other R&D income",           "Income from businesses, not-for-profits, philanthropy and international sources.",
  4L, "CRC R&D income",                          "Income received through participation in Cooperative Research Centres."
)

readr::write_csv(dim_research_income_category, "data/dim_research_income_category.csv", na = "")
