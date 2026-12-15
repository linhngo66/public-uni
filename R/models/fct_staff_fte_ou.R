# fct_staff_fte_ou: staff FTE (all and casual) by organisational unit.
# Grain: institution x year x detailed_org_unit.
# Source: Staff Appendix 1 (actual staff FTE), one workbook per year (2014-2024). 4 sheets each:
#   all / casual staff  x  by type of OU / by function in an academic OU.
source("R/utils/utils_excel.R")
source("R/utils/utils_parse.R")
source("R/utils/utils_reference.R")

# ==== BRONZE: read 4 sheets per workbook, all years ====
# One sheet -> long: institution_code (2023+ only), institution, label, value_raw.
# Layouts: 2015-19 name only; 2020-22 state, name; 2023+ state, code, name.
read_ou_sheet <- function(raw, sheet) {
  header_row <- which(squish(raw[[1]]) %in% c("State", "State/Institution"))[1]
  labels     <- squish(dplyr::coalesce(unlist(raw[header_row, ]), unlist(raw[header_row - 1, ])))
  value_cols <- which(labels %in% org_unit_labels$label)
  id_cols    <- seq_len(min(value_cols) - 1)

  unknown <- setdiff(labels[-id_cols], c(org_unit_labels$label, "Total FTE", "FTE for Non-Academic Organisational Units", NA))
  if (length(unknown)) stop("[", sheet, "] unknown column labels: ", paste(unknown, collapse = "; "))

  body <- raw[-seq_len(header_row), ]
  ids  <- as.matrix(body[, id_cols])
  is_code <- !is.na(ids) & grepl("^\\d{4}$", ids)
  institution_code <- apply(ifelse(is_code, ids, NA), 1, function(r) c(stats::na.omit(r), NA)[1])
  # Name = rightmost text cell before the values (skips state and code)
  institution <- apply(ifelse(is_code, NA, ids), 1, function(r) { r <- stats::na.omit(r); if (length(r)) r[length(r)] else NA })

  # clean_label: footnote "(a)" differs between sheets, must go before the join
  tibble::tibble(institution_code, institution = clean_label(institution)) |>
    dplyr::bind_cols(stats::setNames(body[, value_cols], labels[value_cols])) |>
    dplyr::filter(!is.na(.data[[labels[value_cols[1]]]]),            # state headings, blank rows
                  !grepl("total", institution, ignore.case = TRUE)) |>  # Total, Grand total, % of total
    tidyr::pivot_longer(-c(institution_code, institution), names_to = "label", values_to = "value_raw")
}

# All 4 sheets of one workbook; all-staff and casual FTE side by side.
read_ou_workbook <- function(path) {
  tryCatch({
    tops <- sheet_tops(path)
    read_pair <- function(staff) {
      purrr::map(c("Type of Organisational Unit", "Function in an Academic Organisational Unit"), function(breakdown) {
        s <- read_titled_sheet(path, c(staff, breakdown), fixed = TRUE, tops = tops)
        read_ou_sheet(s$raw, s$sheet) |> dplyr::mutate(year = s$year)
      }) |>
        purrr::list_rbind()
    }
    dplyr::full_join(
      read_pair("FTE for Full-time, Fractional Full-time and Actual Casual Staff") |> dplyr::rename(staff_fte = value_raw),
      read_pair("FTE for Actual Casual Staff")                                     |> dplyr::rename(staff_fte_casual = value_raw),
      by = c("institution_code", "institution", "year", "label"),
      relationship = "one-to-one"
    )
  }, error = function(e) stop(basename(path), ": ", conditionMessage(e), call. = FALSE))
}

files <- list.files("data-raw/source/staff/actual-staff", pattern = "\\.(xls|xlsx|xlsm)$", full.names = TRUE)
bronze <- purrr::map(files, read_ou_workbook) |> purrr::list_rbind()

# ==== SILVER: parse, map org units, add codes ====
# Codes printed from 2023; earlier years matched by name.
silver <- bronze |>
  dplyr::mutate(dplyr::across(c(staff_fte, staff_fte_casual), parse_value)) |>
  dplyr::left_join(org_unit_labels, by = "label", relationship = "many-to-one") |>
  add_institution_code(name_col = "institution", code_col = "institution_code")

# ==== GOLD ====
fct_staff_fte_ou <- silver |>
  dplyr::filter(!is.na(detailed_org_unit)) |>
  dplyr::select(institution_code, institution, year, broad_org_unit, detailed_org_unit,
                staff_fte, staff_fte_casual) |>
  dplyr::arrange(year, institution_code, broad_org_unit, detailed_org_unit)

grain <- c("institution_code", "year", "detailed_org_unit")
fct_staff_fte_ou <- add_id(fct_staff_fte_ou, grain)

readr::write_csv(fct_staff_fte_ou, "data/fct_staff_fte_ou.csv", na = "")
