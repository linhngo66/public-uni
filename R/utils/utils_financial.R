source("R/utils/utils_text.R")
source("R/utils/utils_excel.R")

# ---- Source files ----

# Finance workbooks, named by year.
financial_files <- function(dir = "data-raw/source/financial") {
  paths <- list.files(dir, "\\.xlsx$", full.names = TRUE)
  years <- as.integer(sub("^.*(\\d{4})\\.xlsx$", "\\1", basename(paths)))
  if (anyNA(years) || anyDuplicated(years)) stop("Finance workbooks: expected one xlsx per year", call. = FALSE)
  stats::setNames(paths[order(years)], sort(years))
}

# Finance names that differ from dim_institution.
financial_institution_names <- c(
  "University of Adelaide"         = "The University of Adelaide",
  "Australian National University" = "The Australian National University",
  "Torrens University"             = "Torrens University Australia"
)

# Header cells that are not institutions: state subtotals and totals.
financial_total_headers <- c(
  "New South Wales", "Victoria", "Queensland", "Western Australia", "South Australia", "Tasmania",
  "Northern Territory", "Australian Capital Territory", "Other", "Table B", "Table B Institutions", "Total"
)

# One table (1-5) as long rows: year, block, row, label, occurrence, institution_raw, sector, value ($'000).
# keep_totals = TRUE keeps state subtotal and "All Institutions" columns (for tests).
read_financial_sheet <- function(path, table_no, keep_totals = FALSE, tops = sheet_tops(path, top_n = 8)) {
  s <- read_titled_sheet(path, paste0("^Table ", table_no, "\\."), tops = tops)
  m <- as.matrix(s$raw)
  m[] <- squish(m)
  title_cells <- which(array(grepl("^Table \\d+\\.", m), dim(m)), arr.ind = TRUE)
  label_col <- min(title_cells[, "col"])

  dual <- table_no == 2
  header_rows <- if (dual) {
    which(apply(m, 1, function(r) any(r %in% "HED")))
  } else {
    which(apply(m, 1, function(r) any(grepl("^All Institutions", r))))
  }
  if (!length(header_rows)) stop(basename(path), " table ", table_no, ": no header row", call. = FALSE)

  out <- list()
  for (k in seq_along(header_rows)) {
    h <- header_rows[k]
    rows <- (h + 1):(if (k < length(header_rows)) header_rows[k + 1] - 1 else nrow(m))
    for (j in (label_col + 1):ncol(m)) {
      head <- m[h, j]
      if (is.na(head)) next
      if (dual) {
        above <- m[h - 1, (label_col + 1):j]
        inst <- utils::tail(above[!is.na(above)], 1)
        sector <- head
      } else {
        inst <- head
        sector <- NA_character_
        if (!keep_totals && (inst %in% financial_total_headers || grepl("^All Institutions", inst))) next
      }
      out[[length(out) + 1]] <- tibble::tibble(block = k, row = rows, label = m[rows, label_col],
                                               institution_raw = inst, sector = sector, value = m[rows, j])
    }
  }

  long <- dplyr::bind_rows(out) |>
    dplyr::filter(!is.na(label), !is.na(value))
  num <- suppressWarnings(as.numeric(long$value))
  bad <- unique(long$value[is.na(num)])
  if (length(bad)) stop(basename(path), " table ", table_no, ": non-numeric values: ", paste(utils::head(bad, 5), collapse = "; "), call. = FALSE)

  occurrences <- long |>
    dplyr::distinct(block, row, label) |>
    dplyr::arrange(block, row) |>
    dplyr::mutate(occurrence = dplyr::row_number(), .by = label)

  long |>
    dplyr::mutate(
      value = num,
      year = s$year,
      institution_raw = dplyr::coalesce(unname(financial_institution_names[institution_raw]), institution_raw)
    ) |>
    dplyr::left_join(occurrences, by = c("block", "row", "label")) |>
    dplyr::select(year, block, row, label, occurrence, institution_raw, sector, value)
}

# One table for every year.
read_financial_table <- function(table_no, keep_totals = FALSE) {
  purrr::map(financial_files(), \(p) read_financial_sheet(p, table_no, keep_totals = keep_totals)) |>
    purrr::list_rbind()
}

# ---- Line items (dim_financial_item content) ----

