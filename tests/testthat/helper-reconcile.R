# Reconciliation helpers

read_fact <- function(name) {
  path <- file.path(root, "data", paste0(name, ".csv"))
  text_cols <- intersect(c("id", "institution_code"), names(readr::read_csv(path, n_max = 0, show_col_types = FALSE)))
  types <- do.call(readr::cols, stats::setNames(as.list(rep("c", length(text_cols))), text_cols))
  readr::read_csv(path, col_types = types, progress = FALSE, show_col_types = FALSE)
}

# no violating rows.
expect_no_rows <- function(df, rule) {
  shown <- utils::capture.output(print(utils::head(df, 10)))
  expect(nrow(df) == 0, paste(c(paste0(rule, ": ", nrow(df), " violating rows"), shown), collapse = "\n"))
}

# Sum by `by`. incomplete = a suppressed (NA) cell among those summed.
agg <- function(df, value, by) {
  df |>
    dplyr::summarise(incomplete = any(is.na(.data[[value]])),
                     value = sum(.data[[value]], na.rm = TRUE), .by = dplyr::all_of(by))
}

# Published vs perturbed totals, years in both only.
# status: missing (institution-year in one table only), incomplete (suppressed cell), flag (|z| > z_cut), ok.
reconcile <- function(published, perturbed, by, z_cut = 4) {
  years <- intersect(published$year, perturbed$year)
  published <- dplyr::filter(published, year %in% years)
  perturbed <- dplyr::filter(perturbed, year %in% years)
  covered <- dplyr::inner_join(dplyr::distinct(published, institution_code, year),
                               dplyr::distinct(perturbed, institution_code, year), by = c("institution_code", "year")) |>
    dplyr::mutate(covered = TRUE)

  dplyr::full_join(published, perturbed, by = by, suffix = c("_published", "_perturbed")) |>
    dplyr::left_join(covered, by = c("institution_code", "year")) |>
    dplyr::mutate(
      covered = dplyr::coalesce(covered, FALSE),
      dplyr::across(c(value_published, value_perturbed), \(x) dplyr::if_else(covered, dplyr::coalesce(x, 0), x)),
      dplyr::across(c(incomplete_published, incomplete_perturbed), \(x) dplyr::coalesce(x, FALSE)),
      diff = value_perturbed - value_published,
      rel_diff = diff / abs(value_published),
      status = dplyr::case_when(
        !covered                                    ~ "missing",
        incomplete_published | incomplete_perturbed ~ "incomplete",
        .default = "compared"
      )
    ) |>
    dplyr::mutate(
      z = diff / max(1.4826 * stats::median(abs(diff[status == "compared" & (value_published != 0 | value_perturbed != 0)])), 1e-9),
      .by = year
    ) |>
    dplyr::mutate(status = dplyr::if_else(status == "compared", dplyr::if_else(abs(z) > z_cut, "flag", "ok"), status)) |>
    dplyr::select(-covered)
}

# Perturbation is unbiased: over k ok rows of a group, sum(z) / sqrt(k) ~ N(0, 1).
bias <- function(rec, group, z_cut = 4, min_k = 3) {
  rec |>
    dplyr::filter(status == "ok") |>
    dplyr::summarise(k = dplyr::n(), mean_diff = mean(diff), bias_z = sum(z) / sqrt(k), .by = dplyr::all_of(group)) |>
    dplyr::filter(k >= min_k, abs(bias_z) > z_cut)
}

# Soft check: write non-ok rows and biased groups to tests/reconcile/, warn (not fail) if any.
report_reconcile <- function(name, rec, bias_groups = c("institution_code", "year")) {
  out <- file.path(root, "tests", "reconcile")
  dir.create(out, showWarnings = FALSE)
  bad <- dplyr::arrange(dplyr::filter(rec, status != "ok"), status, dplyr::desc(abs(z)))
  biased <- purrr::map(bias_groups, \(g) dplyr::mutate(bias(rec, g), group = g, value = as.character(.data[[g]]), .keep = "unused")) |>
    purrr::list_rbind()
  readr::write_csv(bad, file.path(out, paste0(name, ".csv")), na = "")
  readr::write_csv(biased, file.path(out, paste0(name, "_bias.csv")), na = "")

  counts <- table(factor(rec$status, c("ok", "flag", "missing", "incomplete")))
  if (nrow(bad) || nrow(biased)) {
    top <- utils::capture.output(print(utils::head(dplyr::filter(bad, status == "flag"), 5)))
    warning(paste(c(
      paste0(name, ": ", paste(names(counts), counts, sep = " ", collapse = ", "), ", biased groups ", nrow(biased),
             " -> tests/reconcile/", name, "*.csv"),
      if (any(bad$status == "flag")) top
    ), collapse = "\n"), call. = FALSE)
  }
  succeed()
}
