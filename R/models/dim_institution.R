# dim_institution: one row per university (institution_code = HEP provider code).
# Grain: institution_code.
# Source: codes, names and years seen in data/fct_*.csv (run the facts first),
#   state and university_group from rbg.xlsx, short_name and provider_table hard-coded.
source("R/utils/utils_excel.R")
source("R/utils/utils_dim.R")

# ==== BRONZE: codes in facts, RBG attributes ====
bronze_facts <- fact_column_values(c("institution_code", "institution", "year", "cohort_start_year")) |>
  dplyr::filter(!is.na(institution_code))
bronze_rbg <- read_hep_table("data-raw/source/rbg.xlsx", "Table 2")

# ==== SILVER: name, year span, attributes ====
seen <- bronze_facts |>
  dplyr::mutate(year = as.integer(dplyr::coalesce(year, cohort_start_year))) |>
  dplyr::distinct(institution_code, institution, year, source)

# Name: latest in fct_student_residency, else latest seen.
name_pick <- seen |>
  dplyr::mutate(priority = source == "fct_student_residency.csv") |>
  dplyr::arrange(dplyr::desc(priority), dplyr::desc(year)) |>
  dplyr::distinct(institution_code, .keep_all = TRUE) |>
  dplyr::select(institution_code, institution)

# First / last year in any fact; empty when it is the first / last data year.
span <- seen |>
  dplyr::group_by(institution_code) |>
  dplyr::summarise(first_seen = min(year), last_seen = max(year), .groups = "drop") |>
  dplyr::mutate(active_from = dplyr::if_else(first_seen > min(seen$year), first_seen, NA_integer_),
                active_to   = dplyr::if_else(last_seen  < max(seen$year), last_seen,  NA_integer_))

# RBG applies each university's current state and cohort to all years.
rbg_attributes <- bronze_rbg |>
  dplyr::distinct(institution_code = `HEP Code`, state = State, university_group = Cohort)

# provider_table: Table B universities; all others Table A.
manual <- tibble::tribble(
  ~institution_code, ~short_name,     ~provider_table,
  "1019",            "JCU",            "A",
  "1034",            "Murdoch",        "A",
  "1055",            "UWA",            "A",
  "1058",            "UOW",            "A",
  "2154",            "FedUni",         "A",
  "2177",            "Swinburne",      "A",
  "2200",            "CQUniversity",   "A",
  "2201",            "UniSQ",          "A",
  "2235",            "ECU",            "A",
  "2236",            "Curtin",         "A",
  "2241",            "UC",             "A",
  "2246",            "Batchelor",      "A",
  "2252",            "Avondale",       "B",
  "3001",            "CDU",            "A",
  "3003",            "Bond",           "B",
  "3004",            "WSU",            "A",
  "3005",            "CSU",            "A",
  "3006",            "ACU",            "A",
  "3007",            "VU",             "A",
  "3010",            "UoA",            "A",
  "3013",            "UNSW",           "A",
  "3014",            "UON",            "A",
  "3016",            "UTS",            "A",
  "3019",            "UQ",             "A",
  "3020",            "La Trobe",       "A",
  "3025",            "Macquarie",      "A",
  "3027",            "UniSA",          "A",
  "3029",            "Flinders",       "A",
  "3030",            "Deakin",         "A",
  "3032",            "Griffith",       "A",
  "3033",            "ANU",            "A",
  "3034",            "RMIT",           "A",
  "3035",            "Monash",         "A",
  "3036",            "UniMelb",        "A",
  "3038",            "SCU",            "A",
  "3039",            "UNE",            "A",
  "3040",            "USyd",           "A",
  "3042",            "QUT",            "A",
  "3043",            "UniSC",          "A",
  "3044",            "Notre Dame",     "B",
  "3045",            "UTAS",           "A",
  "4331",            "Divinity",       "B",
  "4449",            "Torrens",        "B",
  "6102",            "Adelaide Uni",   "A"
)

# ==== GOLD ====
dim_institution <- name_pick |>
  dplyr::left_join(manual, by = "institution_code", relationship = "one-to-one") |>
  dplyr::left_join(rbg_attributes, by = "institution_code", relationship = "one-to-one") |>
  dplyr::left_join(span, by = "institution_code", relationship = "one-to-one") |>
  dplyr::select(institution_code, institution, short_name, state, provider_table, university_group,
                active_from, active_to) |>
  dplyr::arrange(institution_code)

readr::write_csv(dim_institution, "data/dim_institution.csv", na = "")
