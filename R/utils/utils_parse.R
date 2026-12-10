# Parsing helpers.
source("R/utils/utils_text.R")

# Text -> number. "np", "< 5", "-" become NA; other non-numbers error.
parse_value <- function(x) {
  x <- squish(x)
  suppressed <- is.na(x) | x %in% c("np", "< 5", "<5", "-")
  out <- suppressWarnings(as.numeric(x))
  bad <- !suppressed & is.na(out)
  if (any(bad)) stop("Unexpected values: ", paste(unique(x[bad]), collapse = ", "), call. = FALSE)
  out[suppressed] <- NA_real_
  out
}

# Map labels via named vector. Unknown label errors; `ignore` labels become NA.
#   map_labels("HECS HELP", c("HECS HELP" = "HECS-HELP"), "HELP type")  #> "HECS-HELP"
map_labels <- function(x, lookup, what, ignore = character()) {
  out <- unname(lookup[x])
  unknown <- unique(x[is.na(out) & !is.na(x) & !x %in% ignore])
  if (length(unknown)) stop("Unknown ", what, " labels: ", paste(unknown, collapse = "; "), call. = FALSE)
  out
}
