source("R/utils/utils_text.R")

# ---- Institutions ----

# TCSI master list: HEP Table A/B, plus retired CMU 4374.
read_tcsi_providers <- function(path = "data-raw/source/tcsi-provider-codes.xlsx") {
  read_sheet <- function(sheet) {
    d <- readxl::read_excel(path, sheet = sheet, col_types = "text")
    names(d) <- squish(names(d))
    d
  }
  active <- read_sheet("Active codes") |>
    dplyr::filter(`Provider Type` == "HEP", `HEP Type` %in% c("Table A", "Table B"))
  cmu <- read_sheet("Retired codes") |>
    dplyr::filter(`Provider Type` == "HEP", `Provider Code` == "4374")
  if (anyDuplicated(active$`Provider Code`)) stop("TCSI: duplicated provider codes in Active codes", call. = FALSE)
  if (nrow(cmu) != 1) stop("TCSI: expected one Retired codes row for 4374 (Carnegie Mellon)", call. = FALSE)

  excel_date <- function(x) as.Date(as.numeric(x), origin = "1899-12-30")

  # Active codes has no "Effective To Date" column, so active_to is NA there.
  dplyr::bind_rows(active, cmu) |>
    dplyr::transmute(
      institution_code = `Provider Code`,
      institution      = squish(`Trading Name`),
      legal_name       = squish(`Legal Name`),
      abbreviation     = `Abbr.`,
      provider_table   = sub("^Table ", "", `HEP Type`),
      state            = State,
      active_from      = excel_date(`Effective From Date`),
      active_to        = excel_date(`Effective To Date`)
    )
}

# Non-University HEP rows (pivots and section tables): one code per state. Not TCSI codes.
institution_placeholders <- tibble::tribble(
  ~institution_code, ~state, ~institution,                                          ~short_name,
  "NUHEP_ACT",       "ACT",  "Non-University Higher Education Providers (ACT)",     "NUHEPs ACT",
  "NUHEP_MUL",       "MUL",  "Non-University Higher Education Providers (MUL)",     "NUHEPs MUL",
  "NUHEP_NSW",       "NSW",  "Non-University Higher Education Providers (NSW)",     "NUHEPs NSW",
  "NUHEP_QLD",       "QLD",  "Non-University Higher Education Providers (QLD)",     "NUHEPs QLD",
  "NUHEP_SA",        "SA",   "Non-University Higher Education Providers (SA)",      "NUHEPs SA",
  "NUHEP_TAS",       "TAS",  "Non-University Higher Education Providers (TAS)",     "NUHEPs TAS",
  "NUHEP_VIC",       "VIC",  "Non-University Higher Education Providers (VIC)",     "NUHEPs VIC",
  "NUHEP_WA",        "WA",   "Non-University Higher Education Providers (WA)",      "NUHEPs WA"
)

# Add institution_code and institution (TCSI trading name).
add_institution_code <- function(df, name_col = "institution_raw", code_col = NULL, state_col = NULL) {
  # Old names not in TCSI
  aliases <- tibble::tribble(
    ~name,                                   ~institution_code,
    "Avondale College of Higher Education",  "2252",
    "Avondale University College",           "2252",
    "Central Queensland University",         "2200",
    "Curtin University of Technology",       "2236",
    "MCD University of Divinity",            "4331",
    "The University of New South Wales",     "3013",
    "Torrens University Australia Limited",  "4449",
    "University of Ballarat",                "2154",
    "University of New England",             "3039",
    "University of Newcastle",               "3014",
    "University of Sydney",                  "3040",
    "University of Technology, Sydney",      "3016",
    "University of Western Sydney",          "3004"
  )
  # Pivot state -> state code
  state_codes <- c(
    "Australian Capital Territory" = "ACT", "Multi-State" = "MUL", "New South Wales" = "NSW",
    "Northern Territory" = "NT", "Queensland" = "QLD", "South Australia" = "SA",
    "Tasmania" = "TAS", "Victoria" = "VIC", "Western Australia" = "WA"
  )
  stop_if <- function(x, msg) if (length(x)) stop(msg, paste(x, collapse = "; "), call. = FALSE)

  tcsi <- read_tcsi_providers()
  raw  <- split_institution_code(df[[name_col]])
  name <- raw$institution

  # 1. Code printed in name "(3035)", else code column
  code <- raw$institution_code
  if (!is.null(code_col)) code <- dplyr::coalesce(code, df[[code_col]])

  # Name -> code: names seen with a code, TCSI names, aliases
  lookup <- dplyr::bind_rows(
    tibble::tibble(name, institution_code = code)[!is.na(code), ],
    dplyr::select(tcsi, name = institution, institution_code),
    dplyr::select(tcsi, name = legal_name, institution_code),
    aliases
  ) |>
    dplyr::distinct()
  stop_if(unique(lookup$name[duplicated(lookup$name)]), "Name maps to more than one code: ")

  # 2. NUHEP rows (old NSW/SA labels too): code from state
  nuhep <- is.na(code) & grepl("Non-University Higher Education Providers", name, fixed = TRUE)
  if (any(nuhep)) {
    if (is.null(state_col)) stop("NUHEP rows need `state_col`", call. = FALSE)
    state <- df[[state_col]][nuhep]
    stop_if(setdiff(state, names(state_codes)), "Unknown state: ")
    code[nuhep] <- paste0("NUHEP_", state_codes[state])
  }

  # 3. Rest: by name
  code <- dplyr::coalesce(code, lookup$institution_code[match(name, lookup$name)])
  stop_if(unique(name[is.na(code)]), "No institution code for: ")

  # Name from code: TCSI trading name or placeholder name
  names_by_code <- dplyr::bind_rows(tcsi, institution_placeholders) |>
    dplyr::select(institution_code, institution)
  stop_if(setdiff(code, names_by_code$institution_code), "Codes not in TCSI: ")

  if (name_col != "institution") df[[name_col]] <- NULL
  df$institution_code <- code
  df$institution <- names_by_code$institution[match(code, names_by_code$institution_code)]
  df
}