# Leaf items in statement order. Missing levels repeat the level above.
financial_items <- tibble::tribble(
  ~financial_item_code,           ~financial_item,                                                      ~statement,         ~level_1,                  ~level_2,                                           ~level_3,                              ~level_4,                              ~first_year, ~is_derived,
  "REV_CGS",                      "Commonwealth Grants Scheme and Other Grants",                         "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "Australian Government Grants",        NA,                                    2018L,       FALSE,
  "REV_EDUCATION_RESEARCH",       "Education Research Grants",                                           "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "Australian Government Grants",        NA,                                    2018L,       FALSE,
  "REV_OTHER_CAPITAL",            "Other Capital Funding",                                               "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "Australian Government Grants",        NA,                                    2018L,       FALSE,
  "REV_ARC",                      "Australian Research Council",                                         "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "Australian Government Grants",        NA,                                    2018L,       FALSE,
  "REV_OTHER_AUS_GOV",            "Other Australian Government Financial Assistance",                    "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "Australian Government Grants",        NA,                                    2018L,       FALSE,
  "REV_HECS_HELP",                "HECS-HELP - Australian Government Payments",                          "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "HELP Australian Government Payments", NA,                                    2018L,       FALSE,
  "REV_FEE_HELP",                 "FEE-HELP - Australian Government Payments",                           "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "HELP Australian Government Payments", NA,                                    2018L,       FALSE,
  "REV_VET_FEE_HELP",             "VET FEE-HELP - Australian Government Payments",                       "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "HELP Australian Government Payments", NA,                                    2018L,       FALSE,
  "REV_VET_STUDENT_LOAN",         "VET Student Loan Program - Australian Government Payments",           "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "HELP Australian Government Payments", NA,                                    2018L,       FALSE,
  "REV_SA_HELP",                  "SA-HELP - Australian Government Payments",                            "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "HELP Australian Government Payments", NA,                                    2018L,       FALSE,
  "REV_STARTUP_HELP",             "STARTUP-HELP - Australian Government Payments",                       "Income statement", "Revenue",                 "Australian Government Financial Assistance",       "HELP Australian Government Payments", NA,                                    2024L,       FALSE,
  "REV_STATE_LOCAL_GOV",          "State and Local Government Financial Assistance",                     "Income statement", "Revenue",                 "State and Local Government Financial Assistance",  NA,                                    NA,                                    2018L,       FALSE,
  "REV_UPFRONT_CONTRIBUTIONS",    "Upfront Student Contributions",                                       "Income statement", "Revenue",                 "Upfront Student Contributions",                    NA,                                    NA,                                    2018L,       FALSE,
  "REV_FEE_CONTINUING_EDUCATION", "Continuing Education",                                                "Income statement", "Revenue",                 "Fees and Charges",                                 NA,                                    NA,                                    2018L,       FALSE,
  "REV_FEE_OVERSEAS",             "Fee Paying Overseas Students",                                        "Income statement", "Revenue",                 "Fees and Charges",                                 NA,                                    NA,                                    2018L,       FALSE,
  "REV_FEE_DOMESTIC_PG",          "Fee Paying Non-Overseas Postgraduate Students",                       "Income statement", "Revenue",                 "Fees and Charges",                                 NA,                                    NA,                                    2018L,       FALSE,
  "REV_FEE_DOMESTIC_UG",          "Fee Paying Non-Overseas Undergraduate Students",                      "Income statement", "Revenue",                 "Fees and Charges",                                 NA,                                    NA,                                    2018L,       FALSE,
  "REV_FEE_DOMESTIC_NON_AWARD",   "Fee Paying Non-Overseas Non-Award Students",                          "Income statement", "Revenue",                 "Fees and Charges",                                 NA,                                    NA,                                    2018L,       FALSE,
  "REV_FEE_DOMESTIC_OTHER",       "Other Domestic Course Fees and Charges",                              "Income statement", "Revenue",                 "Fees and Charges",                                 NA,                                    NA,                                    2018L,       FALSE,
  "REV_FEE_SSAF",                 "Student Services and Amenities Fees",                                 "Income statement", "Revenue",                 "Fees and Charges",                                 NA,                                    NA,                                    2018L,       FALSE,
  "REV_FEE_OTHER",                "Other Fees and Charges",                                              "Income statement", "Revenue",                 "Fees and Charges",                                 NA,                                    NA,                                    2018L,       FALSE,
  "REV_INVESTMENT",               "Investment Income",                                                   "Income statement", "Revenue",                 "Investment Income",                                NA,                                    NA,                                    2018L,       FALSE,
  "REV_ROYALTIES",                "Royalties, Trademarks and Licenses",                                  "Income statement", "Revenue",                 "Royalties, Trademarks and Licenses",               NA,                                    NA,                                    2018L,       FALSE,
  "REV_CONSULTANCY",              "Consultancy and Contracts",                                           "Income statement", "Revenue",                 "Consultancy and Contracts",                        NA,                                    NA,                                    2018L,       FALSE,
  "REV_DONATIONS",                "Donations and Bequests",                                              "Income statement", "Revenue",                 "Other Income",                                     NA,                                    NA,                                    2018L,       FALSE,
  "REV_SCHOLARSHIPS",             "Scholarships and Prizes",                                             "Income statement", "Revenue",                 "Other Income",                                     NA,                                    NA,                                    2018L,       FALSE,
  "REV_NON_GOV_GRANTS",           "Non-Government Grants",                                               "Income statement", "Revenue",                 "Other Income",                                     NA,                                    NA,                                    2018L,       FALSE,
  "REV_GAIN_ON_DISPOSAL",         "Net Gain on Disposal of Property, Plant and Equipment",               "Income statement", "Revenue",                 "Other Income",                                     NA,                                    NA,                                    2018L,       FALSE,
  "REV_FX_GAINS",                 "Net Foreign Exchange Gains",                                          "Income statement", "Revenue",                 "Other Income",                                     NA,                                    NA,                                    2018L,       FALSE,
  "REV_SERVICE_CONCESSION",       "Revenue Related to Service Concession Arrangements",                  "Income statement", "Revenue",                 "Other Income",                                     NA,                                    NA,                                    2020L,       FALSE,
  "REV_OTHER",                    "Other Revenue",                                                       "Income statement", "Revenue",                 "Other Income",                                     NA,                                    NA,                                    2018L,       FALSE,
  "REV_SHARE_OF_NET_RESULT",      "Share of Net Result",                                                 "Income statement", "Revenue",                 "Share of Net Result",                              NA,                                    NA,                                    2018L,       FALSE,
  "EXP_ACAD_SALARIES",            "Academic Salaries",                                                   "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Academic Employee Benefits",          NA,                                    2018L,       FALSE,
  "EXP_ACAD_SUPER",               "Academic Contributions to Superannuation and Pension Schemes",        "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Academic Employee Benefits",          NA,                                    2018L,       FALSE,
  "EXP_ACAD_PAYROLL_TAX",         "Academic Payroll Tax",                                                "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Academic Employee Benefits",          NA,                                    2018L,       FALSE,
  "EXP_ACAD_WORKERS_COMP",        "Academic Workers Compensation",                                       "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Academic Employee Benefits",          NA,                                    2018L,       FALSE,
  "EXP_ACAD_LONG_SERVICE",        "Academic Long Service Leave Expense",                                 "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Academic Employee Benefits",          NA,                                    2018L,       FALSE,
  "EXP_ACAD_ANNUAL_LEAVE",        "Academic Annual Leave",                                               "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Academic Employee Benefits",          NA,                                    2018L,       FALSE,
  "EXP_ACAD_OTHER",               "Other Academic Employee Benefits",                                    "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Academic Employee Benefits",          NA,                                    2018L,       FALSE,
  "EXP_NON_ACAD_SALARIES",        "Non-Academic Salaries",                                               "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Non-Academic Employee Benefits",      NA,                                    2018L,       FALSE,
  "EXP_NON_ACAD_SUPER",           "Non-Academic Contributions to Superannuation and Pension Schemes",    "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Non-Academic Employee Benefits",      NA,                                    2018L,       FALSE,
  "EXP_NON_ACAD_PAYROLL_TAX",     "Non-Academic Payroll Tax",                                            "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Non-Academic Employee Benefits",      NA,                                    2018L,       FALSE,
  "EXP_NON_ACAD_WORKERS_COMP",    "Non-Academic Workers Compensation",                                   "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Non-Academic Employee Benefits",      NA,                                    2018L,       FALSE,
  "EXP_NON_ACAD_LONG_SERVICE",    "Non-Academic Long Service Leave Expense",                             "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Non-Academic Employee Benefits",      NA,                                    2018L,       FALSE,
  "EXP_NON_ACAD_ANNUAL_LEAVE",    "Non-Academic Annual Leave",                                           "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Non-Academic Employee Benefits",      NA,                                    2018L,       FALSE,
  "EXP_NON_ACAD_OTHER",           "Other Non-Academic Employee Benefits",                                "Income statement", "Expense",                 "Employee Benefits and On-Costs",                   "Non-Academic Employee Benefits",      NA,                                    2018L,       FALSE,
  "EXP_DEPRECIATION",             "Depreciation and Amortisation",                                       "Income statement", "Expense",                 "Depreciation and Amortisation",                    NA,                                    NA,                                    2018L,       FALSE,
  "EXP_REPAIRS",                  "Repairs and Maintenance",                                             "Income statement", "Expense",                 "Repairs and Maintenance",                          NA,                                    NA,                                    2018L,       FALSE,
  "EXP_FINANCE_COSTS",            "Finance Costs",                                                       "Income statement", "Expense",                 "Finance Costs",                                    NA,                                    NA,                                    2018L,       FALSE,
  "EXP_IMPAIRMENT",               "Impairment of Assets",                                                "Income statement", "Expense",                 "Impairment of Assets",                             NA,                                    NA,                                    2018L,       FALSE,
  "EXP_INVESTMENT_LOSSES",        "Investment Losses",                                                   "Income statement", "Expense",                 "Investment Losses",                                NA,                                    NA,                                    2018L,       FALSE,
  "EXP_DEFERRED_SUPER",           "Deferred Superannuation Expense",                                     "Income statement", "Expense",                 "Deferred Superannuation Expense",                  NA,                                    NA,                                    2018L,       FALSE,
  "EXP_SCHOLARSHIPS",             "Scholarships, Grants and Prizes",                                     "Income statement", "Expense",                 "Other Expenses",                                   NA,                                    NA,                                    2018L,       FALSE,
  "EXP_NON_CAPITALISED_EQUIPMENT","Non-Capitalised Equipment",                                           "Income statement", "Expense",                 "Other Expenses",                                   NA,                                    NA,                                    2018L,       FALSE,
  "EXP_ADVERTISING",              "Advertising, Marketing and Promotional Expenses",                     "Income statement", "Expense",                 "Other Expenses",                                   NA,                                    NA,                                    2018L,       FALSE,
  "EXP_LOSS_ON_DISPOSAL",         "Net Loss on Disposal of Property, Plant and Equipment",               "Income statement", "Expense",                 "Other Expenses",                                   NA,                                    NA,                                    2018L,       FALSE,
  "EXP_OTHER",                    "Other Expenditure",                                                   "Income statement", "Expense",                 "Other Expenses",                                   NA,                                    NA,                                    2018L,       FALSE,
  "DISCONTINUED_OPERATIONS",      "Discontinued Operations",                                             "Income statement", "Discontinued Operations", NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "INCOME_TAX",                   "Income Tax Expense",                                                  "Income statement", "Income Tax",              NA,                                                 NA,                                    NA,                                    2018L,       FALSE,

  "AST_CASH",                     "Cash and Cash Equivalents",                                           "Balance sheet",    "Assets",                  "Current Assets",                                   NA,                                    NA,                                    2018L,       FALSE,
  "AST_CUR_RECEIVABLES",          "Current Receivables",                                                 "Balance sheet",    "Assets",                  "Current Assets",                                   NA,                                    NA,                                    2018L,       FALSE,
  "AST_CUR_CONTRACT",             "Current Contract Assets",                                             "Balance sheet",    "Assets",                  "Current Assets",                                   NA,                                    NA,                                    2019L,       FALSE,
  "AST_CUR_INVENTORIES",          "Current Inventories",                                                 "Balance sheet",    "Assets",                  "Current Assets",                                   NA,                                    NA,                                    2018L,       FALSE,
  "AST_CUR_OTHER_FINANCIAL",      "Other Current Financial Assets",                                      "Balance sheet",    "Assets",                  "Current Assets",                                   NA,                                    NA,                                    2018L,       FALSE,
  "AST_CUR_OTHER_NON_FINANCIAL",  "Other Current Non-Financial Assets",                                  "Balance sheet",    "Assets",                  "Current Assets",                                   NA,                                    NA,                                    2018L,       FALSE,
  "AST_HELD_FOR_SALE",            "Non-Current Assets Classified as Held for Sale",                      "Balance sheet",    "Assets",                  "Current Assets",                                   NA,                                    NA,                                    2018L,       FALSE,
  "AST_NC_RECEIVABLES",           "Non-Current Receivables",                                             "Balance sheet",    "Assets",                  "Non-Current Assets",                               NA,                                    NA,                                    2018L,       FALSE,
  "AST_NC_CONTRACT",              "Non-Current Contract Assets",                                         "Balance sheet",    "Assets",                  "Non-Current Assets",                               NA,                                    NA,                                    2019L,       FALSE,
  "AST_NC_INVENTORIES",           "Non-Current Inventories",                                             "Balance sheet",    "Assets",                  "Non-Current Assets",                               NA,                                    NA,                                    2018L,       FALSE,
  "AST_EQUITY_METHOD",            "Investments using the Equity Method",                                 "Balance sheet",    "Assets",                  "Non-Current Assets",                               NA,                                    NA,                                    2018L,       FALSE,
  "AST_NC_OTHER_FINANCIAL",       "Other Non-Current Financial Assets",                                  "Balance sheet",    "Assets",                  "Non-Current Assets",                               NA,                                    NA,                                    2018L,       FALSE,
  "AST_PPE_CONSTRUCTION",         "Construction in Progress",                                            "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",       NA,                                    2018L,       FALSE,
  "AST_PPE_LAND",                 "Land",                                                                "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",       NA,                                    2018L,       FALSE,
  "AST_PPE_BUILDINGS",            "Buildings",                                                           "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",       NA,                                    2018L,       FALSE,
  "AST_PPE_LIBRARY",              "Library",                                                             "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",       NA,                                    2018L,       FALSE,
  "AST_PPE_PLANT",                "Plant and Equipment",                                                 "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",       "Other Property, Plant and Equipment", 2018L,       FALSE,
  "AST_PPE_LEASEHOLD",            "Leasehold Improvements",                                              "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",       "Other Property, Plant and Equipment", 2018L,       FALSE,
  "AST_PPE_LEASED_PLANT",         "Leased Plant and Equipment",                                          "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",       "Other Property, Plant and Equipment", 2018L,       FALSE,
  "AST_PPE_INFRASTRUCTURE",       "Infrastructure",                                                      "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",       "Other Property, Plant and Equipment", 2018L,       FALSE,
  "AST_PPE_OTHER",                "Other Property, Plant and Equipment",                                 "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",       "Other Property, Plant and Equipment", 2018L,       FALSE,
  "AST_RIGHT_OF_USE",             "Right-of-Use Assets",                                                 "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",                                    NA,                                    2019L,       FALSE,
  "AST_SERVICE_CONCESSION",       "Service Concession Assets",                                           "Balance sheet",    "Assets",                  "Non-Current Assets",                               "Property, Plant and Equipment",                                    NA,                                    2020L,       FALSE,
  "AST_INVESTMENT_PROPERTY",      "Investment Property",                                                 "Balance sheet",    "Assets",                  "Non-Current Assets",                               NA,                                    NA,                                    2018L,       FALSE,
  "AST_INTANGIBLES",              "Intangible Assets",                                                   "Balance sheet",    "Assets",                  "Non-Current Assets",                               NA,                                    NA,                                    2018L,       FALSE,
  "AST_NC_OTHER_NON_FINANCIAL",   "Other Non-Current Non-Financial Assets",                              "Balance sheet",    "Assets",                  "Non-Current Assets",                               NA,                                    NA,                                    2018L,       FALSE,
  "LIA_CUR_PAYABLES",             "Current Payables",                                                    "Balance sheet",    "Liabilities",             "Current Liabilities",                              NA,                                    NA,                                    2018L,       FALSE,
  "LIA_CUR_BORROWINGS_INTEREST",  "Current Borrowings - Interest Bearing",                               "Balance sheet",    "Liabilities",             "Current Liabilities",                              "Current Borrowings",                  NA,                                    2018L,       FALSE,
  "LIA_CUR_BORROWINGS_OTHER",     "Current Borrowings - Other",                                          "Balance sheet",    "Liabilities",             "Current Liabilities",                              "Current Borrowings",                  NA,                                    2018L,       TRUE,
  "LIA_CUR_LEASE",                "Current Lease Liabilities",                                           "Balance sheet",    "Liabilities",             "Current Liabilities",                              NA,                                    NA,                                    2019L,       FALSE,
  "LIA_CUR_PROVISIONS_OVER_12M",  "Current Provisions - Greater than 12 Months",                         "Balance sheet",    "Liabilities",             "Current Liabilities",                              "Current Provisions",                  NA,                                    2018L,       FALSE,
  "LIA_CUR_PROVISIONS_WITHIN_12M","Current Provisions - Within 12 Months",                               "Balance sheet",    "Liabilities",             "Current Liabilities",                              "Current Provisions",                  NA,                                    2018L,       TRUE,
  "LIA_CUR_CONTRACT",             "Current Contract Liabilities",                                        "Balance sheet",    "Liabilities",             "Current Liabilities",                              NA,                                    NA,                                    2019L,       FALSE,
  "LIA_CUR_OTHER",                "Other Current Liabilities",                                           "Balance sheet",    "Liabilities",             "Current Liabilities",                              NA,                                    NA,                                    2018L,       FALSE,
  "LIA_NC_PAYABLES",              "Non-Current Payables",                                                "Balance sheet",    "Liabilities",             "Non-Current Liabilities",                          NA,                                    NA,                                    2018L,       FALSE,
  "LIA_NC_BORROWINGS_INTEREST",   "Non-Current Borrowings - Interest Bearing",                           "Balance sheet",    "Liabilities",             "Non-Current Liabilities",                          "Non-Current Borrowings",              NA,                                    2018L,       FALSE,
  "LIA_NC_BORROWINGS_OTHER",      "Non-Current Borrowings - Other",                                      "Balance sheet",    "Liabilities",             "Non-Current Liabilities",                          "Non-Current Borrowings",              NA,                                    2018L,       TRUE,
  "LIA_NC_LEASE",                 "Non-Current Lease Liabilities",                                       "Balance sheet",    "Liabilities",             "Non-Current Liabilities",                          NA,                                    NA,                                    2019L,       FALSE,
  "LIA_NC_PROVISIONS",            "Non-Current Provisions",                                              "Balance sheet",    "Liabilities",             "Non-Current Liabilities",                          NA,                                    NA,                                    2018L,       FALSE,
  "LIA_NC_CONTRACT",              "Non-Current Contract Liabilities",                                    "Balance sheet",    "Liabilities",             "Non-Current Liabilities",                          NA,                                    NA,                                    2019L,       FALSE,
  "LIA_NC_OTHER",                 "Other Non-Current Liabilities",                                       "Balance sheet",    "Liabilities",             "Non-Current Liabilities",                          NA,                                    NA,                                    2018L,       FALSE,
  "EQY_STATUTORY_FUNDS",          "Statutory Funds",                                                     "Balance sheet",    "Equity",                  NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "EQY_RESERVES",                 "Reserves",                                                            "Balance sheet",    "Equity",                  NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "EQY_RETAINED_SURPLUS",         "Retained Surplus (includes Minority Interest)",                       "Balance sheet",    "Equity",                  NA,                                                 NA,                                    NA,                                    2018L,       FALSE,

  "CF_OP_AUS_GOV",                "Australian Government",                                               "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_STATE_GOV",              "State Government Grants",                                             "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_LOCAL_GOV",              "Local Government Grants",                                             "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_UPFRONT_CONTRIBUTIONS",  "Upfront Student Contributions",                                       "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_OS_HELP",                "OS-HELP (Net)",                                                       "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_SUPER_SUPPLEMENTATION",  "Superannuation Supplementation",                                      "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_STUDENT_FEES",           "Receipts from Student Fees and other Customers",                      "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_DIVIDENDS",              "Dividends Received",                                                  "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_INTEREST_RECEIVED",      "Interest Received",                                                   "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_OTHER_INFLOWS",          "Other Operating Inflows",                                             "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_SUPPLIERS_EMPLOYEES",    "Payments to Suppliers and Employees (GST Inclusive)",                 "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_INTEREST_PAID",          "Interest Paid",                                                       "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_GST",                    "GST (Paid)/Recovered",                                                "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_INCOME_TAX",             "Income Taxes Paid",                                                   "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_OP_OTHER_OUTFLOWS",         "Other Operating Outflows",                                            "Cash flow",        "Operating Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_INV_SALE_OF_PPE",           "Proceeds from Sale of Property, Plant and Equipment",                 "Cash flow",        "Investing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_INV_FINANCIAL_ASSETS_IN",   "Proceeds from Financial Assets",                                      "Cash flow",        "Investing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_INV_RELATED_LOANS_IN",      "Proceeds from Related Party Loans",                                   "Cash flow",        "Investing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_INV_DISCONTINUED",          "Proceeds from Sale of Discontinued Operations",                       "Cash flow",        "Investing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_INV_OTHER_IN",              "Proceeds from Other Investments",                                     "Cash flow",        "Investing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_INV_PPE",                   "Payments for Property, Plant and Equipment",                          "Cash flow",        "Investing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_INV_FINANCIAL_ASSETS_OUT",  "Payments for Financial Assets",                                       "Cash flow",        "Investing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_INV_RELATED_LOANS_OUT",     "Payments for Related Party Loans",                                    "Cash flow",        "Investing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_INV_OTHER_OUT",             "Payments for Other Investments",                                      "Cash flow",        "Investing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_FIN_BORROWINGS_IN",         "Proceeds from Borrowings",                                            "Cash flow",        "Financing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_FIN_OTHER_IN",              "Other Financing Inflows",                                             "Cash flow",        "Financing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_FIN_BORROWINGS_REPAID",     "Repayment of Borrowings",                                             "Cash flow",        "Financing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_FIN_LEASES_REPAID",         "Repayment of Lease Liabilities",                                      "Cash flow",        "Financing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_FIN_OTHER_OUT",             "Other Financing Outflows",                                            "Cash flow",        "Financing Activities",    NA,                                                 NA,                                    NA,                                    2018L,       FALSE,
  "CF_FX_EFFECT",                 "Effects of Exchange Rate Changes on Cash and Cash Equivalents",       "Cash flow",        "Exchange Rate Effects",   NA,                                                 NA,                                    NA,                                    2018L,       FALSE
) |>
  dplyr::mutate(
    level_2 = dplyr::coalesce(level_2, level_1),
    level_3 = dplyr::coalesce(level_3, level_2),
    level_4 = dplyr::coalesce(level_4, level_3),
    sort_order = 10L * dplyr::row_number(),
    last_year = NA_integer_,
    .by = statement
  ) |>
  dplyr::select(financial_item_code, financial_item, statement, level_1, level_2, level_3, level_4,
                sort_order, first_year, last_year, is_derived)

