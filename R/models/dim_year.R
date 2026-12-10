# dim_year: calendar years in the warehouse.
# Grain: year.
# Source: hard-coded. Research income starts 1992; RBG runs to 2026.

# ==== GOLD ====
dim_year <- tibble::tibble(year = 1992:2026)

readr::write_csv(dim_year, "data/dim_year.csv")