# ---- Surrogate key ----

# Fact surrogate key `id`: md5 of the grain columns, added as the first column. NA hashes as "<NA>".
add_id <- function(df, grain) {
  vals <- lapply(df[grain], function(x) ifelse(is.na(x), "<NA>", as.character(x)))
  dplyr::mutate(df, id = as.character(openssl::md5(do.call(paste, c(vals, sep = "|")))), .before = 1)
}

# ---- Field of education ----

# Pre-2021 spellings -> dim_field_of_education names.
field_of_education_spellings <- c(
  "Agriculture Environmental and Related Studies" = "Agriculture, Environmental and Related Studies",
  "Food Hospitality and Personal Services"        = "Food, Hospitality and Personal Services",
  "Mixed Field Programs"                          = "Mixed Field Programmes",
  "Non-Award course"                              = "Non-award course",
  "Not provided"                                  = "Not Provided"
)

fix_field_of_education <- function(x) dplyr::coalesce(unname(field_of_education_spellings[x]), x)

# ---- Staff org units ----

# Staff sheet label -> broad / detailed org unit. "Academic OUs" = parent total.
org_unit_labels <- tibble::tribble(
  ~label,                                                                 ~broad_org_unit,                       ~detailed_org_unit,
  "Academic OUs",                                                         "Academic Organisational Units",       NA,
  "Natural and Physical Sciences",                                        "Academic Organisational Units",       "Natural and Physical Sciences",
  "Information Technology",                                               "Academic Organisational Units",       "Information Technology",
  "Engineering and Related Technologies",                                 "Academic Organisational Units",       "Engineering and Related Technologies",
  "Architecture and Building",                                            "Academic Organisational Units",       "Architecture and Building",
  "Agriculture, Environmental and Related Studies",                       "Academic Organisational Units",       "Agriculture, Environmental and Related Studies",
  "Health",                                                               "Academic Organisational Units",       "Health",
  "Education",                                                            "Academic Organisational Units",       "Education",
  "Management and Commerce",                                              "Academic Organisational Units",       "Management and Commerce",
  "Society and Culture",                                                  "Academic Organisational Units",       "Society and Culture",
  "Creative Arts",                                                        "Academic Organisational Units",       "Creative Arts",
  "Mixed Field Programmes",                                               "Academic Organisational Units",       "Mixed Field Programmes",
  "No info. On AOU Group",                                                "Academic Organisational Units",       "No info on AOU Group",
  "Staff with \"Research Only\" or \"Other\" function in AOU",            "Academic Organisational Units",       "Research Only or Other function",
  "Academic Support OUs",                                                 "Non-Academic Organisational Units",   "Academic Support",
  "Student Services OUs",                                                 "Non-Academic Organisational Units",   "Student Services",
  "Public Services OUs",                                                  "Non-Academic Organisational Units",   "Public Services",
  "General Institution Services and Institution Overhead Services OUs",   "Non-Academic Organisational Units",   "General Institution Services and Institution Overhead Services",
  "CRC (Cooperative Research Centres)",                                   "CRC (Cooperative Research Centres)",  "Cooperative Research Centres"
)

# ---- Research income ----

# HERDC subcategories. subcategory_name = source "Sub-Category" label, exact.
research_income_subcategory <- tibble::tribble(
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
