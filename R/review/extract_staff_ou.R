# Staff FTE by organisational unit, university and year
# Source: Staff Appendix 1 (Actual staff FTE), one workbook per publication year.
# Each workbook has 4 sheets of interest:
#   - FT, fractional FT and actual casual staff by type of OU      (App. 1.9 / 1.12)
#   - Actual casual staff by type of OU                            (App. 1.10 / 1.17)
#   - FT, fractional FT and actual casual staff by AOU function    (App. 1.11 / 1.13)
#   - Actual casual staff by AOU function                          (App. 1.12 / 1.18)
# Output: staff_ou, one row per university, year and detailed organisational unit

source_dir <- "data-raw/source/staff/actual-staff"

# Column labels used in the sheets -> broad / detailed organisational unit.
# "Academic OUs" is the parent total of the academic subgroups: used for validation only.
ou_lookup <- tibble::tribble(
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

squish <- function(x) trimws(gsub("[[:space:]]+", " ", x))

# Title of every sheet in a workbook (first "Appendix ..." cell in the top rows)
sheet_titles <- function(path) {
  sheets <- readxl::excel_sheets(path)
  titles <- vapply(sheets, function(s) {
    top <- readxl::read_excel(path, sheet = s, col_names = FALSE, col_types = "text",
                              n_max = 3, .name_repair = "unique_quiet")
    v <- squish(stats::na.omit(unlist(top)))
    c(v[grepl("^Appendix", v)], NA_character_)[1]
  }, character(1))
  tibble::tibble(sheet = sheets, title = titles)
}

# Picks the one sheet whose title matches both patterns
find_sheet <- function(titles, staff, breakdown) {
  hit <- titles$sheet[grepl(staff, titles$title, fixed = TRUE) & grepl(breakdown, titles$title, fixed = TRUE)]
  if (length(hit) != 1) stop("Expected 1 sheet for '", staff, "' by '", breakdown, "', found ", length(hit))
  hit
}

# Reads one sheet into long form: institution_code, institution, year, label, value.
# Handles all three layouts (2015-19: name in col 1; 2020-22: state, name;
# 2023+: state, code, name) by locating columns from the header labels.
read_ou_sheet <- function(path, sheet, title) {
  raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text",
                            .name_repair = "unique_quiet")

  header_row <- which(squish(raw[[1]]) %in% c("State", "State/Institution"))[1]
  labels     <- squish(dplyr::coalesce(unlist(raw[header_row, ]), unlist(raw[header_row - 1, ])))
  value_cols <- which(labels %in% ou_lookup$label)
  id_cols    <- seq_len(min(value_cols) - 1)

  unknown <- setdiff(labels[-id_cols], c(ou_lookup$label, "Total FTE", "FTE for Non-Academic Organisational Units", NA))
  if (length(unknown)) stop("[", sheet, "] unknown column labels: ", paste(unknown, collapse = "; "))

  body <- raw[-seq_len(header_row), ]
  ids  <- as.matrix(body[, id_cols])
  is_code <- !is.na(ids) & grepl("^\\d{4}$", ids)
  institution_code <- apply(ifelse(is_code, ids, NA), 1, function(r) c(stats::na.omit(r), NA)[1])
  # Name = rightmost text cell before the values (skips state and code columns)
  institution <- apply(ifelse(is_code, NA, ids), 1, function(r) { r <- stats::na.omit(r); if (length(r)) r[length(r)] else NA })

  values <- body[, value_cols] |> stats::setNames(labels[value_cols])
  bad <- setdiff(unique(unlist(values)), NA)
  bad <- bad[is.na(suppressWarnings(as.numeric(bad))) & bad != "-"]
  if (length(bad)) stop("[", sheet, "] non-numeric values: ", paste(bad, collapse = ", "))

  institution <- sub("\\s*\\([a-z]\\)$", "", squish(institution))   # drop footnote markers, e.g. "...Education(a)"

  tibble::tibble(institution_code, institution) |>
    dplyr::bind_cols(values) |>
    dplyr::filter(!is.na(.data[[labels[value_cols[1]]]]),                 # drops state heading and blank rows
                  !grepl("total", institution, ignore.case = TRUE)) |>    # drops Total, Grand total, % of total
    dplyr::mutate(year = as.integer(sub(".*(\\d{4}).*$", "\\1", title))) |>   # data year = last year in title
    tidyr::pivot_longer(-c(institution_code, institution, year), names_to = "label") |>
    dplyr::mutate(value = as.numeric(dplyr::na_if(value, "-")))
}

