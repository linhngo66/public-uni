# Read full data behind Excel pivot tables (the pivot cache XML in the xlsx zip).

# ---- Internal ----

# Unzip only matching parts.
.unzip_parts <- function(xlsx_path, pattern, exdir) {
  parts <- utils::unzip(xlsx_path, list = TRUE)$Name
  wanted <- parts[grepl(pattern, parts)]
  if (length(wanted) > 0) utils::unzip(xlsx_path, files = wanted, exdir = exdir)
  wanted
}

.read_part <- function(dir, part) {
  xml2::read_xml(file.path(dir, part)) |> xml2::xml_ns_strip()
}

# Attribute by local name (r:id keeps prefix after ns_strip).
.attr_local <- function(nodes, local_name) {
  purrr::map_chr(nodes, function(n) {
    a <- xml2::xml_attrs(n)
    hit <- a[sub("^.*:", "", names(a)) == local_name]
    if (length(hit) == 0) NA_character_ else unname(hit[[1]])
  })
}

# Relationship target -> part path.
.resolve_target <- function(owner_part, target) {
  if (startsWith(target, "/")) return(sub("^/", "", target))
  segs <- c(strsplit(dirname(owner_part), "/")[[1]], strsplit(target, "/")[[1]])
  out <- character()
  for (s in segs) {
    if (s == "..") out <- utils::head(out, -1)
    else if (s != "." && s != "") out <- c(out, s)
  }
  paste(out, collapse = "/")
}

# Relationships of a part.
.read_rels <- function(dir, owner_part) {
  rels_part <- file.path(dirname(owner_part), "_rels", paste0(basename(owner_part), ".rels"))
  if (!file.exists(file.path(dir, rels_part))) {
    return(tibble::tibble(id = character(), target = character(), type = character()))
  }
  rel <- xml2::xml_find_all(.read_part(dir, rels_part), ".//Relationship")
  tibble::tibble(
    id = xml2::xml_attr(rel, "Id"),
    target = purrr::map_chr(xml2::xml_attr(rel, "Target"), \(t) .resolve_target(owner_part, t)),
    type = basename(xml2::xml_attr(rel, "Type"))
  )
}

# Declared column type (keeps codes like "0101" as text).
.field_type <- function(field) {
  si <- xml2::xml_find_first(field, "./sharedItems")
  flag <- function(name, default) {
    v <- xml2::xml_attr(si, name)
    if (is.na(v)) default else v %in% c("1", "true")
  }
  has_string <- flag("containsString", TRUE)
  has_number <- flag("containsNumber", FALSE)
  has_date   <- flag("containsDate", FALSE)
  mixed      <- flag("containsMixedTypes", FALSE)
  if (mixed || has_string) return("character")
  if (has_number && flag("containsInteger", FALSE)) return("integer")
  if (has_number) return("double")
  if (has_date) return("date")
  "character"
}

# Records via one regex pass (much faster than xml2 on big caches).
.read_records <- function(path) {
  txt <- readChar(path, file.size(path), useBytes = TRUE)
  Encoding(txt) <- "UTF-8"
  m <- stringi::stri_match_all_regex(txt, '<([xnsbdme])(?: v="([^"]*)")? */>|(</r>)')[[1]]
  rm(txt)

  is_end <- !is.na(m[, 4])
  row <- cumsum(is_end) - is_end + 1L          # row number of each match
  cell <- !is_end
  row <- row[cell]
  tag <- m[cell, 2]
  val <- m[cell, 3]

  # Undo XML escaping
  esc <- which(!is.na(val) & grepl("&", val, fixed = TRUE))
  if (length(esc) > 0) {
    u <- unique(val[esc])
    decoded <- purrr::map_chr(u, \(v) xml2::xml_text(xml2::read_xml(paste0("<a>", v, "</a>"))))
    val[esc] <- decoded[match(val[esc], u)]
  }

  list(
    tag = tag,
    val = val,
    row = row,
    col = sequence(tabulate(row, nbins = sum(is_end))),   # position within row
    n_rows = sum(is_end)
  )
}

