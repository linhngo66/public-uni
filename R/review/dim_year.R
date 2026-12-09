# dim_year: calendar years covered by the warehouse (research income starts 1992; RBG runs to 2026).
dim_year <- tibble::tibble(year = 1992:2026)

readr::write_csv(dim_year, "data/dim_year.csv")
