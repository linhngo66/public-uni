# dim_institution: one row per university, plus one placeholder row per state for
#   the pivot tables' "Non-University HEPs" groups.
# Grain: institution_code.
# Source: TCSI provider codes, Active codes HEP Table A/B + retired CMU 4374 (data-raw/source/tcsi-provider-codes.xlsx);
#   is_dual_sector from the latest Finance workbook, Table 2.

source("R/utils/utils_excel.R")
source("R/utils/utils_reference.R")
source("R/utils/utils_financial.R")

# ==== BRONZE: TCSI, RBG attributes, dual-sector HEPs ====
bronze_tcsi <- read_tcsi_providers()
bronze_rbg  <- read_hep_table("data-raw/source/rbg.xlsx", "Table 2")
bronze_dual <- read_financial_sheet(utils::tail(financial_files(), 1), 2)

# ==== SILVER: attributes ====
rbg_attributes <- bronze_rbg |>
  dplyr::distinct(institution_code = `HEP Code`, university_group = Cohort)

# Dual-sector HEPs in the latest Finance workbook.
dual_sector_codes <- bronze_dual |>
  dplyr::distinct(institution_raw) |>
  add_institution_code(name_col = "institution_raw") |>
  dplyr::pull(institution_code)

short_names <- tibble::tribble(
  ~institution_code, ~short_name,
  "1019",            "JCU",
  "1034",            "Murdoch",
  "1055",            "UWA",
  "1058",            "UOW",
  "2154",            "FedUni",
  "2177",            "Swinburne",
  "2200",            "CQUniversity",
  "2201",            "UniSQ",
  "2235",            "ECU",
  "2236",            "Curtin",
  "2241",            "UC",
  "2246",            "Batchelor",
  "2252",            "Avondale",
  "3001",            "CDU",
  "3003",            "Bond",
  "3004",            "WSU",
  "3005",            "CSU",
  "3006",            "ACU",
  "3007",            "VU",
  "3010",            "UoA",
  "3013",            "UNSW",
  "3014",            "UON",
  "3016",            "UTS",
  "3019",            "UQ",
  "3020",            "La Trobe",
  "3025",            "Macquarie",
  "3027",            "UniSA",
  "3029",            "Flinders",
  "3030",            "Deakin",
  "3032",            "Griffith",
  "3033",            "ANU",
  "3034",            "RMIT",
  "3035",            "Monash",
  "3036",            "UniMelb",
  "3038",            "SCU",
  "3039",            "UNE",
  "3040",            "USyd",
  "3042",            "QUT",
  "3043",            "UniSC",
  "3044",            "Notre Dame",
  "3045",            "UTAS",
  "4331",            "Divinity",
  "4374",            "CMU",
  "4449",            "Torrens",
  "6102",            "Adelaide Uni"
)

# ==== GOLD ====
placeholders <- institution_placeholders |>
  dplyr::mutate(provider_table = "Non-university", is_university = FALSE)

dim_institution <- bronze_tcsi |>
  dplyr::left_join(short_names, by = "institution_code", relationship = "one-to-one") |>
  dplyr::left_join(rbg_attributes, by = "institution_code", relationship = "one-to-one") |>
  dplyr::mutate(
    is_university = TRUE,
    is_active = ifelse(is.na(active_to), TRUE, FALSE)
  ) |>
  dplyr::bind_rows(placeholders) |>
  dplyr::mutate(is_dual_sector = institution_code %in% dual_sector_codes) |>
  dplyr::select(institution_code, institution, legal_name, abbreviation, short_name, state,
                provider_table, is_university, is_active, is_dual_sector, university_group, active_from, active_to) |>
  dplyr::arrange(institution_code)

readr::write_csv(dim_institution, "data/dim_institution.csv", na = "")
