library(jsonlite)

if (!file.exists("_quarto.yml")) stop("Run from the site/ folder")

dbml_path <- "../schema/he_warehouse_docs.dbml"
out_dir <- "_generated"
dir.create(out_dir, showWarnings = FALSE)

json_path <- tempfile(fileext = ".json")
status <- system2("node", c("R/parse_dbml.js", shQuote(dbml_path), shQuote(json_path)))
if (status != 0) stop("Parsing the DBML failed. Run `npm install` in site/ first.")
dbml <- fromJSON(json_path, simplifyVector = FALSE)

table_names <- vapply(dbml$tables, `[[`, "", "name")
facts <- dbml$tables[startsWith(table_names, "fct_")]
fact_names <- vapply(facts, `[[`, "", "name")

dimensions <- list(
  "University" = list(same = "institution_code"),
  # cohort start year, not the reporting year
  "Year" = list(same = "year", different = "cohort_start_year"),
  "Gender" = list(same = "gender"),
  # detailed residence groups, not the citizenship groups
  "Citizenship" = list(same = "citizenship", different = "residence_status"),
  "Course level" = list(same = "detailed_course_level"),
  # in student load: field of the units taught, not of the student's course
  "Field of education" = list(same = "broad_field_of_education_primary", different = "broad_field_of_education"),
  "Attendance" = list(same = c("mode_of_attendance", "type_of_attendance")),
  # broad groups only
  "Liability status" = list(same = "detailed_liability_status", different = "broad_liability_status"),
  "Equity group" = list(same = "equity_group")
)

ref_target <- function(table, column) {
  for (r in dbml$refs) {
    ends <- vapply(r, function(e) paste(e$table, e$column), "")
    hit <- which(ends == paste(table, column))
    if (length(hit) == 1) {
      other <- r[[3 - hit]]$table
      if (startsWith(other, "dim_")) return(other)
    }
  }
  NA_character_
}

for (column in unlist(lapply(dimensions, `[[`, "same"))) {
  targets <- unique(na.omit(vapply(facts, function(t) {
    if (column %in% unlist(t$columns)) ref_target(t$name, column) else NA_character_
  }, "")))
  if (length(targets) > 1) {
    stop(column, " links to different lookup tables: ", paste(targets, collapse = ", "))
  }
}

meta <- read.csv("data/bus_matrix_meta.csv", stringsAsFactors = FALSE, na.strings = "")

missing <- setdiff(fact_names, meta$table)
extra <- setdiff(meta$table, fact_names)
if (length(missing)) stop("Missing from bus_matrix_meta.csv: ", paste(missing, collapse = ", "))
if (length(extra)) stop("Not in the DBML: ", paste(extra, collapse = ", "))
if (anyDuplicated(meta$table)) stop("Duplicate rows in bus_matrix_meta.csv")
bad_area <- setdiff(meta$area, c("Student", "Staff", "Research", "Finance"))
if (length(bad_area)) stop("Unknown area: ", paste(bad_area, collapse = ", "))
if (anyNA(meta$safe_to_add)) stop("safe_to_add is empty for: ", paste(meta$table[is.na(meta$safe_to_add)], collapse = ", "))

rows <- lapply(meta$table, function(name) {
  t <- facts[[match(name, fact_names)]]
  columns <- unlist(t$columns)

  grain <- regmatches(t$note, regexpr("\\*\\*Grain:\\*\\*[^\n]*", t$note))
  if (length(grain) == 0) stop(name, " has no **Grain:** line in its note")
  grain <- trimws(sub("\\*\\*Grain:\\*\\*", "", grain))
  short <- sub("^one row per ", "One ", grain)
  short <- trimws(sub("[.;(].*$", "", short))

  cells <- vapply(dimensions, function(d) {
    if (any(d$same %in% columns)) "same"
    else if (any(d$different %in% columns)) "different"
    else ""
  }, "")

  data.frame(
    table = name,
    grain = grain,
    short_grain = short,
    perturbed = grepl("**Perturbed.**", t$note, fixed = TRUE),
    as.list(cells),
    check.names = FALSE
  )
})
matrix <- do.call(rbind, rows)

matrix <- cbind(meta[c("table", "area", "safe_to_add")], matrix[-1])
override <- !is.na(meta$short_grain)
matrix$short_grain[override] <- meta$short_grain[override]

write.csv(matrix, file.path(out_dir, "bus_matrix.csv"), row.names = FALSE)
write.csv(
  data.frame(
    fact = sum(startsWith(table_names, "fct_")),
    lookup = sum(startsWith(table_names, "dim_"))
  ),
  file.path(out_dir, "table_counts.csv"),
  row.names = FALSE
)
