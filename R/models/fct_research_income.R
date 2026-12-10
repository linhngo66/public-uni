# fct_research_income: HERDC research income.
# Grain: institution x year x subcategory.
# Source: rd-income.xlsx, sheet "3. Accessible column format" (1992-2024).
source("R/utils/utils_excel.R")
source("R/utils/utils_reference.R")

# ==== BRONZE: read sheet ====
bronze <- read_hep_table("data-raw/source/rd-income.xlsx", "3. Accessible column format")

# ==== SILVER: types, subcategory code, check codes ====
silver <- bronze |>
  dplyr::transmute(
    institution_code = `HEP Code`,
    institution      = `Higher Education Provider`,
    year             = as.integer(Year),
    category_code    = as.integer(Category),
    subcategory_name = trimws(`Sub-Category`),
    amount_aud       = as.numeric(`Amount ($)`)
  ) |>
  dplyr::filter(!is.na(amount_aud)) |>
  dplyr::left_join(dplyr::select(research_income_subcategory, category_code, subcategory_name, subcategory_code),
                   by = c("category_code", "subcategory_name"), relationship = "many-to-one") |>
  add_institution_code(name_col = "institution", code_col = "institution_code", name = "as_printed")

unknown <- unique(silver$subcategory_name[is.na(silver$subcategory_code)])
if (length(unknown)) stop("Unknown research income subcategories: ", paste(unknown, collapse = "; "))

# ==== GOLD ====
fct_research_income <- silver |>
  dplyr::select(institution_code, institution, year, category_code, subcategory_code, subcategory_name, amount_aud) |>
  dplyr::arrange(dplyr::desc(year), institution, subcategory_code)

readr::write_csv(fct_research_income, "data/fct_research_income.csv", na = "")
