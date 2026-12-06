library(httr2)
library(xml2)
library(dplyr)
library(readr)

# 1. Download the workbook
url <- "https://www.education.gov.au/download/20797/perturbed-student-enrolments-pivot-table-2025/46112/document/xlsx"
raw_xlsx <- tempfile(fileext = ".xlsx")

request(url) |>
  req_user_agent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36") |>
  req_timeout(120) |>
  req_perform(path = raw_xlsx)

cache_index = 1

# 2. Fast PivotCache XML extractor
extract_pivot_cache_fast <- function(xlsx_path, cache_index = 1) {
  tmp <- tempfile()
  unzip(raw_xlsx, exdir = tmp)
  
  def_file <- file.path(tmp, "xl", "pivotCache", paste0("pivotCacheDefinition", cache_index, ".xml"))
  rec_file <- file.path(tmp, "xl", "pivotCache", paste0("pivotCacheRecords", cache_index, ".xml"))
  
  # Parse column definitions and shared lookup dictionaries
  def_xml <- read_xml(def_file) |> xml_ns_strip()
  fields <- xml_find_all(def_xml, ".//cacheField")
  col_names <- xml_attr(fields, "name")
  n_cols <- length(col_names)
  
  lookups <- lapply(fields, function(f) {
    items <- xml_children(xml_find_first(f, "./sharedItems"))
    if (length(items) == 0) return(NULL)
    xml_attr(items, "v")
  })
  
  # Parse records XML
  rec_xml <- read_xml(rec_file) |> xml_ns_strip()
  records <- xml_find_all(rec_xml, ".//r")
  n_rows <- length(records)
  
  # Extract all cell tags and values in one vectorized pass
  all_cells <- xml_children(records)
  tags <- xml_name(all_cells)
  vals <- xml_attr(all_cells, "v")
  
  # Map missing tags (<m/>) to NA
  vals[tags == "m"] <- NA_character_
  
  # Reshape into a matrix (rows x cols) assuming fixed column count per <r>
  if (length(all_cells) == n_rows * n_cols) {
    mat <- matrix(vals, nrow = n_rows, ncol = n_cols, byrow = TRUE)
    tag_mat <- matrix(tags, nrow = n_rows, ncol = n_cols, byrow = TRUE)
    
    # Resolve shared item indices (<x v="..."/>) column by column
    for (j in seq_len(n_cols)) {
      if (!is.null(lookups[[j]])) {
        idx_rows <- which(tag_mat[, j] == "x")
        if (length(idx_rows) > 0) {
          mat[idx_rows, j] <- lookups[[j]][as.integer(mat[idx_rows, j]) + 1L]
        }
      }
    }
    df <- as.data.frame(mat, stringsAsFactors = FALSE)
    names(df) <- col_names
  } else {
    # Fallback if rows have ragged/omitted cells
    rows <- lapply(records, function(r) {
      cells <- xml_children(r)
      c_tags <- xml_name(cells)
      c_vals <- xml_attr(cells, "v")
      vapply(seq_along(cells), function(j) {
        if (c_tags[j] == "x") lookups[[j]][as.integer(c_vals[j]) + 1L]
        else if (c_tags[j] == "m") NA_character_
        else c_vals[j]
      }, character(1))
    })
    df <- as.data.frame(do.call(rbind, rows), stringsAsFactors = FALSE)
    names(df) <- col_names
  }
  
  # Automatically infer numeric, integer, and date column types
  as_tibble(df) |> type_convert()
}

# 3. Extract the dataset
enrolments <- extract_pivot_cache_fast(raw_xlsx)

glimpse(enrolments)