.convert <- function(x, type) {
  switch(type,
    integer = as.integer(x),
    double = as.numeric(x),
    date = as.Date(substr(x, 1, 10)),
    x
  )
}


# ---- Exported ----

# One row per pivot cache in a workbook.
list_pivot_caches <- function(xlsx_path) {
  stopifnot(file.exists(xlsx_path))
  dir <- tempfile("xlsx_")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)

  .unzip_parts(
    xlsx_path,
    "^xl/(workbook\\.xml|_rels/|worksheets/_rels/|pivotTables/|pivotCache/.*Definition|pivotCache/_rels/)",
    dir
  )

  def_parts <- list.files(file.path(dir, "xl", "pivotCache"), pattern = "^pivotCacheDefinition\\d+\\.xml$")
  if (length(def_parts) == 0) {
    message("No pivot caches found in ", basename(xlsx_path))
    return(tibble::tibble())
  }
  def_parts <- file.path("xl/pivotCache", def_parts)

  wb <- .read_part(dir, "xl/workbook.xml")
  sheet_nodes <- xml2::xml_find_all(wb, ".//sheets/sheet")
  wb_rels <- .read_rels(dir, "xl/workbook.xml")
  sheets <- tibble::tibble(sheet_name = xml2::xml_attr(sheet_nodes, "name"), id = .attr_local(sheet_nodes, "id")) |>
    dplyr::left_join(wb_rels, by = "id") |>
    dplyr::select(sheet_name, sheet_part = target)

  pt_parts <- list.files(file.path(dir, "xl", "pivotTables"), pattern = "^pivotTable\\d+\\.xml$")
  pivot_tables <- purrr::map_dfr(file.path("xl/pivotTables", pt_parts), function(pt) {
    cache_rel <- .read_rels(dir, pt) |> dplyr::filter(type == "pivotCacheDefinition")
    tibble::tibble(
      pt_part = pt,
      pivot_table = xml2::xml_attr(.read_part(dir, pt), "name"),
      def_part = if (nrow(cache_rel) > 0) cache_rel$target[1] else NA_character_
    )
  })
  if (nrow(pivot_tables) > 0) {
    sheet_of_pt <- purrr::map_dfr(sheets$sheet_part, function(sp) {
      .read_rels(dir, sp) |>
        dplyr::filter(type == "pivotTable") |>
        dplyr::transmute(pt_part = target, sheet_part = sp)
    }) |>
      dplyr::left_join(sheets, by = "sheet_part")
    pivot_tables <- pivot_tables |>
      dplyr::left_join(sheet_of_pt, by = "pt_part") |>
      dplyr::mutate(label = dplyr::if_else(is.na(sheet_name), pivot_table, paste0(sheet_name, "!", pivot_table)))
  }

  purrr::map_dfr(def_parts, function(dp) {
    def <- .read_part(dir, dp)
    fields <- xml2::xml_find_all(def, ".//cacheFields/cacheField")
    db_field <- xml2::xml_attr(fields, "databaseField")
    field_names <- xml2::xml_attr(fields, "name")[is.na(db_field) | db_field != "0"]
    src <- xml2::xml_find_first(def, ".//cacheSource/worksheetSource")
    source <- if (is.na(src)) {
      NA_character_
    } else {
      nm <- xml2::xml_attr(src, "name")
      if (!is.na(nm)) nm else paste0(xml2::xml_attr(src, "sheet"), "!", xml2::xml_attr(src, "ref"))
    }
    recs <- .read_rels(dir, dp) |> dplyr::filter(type == "pivotCacheRecords")
    used_by <- if (nrow(pivot_tables) > 0) pivot_tables$label[pivot_tables$def_part %in% dp] else character()

    tibble::tibble(
      cache_index = as.integer(gsub("\\D", "", basename(dp))),
      pivot_tables = paste(used_by, collapse = "; "),
      source = source,
      n_records = as.integer(xml2::xml_attr(def, "recordCount")),
      n_fields = length(field_names),
      fields = list(field_names),
      has_records = nrow(recs) > 0,
      definition_part = dp,
      records_part = if (nrow(recs) > 0) recs$target[1] else NA_character_
    )
  }) |>
    dplyr::arrange(cache_index)
}

