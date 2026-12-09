# dim_institution: one row per university (institution_code = HEP provider code).
# Built from the codes in every fact table in data/, plus:
#   - state and university_group from the research block grant file (data-raw/source/rbg.xlsx)
#   - short_name and provider_table hard-coded below (please review)
source("R/review/utils_dim.R")

fact_files <- list.files("data", pattern = "^fct_.*\\.csv$", full.names = TRUE)

# Every (code, name, year) seen in the facts that carry institution_code.
seen <- purrr::map(fact_files, function(f) {
  header <- names(readr::read_csv(f, n_max = 0, show_col_types = FALSE))
  year_col <- intersect(c("year", "cohort_start_year"), header)[1]
  if (!"institution_code" %in% header || is.na(year_col)) return(NULL)
  readr::read_csv(f, col_select = dplyr::all_of(c("institution_code", "institution", year_col)),
                  col_types = readr::cols(.default = "c"), progress = FALSE) |>
    dplyr::rename(year = dplyr::all_of(year_col)) |>
    dplyr::distinct() |>
    dplyr::mutate(year = as.integer(year), source = basename(f))
}) |>
  purrr::list_rbind()

# Name: as printed in the latest student tables (fct_student_residency), else the latest name seen.
name_pick <- seen |>
  dplyr::mutate(priority = source == "fct_student_residency.csv") |>
  dplyr::arrange(dplyr::desc(priority), dplyr::desc(year)) |>
  dplyr::distinct(institution_code, .keep_all = TRUE) |>
  dplyr::select(institution_code, institution)

# active_from / active_to: first / last year the code appears in any fact table;
# empty when that is the first / last year of the data.
span <- seen |>
  dplyr::group_by(institution_code) |>
  dplyr::summarise(first_seen = min(year), last_seen = max(year), .groups = "drop") |>
  dplyr::mutate(active_from = dplyr::if_else(first_seen > min(seen$year), first_seen, NA_integer_),
                active_to   = dplyr::if_else(last_seen  < max(seen$year), last_seen,  NA_integer_))

# State and cohort (university group) from the research block grant file, Table 2.
# The source applies each university's current state and cohort to all years.
rbg_raw <- readxl::read_excel("data-raw/source/rbg.xlsx", sheet = "Table 2", col_names = FALSE,
                              col_types = "text", .name_repair = "unique_quiet")
rbg_header <- which(rbg_raw[[1]] %in% "HEP Code")
rbg_attributes <- rbg_raw[-seq_len(rbg_header), ] |>
  stats::setNames(unlist(rbg_raw[rbg_header, ])) |>
  dplyr::filter(grepl("^\\d{4}$", `HEP Code`)) |>
  dplyr::distinct(institution_code = `HEP Code`, state = State, university_group = Cohort)
stopifnot(!anyDuplicated(rbg_attributes$institution_code))

# Hard-coded attributes. provider_table: Table B universities; all others are Table A.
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

dim_institution <- name_pick |>
  dplyr::left_join(manual, by = "institution_code", relationship = "one-to-one") |>
  dplyr::left_join(rbg_attributes, by = "institution_code", relationship = "one-to-one") |>
  dplyr::left_join(span, by = "institution_code", relationship = "one-to-one") |>
  dplyr::select(institution_code, institution, short_name, state, provider_table, university_group,
                active_from, active_to) |>
  dplyr::arrange(institution_code)

stopifnot(!anyDuplicated(dim_institution$institution_code))
no_manual <- setdiff(dim_institution$institution_code, manual$institution_code)
if (length(no_manual)) warning("No short_name / provider_table for: ", paste(no_manual, collapse = ", "), call. = FALSE)

readr::write_csv(dim_institution, "data/dim_institution.csv", na = "")