# Source label -> leaf code, or the dim level it totals. Rows with neither are results checked in tests.
financial_item_labels <- tibble::tribble(
    ~statement,         ~label,                                                    ~occurrence, ~financial_item_code,           ~rollup_level, ~rollup_value,
    "Income statement", "SA-HELP- Australian Government Payments",                 1L,          "REV_SA_HELP",                  NA,            NA,
    "Income statement", "Net Loss on Disposal Of Propert, Plant and Equipment",    1L,          "EXP_LOSS_ON_DISPOSAL",         NA,            NA,
    "Balance sheet",    "Interest Bearing",                                        1L,          "LIA_CUR_BORROWINGS_INTEREST",  NA,            NA,
    "Balance sheet",    "Interest Bearing",                                        2L,          "LIA_NC_BORROWINGS_INTEREST",   NA,            NA,
    "Balance sheet",    "Current Provisions (greater 12 mths)",                    1L,          "LIA_CUR_PROVISIONS_OVER_12M",  NA,            NA,
    "Balance sheet",    "Other Property, Plant and Equipment",                     2L,          "AST_PPE_OTHER",                NA,            NA,
    "Cash flow",        "Repayment of Finance Leases",                             1L,          "CF_FIN_LEASES_REPAID",         NA,            NA,
    "Income statement", "Total Revenues from Continuing Operations",               1L,          NA,                             "level_1",     "Revenue",
    "Income statement", "Australian Government Financial Assistance",              1L,          NA,                             "level_2",     "Australian Government Financial Assistance",
    "Income statement", "Australian Government Grants",                            1L,          NA,                             "level_3",     "Australian Government Grants",
    "Income statement", "Fees and Charges",                                        1L,          NA,                             "level_2",     "Fees and Charges",
    "Income statement", "Other Income",                                            1L,          NA,                             "level_2",     "Other Income",
    "Income statement", "Total Expenses from Continuing Operations",               1L,          NA,                             "level_1",     "Expense",
    "Income statement", "Employee Benefits and On-Costs",                          1L,          NA,                             "level_2",     "Employee Benefits and On-Costs",
    "Income statement", "Academic Employee Benefits",                              1L,          NA,                             "level_3",     "Academic Employee Benefits",
    "Income statement", "Non-Academic Employee Benefits",                          1L,          NA,                             "level_3",     "Non-Academic Employee Benefits",
    "Income statement", "Other Expenses",                                          1L,          NA,                             "level_2",     "Other Expenses",
    "Income statement", "Operating Result Before Income Tax",                      1L,          NA,                             NA,            NA,
    "Income statement", "Net Operating Result for the Year",                       1L,          NA,                             NA,            NA,
    "Balance sheet",    "Current Assets",                                          1L,          NA,                             "level_2",     "Current Assets",
    "Balance sheet",    "Non-Current Assets",                                      1L,          NA,                             "level_2",     "Non-Current Assets",
    "Balance sheet",    "Property, Plant and Equipment",                           1L,          NA,                             "level_3",     "Property, Plant and Equipment",
    "Balance sheet",    "Other Property, Plant and Equipment",                     1L,          NA,                             "level_4",     "Other Property, Plant and Equipment",
    "Balance sheet",    "TOTAL ASSETS",                                            1L,          NA,                             "level_1",     "Assets",
    "Balance sheet",    "Current Liabilities",                                     1L,          NA,                             "level_2",     "Current Liabilities",
    "Balance sheet",    "Current Borrowings",                                      1L,          NA,                             "level_3",     "Current Borrowings",
    "Balance sheet",    "Current Provisions",                                      1L,          NA,                             "level_3",     "Current Provisions",
    "Balance sheet",    "Non-Current Liabilities",                                 1L,          NA,                             "level_2",     "Non-Current Liabilities",
    "Balance sheet",    "Non-Current Borrowings",                                  1L,          NA,                             "level_3",     "Non-Current Borrowings",
    "Balance sheet",    "TOTAL LIABILITIES",                                       1L,          NA,                             "level_1",     "Liabilities",
    "Balance sheet",    "NET ASSETS",                                              1L,          NA,                             NA,            NA,
    "Balance sheet",    "Equity",                                                  1L,          NA,                             "level_1",     "Equity",
    "Cash flow",        "Net Cash Inflow/(Outflow) from Operating Activities",     1L,          NA,                             "level_1",     "Operating Activities",
    "Cash flow",        "Net Cash Inflow/(Outflow) from Investing Activities",     1L,          NA,                             "level_1",     "Investing Activities",
    "Cash flow",        "Net Cash Inflow/(Outflow) from Financing Activities",     1L,          NA,                             "level_1",     "Financing Activities",
    "Cash flow",        "Net Increase/(Decrease) in Cash and Cash Equivalents",    1L,          NA,                             NA,            NA,
    "Cash flow",        "Cash and Cash Equivalents at Beginning of Year",          1L,          NA,                             NA,            NA,
    "Cash flow",        "Cash and Cash Equivalents at End of Year",                1L,          NA,                             NA,            NA
)
financial_item_labels <- financial_items |>
  dplyr::filter(!is_derived) |>
  dplyr::transmute(statement, label = financial_item, occurrence = 1L, financial_item_code) |>
  dplyr::anti_join(financial_item_labels, by = c("statement", "label", "occurrence")) |>
  dplyr::bind_rows(financial_item_labels)

# Statement for each table number.
financial_statements <- c("1" = "Income statement", "2" = "Income statement", "3" = "Balance sheet", "5" = "Cash flow")

# Bronze rows + label mapping (financial_item_code / rollup_*). Stops on unmapped labels.
map_financial_labels <- function(bronze, statement) {
  lookup <- dplyr::filter(financial_item_labels, statement == !!statement) |> dplyr::select(-statement)
  out <- dplyr::left_join(bronze, lookup, by = c("label", "occurrence"), relationship = "many-to-one")
  unmapped <- dplyr::distinct(dplyr::filter(out, !paste(label, occurrence) %in% paste(lookup$label, lookup$occurrence)), year, label, occurrence)
  if (nrow(unmapped)) {
    stop(statement, ": unmapped labels: ", paste0(unmapped$label, " #", unmapped$occurrence, " (", unmapped$year, ")", collapse = "; "), call. = FALSE)
  }
  out
}
