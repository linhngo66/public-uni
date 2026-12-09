# Shared helpers for the yearly "Selected Higher Education Statistics" student workbooks.
# Sourced by the fct_* scripts in R/review.

squish <- function(x) trimws(gsub("[[:space:]]+", " ", x))

# Strips footnote markers such as "(a)", "(1.03)", "(4.17)" and the provider code "(3013)".
clean_label <- function(x) squish(gsub("\\((\\d{4}|\\d\\.\\d{2}|[a-z])\\)", "", x))

# Values: "np" (not published) and "< 5" are suppressed -> NA. Anything else non-numeric is an error.
parse_value <- function(x) {
  x <- squish(x)
  suppressed <- is.na(x) | x %in% c("np", "< 5", "<5", "-")
  out <- suppressWarnings(as.numeric(x))
  bad <- !suppressed & is.na(out)
  if (any(bad)) stop("Unexpected values: ", paste(unique(x[bad]), collapse = ", "))
  out[suppressed] <- NA_real_
  out
}

# Finds the one sheet whose title (column 1, first rows) matches `title_pattern`.
# Returns the raw sheet (all text), its title and the data year (last 4-digit number in the title).
read_titled_sheet <- function(path, title_pattern, required = TRUE) {
  for (sheet in setdiff(readxl::excel_sheets(path), "Contents")) {
    raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text",
                              .name_repair = "unique_quiet")
    if (ncol(raw) == 0) next
    title <- squish(raw[[1]][seq_len(min(5, nrow(raw)))])
    title <- title[!is.na(title) & grepl(title_pattern, title)]
    if (length(title) == 1) {
      year <- as.integer(utils::tail(regmatches(title, gregexpr("(?<![0-9.])\\d{4}(?![0-9])", title, perl = TRUE))[[1]], 1))
      return(list(raw = raw, title = title, year = year, sheet = sheet))
    }
  }
  if (!required) return(NULL)
  stop("no sheet titled like '", title_pattern, "'")
}

# Turns a "State / Institution x measure columns" sheet into long form:
# institution_raw, label (group label and column label joined by " | "), value_raw.
# - Data rows are rows with a number (or np / < 5) in any column after the name columns.
# - The header is the last row with 2+ filled cells before the first data row (column labels),
#   plus the row above it (group labels, carried right until the next group).
# - Total, "% change" and non-university aggregate rows are dropped.
parse_institution_sheet <- function(raw) {
  is_val <- function(x) grepl("^-?[0-9.]+(E-?[0-9]+)?$|^np$|^< ?5$", squish(x), ignore.case = TRUE)
  cells <- as.matrix(raw)
  value_cell <- matrix(is_val(cells), nrow(cells))
  value_cell[, 1] <- FALSE
  first_data <- which(rowSums(value_cell) > 0)[1]

  filled <- rowSums(!is.na(cells[seq_len(first_data - 1), , drop = FALSE]))
  label_row <- max(which(filled >= 2))
  group_row <- label_row - 1

  labels <- squish(cells[label_row, ])
  groups <- squish(cells[group_row, ])
  first_value_col <- min(which(colSums(value_cell[first_data:nrow(cells), , drop = FALSE]) > 0))
  groups[seq_len(first_value_col - 1)] <- NA
  group_ffill <- groups
  for (j in seq_along(group_ffill)[-1]) if (is.na(group_ffill[j])) group_ffill[j] <- group_ffill[j - 1]

  col_label <- ifelse(is.na(labels), groups, labels)
  full_label <- ifelse(is.na(group_ffill) | col_label == group_ffill, col_label, paste(group_ffill, col_label, sep = " | "))
  measure_cols <- which(seq_along(col_label) >= first_value_col & !is.na(col_label))

  body <- cells[first_data:nrow(cells), , drop = FALSE]
  id <- body[, seq_len(first_value_col - 1), drop = FALSE]
  institution_raw <- squish(apply(id, 1, function(r) utils::tail(c(NA, stats::na.omit(r)), 1)))
  keep <- rowSums(matrix(is_val(body[, measure_cols]), nrow(body))) > 0 &
    !is.na(institution_raw) &
    !grepl("^total|^% change|non-university|non-table|table c|private universit", institution_raw, ignore.case = TRUE)

  tibble::tibble(
    institution_raw = rep(institution_raw[keep], times = length(measure_cols)),
    label           = rep(clean_label(full_label[measure_cols]), each = sum(keep)),
    value_raw       = as.vector(body[keep, measure_cols])
  )
}

