# Excel helpers.
source("R/utils/utils_text.R")

# Last standalone 4-digit number in a title.
year_from_title <- function(title) {
  years <- regmatches(title, gregexpr("(?<![0-9.])\\d{4}(?![0-9])", title, perl = TRUE))[[1]]
  as.integer(utils::tail(years, 1))
}

# Cells in top rows of each sheet (skips "Contents"): sheet -> text. Reuse for many lookups.
sheet_tops <- function(path, top_n = 5) {
  sheets <- setdiff(readxl::excel_sheets(path), "Contents")
  purrr::set_names(sheets) |>
    purrr::map(function(sheet) {
      top <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text",
                                n_max = top_n, .name_repair = "unique_quiet")
      squish(stats::na.omit(unlist(top, use.names = FALSE)))
    })
}

# Read the one sheet whose title matches all `patterns`.
# Returns list(raw, title, year, sheet); NULL if none and !required.
#   read_titled_sheet(path, "^Table 5\\.8")
read_titled_sheet <- function(path, patterns, fixed = FALSE, required = TRUE, tops = sheet_tops(path)) {
  sheets <- names(tops)
  titles <- vapply(tops, function(cells) {
    hit <- Reduce(`&`, lapply(patterns, function(p) grepl(p, cells, fixed = fixed)), rep(TRUE, length(cells)))
    c(cells[hit], NA_character_)[1]
  }, character(1))

  found <- which(!is.na(titles))
  if (length(found) > 1) {
    stop("More than one sheet titled like '", paste(patterns, collapse = "' + '"), "': ",
         paste(sheets[found], collapse = ", "), call. = FALSE)
  }
  if (length(found) == 0) {
    if (!required) return(NULL)
    stop("No sheet titled like '", paste(patterns, collapse = "' + '"), "'", call. = FALSE)
  }

  sheet <- sheets[found]
  raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text", .name_repair = "unique_quiet")
  list(raw = raw, title = unname(titles[found]), year = year_from_title(titles[found]), sheet = sheet)
}

# Sheet with a "HEP Code" header row: use it as names, keep rows with 4-digit code. All text.
read_hep_table <- function(path, sheet) {
  raw <- readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text", .name_repair = "unique_quiet")
  header_row <- which(raw[[1]] %in% "HEP Code")
  if (length(header_row) != 1) stop(basename(path), " [", sheet, "]: expected one 'HEP Code' header row", call. = FALSE)

  raw[-seq_len(header_row), ] |>
    stats::setNames(unlist(raw[header_row, ])) |>
    dplyr::filter(grepl("^\\d{4}$", `HEP Code`))
}