# Reads the 4 sheets of one workbook and returns staff_fte and staff_fte_casual side by side
read_ou_workbook <- function(path) {
  # Work on a local copy: reading sheet by sheet from the network share is slow
  local <- tempfile(fileext = paste0(".", tools::file_ext(path)))
  file.copy(path, local)
  on.exit(unlink(local))

  tryCatch({
    titles <- sheet_titles(local)

    read_pair <- function(staff) {
      s_type <- find_sheet(titles, staff, "Type of Organisational Unit")
      s_func <- find_sheet(titles, staff, "Function in an Academic Organisational Unit")
      dplyr::bind_rows(
        read_ou_sheet(local, s_type, titles$title[titles$sheet == s_type]),
        read_ou_sheet(local, s_func, titles$title[titles$sheet == s_func])
      )
    }

    dplyr::full_join(
      read_pair("FTE for Full-time, Fractional Full-time and Actual Casual Staff") |> dplyr::rename(staff_fte = value),
      read_pair("FTE for Actual Casual Staff")                                     |> dplyr::rename(staff_fte_casual = value),
      by = c("institution_code", "institution", "year", "label"),
      relationship = "one-to-one"
    )
  }, error = function(e) stop(basename(path), ": ", conditionMessage(e), call. = FALSE))
}

files <- list.files(source_dir, pattern = "\\.(xls|xlsx|xlsm)$", full.names = TRUE)
staff_ou_long <- purrr::map(files, read_ou_workbook) |> dplyr::bind_rows()

# Institution codes only appear from the 2023 workbook on: fill earlier years by name,
# using the coded years plus the old names listed here
name_aliases <- tibble::tribble(
  ~institution,                             ~alias_of,
  "Avondale College of Higher Education",   "Avondale University",
  "University of Western Sydney",           "Western Sydney University",
  "University of Technology, Sydney",       "University of Technology Sydney",
  "University of Sydney",                   "The University of Sydney",
  "The University of New South Wales",      "University of New South Wales",
  "Central Queensland University",          "CQUniversity",
  "Curtin University of Technology",        "Curtin University"
)
code_lookup <- staff_ou_long |>
  dplyr::filter(!is.na(institution_code)) |>
  dplyr::distinct(institution, institution_code)
code_lookup <- dplyr::bind_rows(
  code_lookup,
  name_aliases |>
    dplyr::inner_join(code_lookup, by = c(alias_of = "institution")) |>
    dplyr::select(institution, institution_code)
) |>
  dplyr::distinct()
stopifnot(!anyDuplicated(code_lookup$institution))

staff_ou_long <- staff_ou_long |>
  dplyr::select(-institution_code) |>
  dplyr::left_join(code_lookup, by = "institution") |>
  dplyr::left_join(ou_lookup, by = "label")

missing_code <- unique(staff_ou_long$institution[is.na(staff_ou_long$institution_code)])
if (length(missing_code)) warning("No institution code for: ", paste(missing_code, collapse = "; "))

# Validate: the academic subgroups add up to the "Academic OUs" parent total
academic_check <- staff_ou_long |>
  dplyr::filter(broad_org_unit == "Academic Organisational Units") |>
  dplyr::mutate(part = ifelse(is.na(detailed_org_unit), "parent", "subgroups")) |>
  dplyr::group_by(institution, year, part) |>
  dplyr::summarise(staff_fte = sum(staff_fte), staff_fte_casual = sum(staff_fte_casual), .groups = "drop") |>
  tidyr::pivot_wider(names_from = part, values_from = c(staff_fte, staff_fte_casual)) |>
  dplyr::mutate(diff_fte    = staff_fte_parent - staff_fte_subgroups,
                diff_casual = staff_fte_casual_parent - staff_fte_casual_subgroups)

# Up to 2021 the sheets are rounded to whole FTE, so small differences are expected
off <- dplyr::filter(academic_check, abs(diff_fte) > 3 | abs(diff_casual) > 3)
if (nrow(off)) warning(nrow(off), " university-years where academic subgroups don't add up to Academic OUs (see academic_check)")

staff_ou <- staff_ou_long |>
  dplyr::filter(!is.na(detailed_org_unit)) |>                  # drop the Academic OUs parent total
  dplyr::select(institution_code, institution, year, broad_org_unit, detailed_org_unit,
                staff_fte, staff_fte_casual) |>
  dplyr::arrange(year, institution_code, broad_org_unit, detailed_org_unit)

# Dimension: one row per detailed organisational unit (schema: dim_org_unit)
dim_org_unit <- ou_lookup |>
  dplyr::filter(!is.na(detailed_org_unit)) |>                  # the Academic OUs parent is not a unit
  dplyr::distinct(detailed_org_unit, broad_org_unit) |>
  dplyr::mutate(is_academic_ou = broad_org_unit == "Academic Organisational Units")
stopifnot(!anyDuplicated(dim_org_unit$detailed_org_unit),       # pk
          all(staff_ou$detailed_org_unit %in% dim_org_unit$detailed_org_unit))   # every fact row joins


# Write csv
readr::write_csv(staff_ou, "data/fct_staff_fte_ou.csv")
readr::write_csv(dim_org_unit, "data/dim_org_unit.csv")