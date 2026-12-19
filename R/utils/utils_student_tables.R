source("R/utils/utils_text.R")
source("R/utils/utils_excel.R")
source("R/utils/utils_parse.R")

nuhep_name <- "Non-University Higher Education Providers"

# State per row, from state header cells
row_states <- function(id, is_nuhep, has_value) {
  states <- c("New South Wales", "Victoria", "Queensland", "Western Australia", "South Australia",
              "Tasmania", "Northern Territory", "Australian Capital Territory", "Multi-State")
  out <- rep(NA_character_, nrow(id))
  current <- NA_character_
  closed <- FALSE
  for (i in seq_len(nrow(id))) {
    header <- intersect(clean_label(id[i, ]), states)
    if (length(header)) {
      current <- header[1]
      closed <- FALSE
    } else if (closed && has_value[i]) {
      current <- states[match(current, states) + 1]
      closed <- FALSE
    }
    out[i] <- current
    if (is_nuhep[i]) closed <- TRUE
  }
  out
}

# Institution x measure sheet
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

  id <- cells[, seq_len(first_value_col - 1), drop = FALSE]
  institution_raw <- squish(apply(id, 1, function(r) utils::tail(c(NA, stats::na.omit(r)), 1)))
  is_nuhep <- grepl("non-university|non-table", institution_raw, ignore.case = TRUE)
  institution_raw[is_nuhep] <- nuhep_name
  has_value <- rowSums(matrix(is_val(cells[, measure_cols]), nrow(cells))) > 0
  state <- row_states(id, is_nuhep, has_value)
  keep <- seq_len(nrow(cells)) >= first_data & has_value &
    !is.na(institution_raw) &
    !grepl("^total|^% change", institution_raw, ignore.case = TRUE)
  dup <- state[keep & is_nuhep][duplicated(state[keep & is_nuhep])]
  if (length(dup)) stop("More than one NUHEP row for state: ", paste(unique(dup), collapse = "; "), call. = FALSE)

  tibble::tibble(
    institution_raw = rep(institution_raw[keep], times = length(measure_cols)),
    state           = rep(state[keep], times = length(measure_cols)),
    label           = rep(clean_label(full_label[measure_cols]), each = sum(keep)),
    value_raw       = as.vector(cells[keep, measure_cols])
  )
}

# One table from every workbook in `folder`. required = FALSE skips workbooks without it.
read_section_table <- function(folder, title_pattern, required = TRUE) {
  files <- list.files(folder, pattern = "\\.xlsx?$", full.names = TRUE)
  purrr::map(files, function(f) {
    tryCatch({
      s <- read_titled_sheet(f, title_pattern, required = required)
      if (is.null(s)) return(NULL)
      parse_institution_sheet(s$raw) |> dplyr::mutate(year = s$year, .before = 1)
    }, error = function(e) stop(basename(f), ": ", conditionMessage(e), call. = FALSE))
  }) |>
    purrr::list_rbind()
}

# ---- Section 16 (equity) ----

# Keep `by` combos with a non-zero National value (drops unused SEIFA editions).
keep_published_series <- function(df, national, by, value_col) {
  v <- national[[value_col]]
  published <- dplyr::distinct(national[!is.na(v) & v != "0", by, drop = FALSE])
  dplyr::semi_join(df, published, by = by)
}

# Clean label; "Total Domestic" -> "All domestic students".
standardise_equity_group <- function(label) {
  label <- clean_label(label)
  dplyr::if_else(label == "Total Domestic", "All domestic students", label)
}
