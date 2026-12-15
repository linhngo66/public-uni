# fct_research_block_grant: Research Block Grant (RBG) allocations.
# Grain: institution x year x program.
# Source: rbg.xlsx, sheet "Table 2".
source("R/utils/utils_excel.R")
source("R/utils/utils_reference.R")

# ==== BRONZE: read sheet ====
bronze <- read_hep_table("data-raw/source/rbg.xlsx", "Table 2")

# ==== SILVER: types, check codes ====
silver <- bronze |>
  dplyr::transmute(
    institution_code = `HEP Code`,
    institution      = `HEP Name`,
    year             = as.integer(Year),
    program_code     = Program,
    amount_aud       = as.numeric(Amount)
  ) |>
  add_institution_code(name_col = "institution", code_col = "institution_code")

# ==== GOLD ====
fct_research_block_grant <- silver |>
  dplyr::select(institution_code, institution, year, program_code, amount_aud) |>
  dplyr::arrange(dplyr::desc(year), institution, program_code)

grain <- c("institution_code", "year", "program_code")
fct_research_block_grant <- add_id(fct_research_block_grant, grain)

readr::write_csv(fct_research_block_grant, "data/fct_research_block_grant.csv", na = "")
