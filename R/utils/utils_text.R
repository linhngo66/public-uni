# Text helpers.

# Collapse whitespace (incl. line breaks in cells) and trim.
squish <- function(x) trimws(gsub("[[:space:]]+", " ", x))

# Drop footnote/code markers "(a)", "(1.03)", "(3035)"; keeps "(2021 SEIFA)".
clean_label <- function(x) squish(gsub("\\((\\d{4}|\\d+\\.\\d+|[a-z])\\)", "", x))

# "Monash University (3035)" -> institution_code "3035" (NA if none), institution "Monash University".
split_institution_code <- function(x) {
  has_code <- !is.na(x) & grepl("\\(\\d{4}\\)", x)
  tibble::tibble(
    institution_code = ifelse(has_code, sub("^.*\\((\\d{4})\\).*$", "\\1", x), NA_character_),
    institution      = clean_label(x)
  )
}