# ---- Institution codes ----------------------------------------------------------
# Codes are printed only from 2025 ("Monash University (3035)"); earlier names are matched
# through the names printed with codes plus these older spellings.
institution_aliases <- tibble::tribble(
  ~name,                                                  ~institution_code,
  "Batchelor Institute of Indigenous Tertiary Education", "2246",
  "Central Queensland University",                        "2200",
  "CQUniversity",                                         "2200",
  "Curtin University of Technology",                      "2236",
  "Curtin University",                                    "2236",
  "The University of New South Wales",                    "3013",
  "University of New South Wales",                        "3013",
  "The University of Wollongong",                         "1058",
  "University of Wollongong",                             "1058",
  "Torrens University Australia Limited",                 "4449",
  "Torrens University Australia",                         "4449",
  "University of Sydney",                                 "3040",
  "The University of Sydney",                             "3040",
  "University of Ballarat",                               "2154",
  "Federation University Australia",                      "2154",
  "University of Divinity",                               "4331",
  "MCD University of Divinity",                           "4331",
  "Avondale University",                                  "2252",
  "University of Technology, Sydney",                     "3016",
  "University of Western Sydney",                         "3004"
)

# Adds institution_code and a standard institution name (latest name printed for that code).
add_institution_code <- function(df) {
  df <- dplyr::mutate(df, name = clean_label(institution_raw))
  coded <- df |>
    dplyr::filter(grepl("\\(\\d{4}\\)", institution_raw)) |>
    dplyr::distinct(name, institution_raw) |>
    dplyr::transmute(name, institution_code = sub("^.*\\((\\d{4})\\).*$", "\\1", institution_raw))
  lookup <- dplyr::bind_rows(coded, institution_aliases) |> dplyr::distinct()
  dup <- lookup$name[duplicated(lookup$name)]
  if (length(dup)) stop("Name maps to more than one code: ", paste(dup, collapse = "; "))

  df <- dplyr::left_join(df, lookup, by = "name", relationship = "many-to-one")
  missing <- unique(df$name[is.na(df$institution_code)])
  if (length(missing)) stop("No institution code for: ", paste(missing, collapse = "; "))

  latest <- df |>
    dplyr::arrange(dplyr::desc(year)) |>
    dplyr::distinct(institution_code, .keep_all = TRUE) |>
    dplyr::select(institution_code, institution = name)
  df |>
    dplyr::select(-name, -institution_raw) |>
    dplyr::left_join(latest, by = "institution_code", relationship = "many-to-one")
}

# Reads one table from every workbook in a folder: year, institution_raw, label, value_raw.
# required = FALSE skips workbooks that do not have the table (e.g. Table 5.9, 2025 only).
read_section_table <- function(folder, title_pattern, required = TRUE) {
  files <- list.files(folder, pattern = "\\.xlsx?$", full.names = TRUE)
  purrr::map(files, function(f) {
    tryCatch({
      s <- read_titled_sheet(f, title_pattern, required)
      if (is.null(s)) return(NULL)
      parse_institution_sheet(s$raw) |> dplyr::mutate(year = s$year, .before = 1)
    }, error = function(e) stop(basename(f), ": ", conditionMessage(e), call. = FALSE))
  }) |>
    purrr::list_rbind()
}
