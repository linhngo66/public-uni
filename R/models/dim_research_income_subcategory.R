# dim_research_income_subcategory: HERDC research income subcategories.
# Grain: subcategory_code.
# Source: hard-coded research_income_subcategory (utils_reference.R), shared with fct_research_income.
source("R/utils/utils_reference.R")

# ==== GOLD ====
dim_research_income_subcategory <- research_income_subcategory

readr::write_csv(dim_research_income_subcategory, "data/dim_research_income_subcategory.csv", na = "")