# One cache as a tibble. `cache` = cache_index or pivot table name.
get_pivot_data <- function(xlsx_path, cache = 1) {
  caches <- list_pivot_caches(xlsx_path)
  if (nrow(caches) == 0) stop("No pivot caches in ", basename(xlsx_path))

  sel <- if (is.numeric(cache)) {
    caches |> dplyr::filter(cache_index == cache)
  } else {
    caches |> dplyr::filter(purrr::map_lgl(strsplit(pivot_tables, "; "), \(p) any(p == cache | sub("^.*!", "", p) == cache)))
  }
  if (nrow(sel) != 1) {
    stop("Cache '", cache, "' not found. Available: ",
         paste0(caches$cache_index, " (", caches$pivot_tables, ")", collapse = ", "))
  }
  if (!sel$has_records) {
    stop("Cache ", sel$cache_index, " has no saved records: the workbook was saved ",
         "without pivot data ('Save source data with file' was off).")
  }

  dir <- tempfile("xlsx_")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  utils::unzip(xlsx_path, files = c(sel$definition_part, sel$records_part), exdir = dir)

  # Fields; skip calculated ones (not in records)
  fields <- xml2::xml_find_all(.read_part(dir, sel$definition_part), ".//cacheFields/cacheField")
  db_field <- xml2::xml_attr(fields, "databaseField")
  fields <- fields[is.na(db_field) | db_field != "0"]
  col_names <- xml2::xml_attr(fields, "name")
  col_types <- purrr::map_chr(fields, .field_type)
  lookups <- purrr::map(fields, function(f) {
    items <- xml2::xml_children(xml2::xml_find_first(f, "./sharedItems"))
    if (length(items) == 0) return(NULL)
    v <- xml2::xml_attr(items, "v")
    v[xml2::xml_name(items) == "m"] <- NA_character_
    v
  })
  n_cols <- length(col_names)

  # <x> = shared-item index, <m/> = missing
  rec <- .read_records(file.path(dir, sel$records_part))
  n_rows <- rec$n_rows
  if (any(rec$col > n_cols) || length(rec$tag) != n_rows * n_cols) {
    warning("Some rows do not have one cell per field; missing cells are left empty.")
  }
  ok <- rec$col <= n_cols
  mat <- matrix(NA_character_, nrow = n_rows, ncol = n_cols)
  mat[cbind(rec$row[ok], rec$col[ok])] <- rec$val[ok]
  tag_mat <- matrix(NA_character_, nrow = n_rows, ncol = n_cols)
  tag_mat[cbind(rec$row[ok], rec$col[ok])] <- rec$tag[ok]
  rm(rec)

  # Index -> value
  for (j in seq_len(n_cols)) {
    idx <- which(tag_mat[, j] == "x")
    if (length(idx) > 0) mat[idx, j] <- lookups[[j]][as.integer(mat[idx, j]) + 1L]
  }
  mat[tag_mat == "m"] <- NA_character_

  colnames(mat) <- col_names
  df <- tibble::as_tibble(mat, .name_repair = "unique")
  df[] <- purrr::map2(df, col_types, .convert)

  if (!is.na(sel$n_records) && nrow(df) != sel$n_records) {
    warning("Read ", nrow(df), " rows but the cache declares ", sel$n_records, ".")
  }
  df
}

# Stack editions (cache 1, clean names, `cols`). Overlap year comes from newest edition.
read_pivot_editions <- function(paths, cols = dplyr::everything()) {
  editions <- purrr::map(paths, function(p) {
    get_pivot_data(p, cache = 1) |>
      janitor::clean_names() |>
      dplyr::select({{ cols }})
  })
  newest <- vapply(editions, function(d) max(d$year), numeric(1))
  editions <- editions[order(newest)]

  purrr::imap(editions, function(d, i) {
    later_years <- unlist(lapply(editions[-seq_len(i)], function(n) unique(n$year)))
    d[!d$year %in% later_years, ]
  }) |>
    dplyr::bind_rows()
}
