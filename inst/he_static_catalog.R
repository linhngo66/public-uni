library(httr2)
library(readxl)
library(dplyr)
library(stringr)
library(purrr)
library(tibble)
library(cli)

crawled_urls <- readr::read_csv("data-raw/crawled_urls.csv", show_col_types = FALSE)

test_ids <- tribble(
  ~download_id, ~note,
  # --- Student ---
  "1794",  "2004 Student summary – numbers",
  "1806",  "2004 Indigenous",
  "1786",  "2005 Appendix 1 – OUA",
  "1790",  "2005 Appendix 4a – Attrition",
  "1737",  "2006 Student summary tables",
  "1718",  "2007 Summary – Private providers",
  "1695",  "2008 All students",
  "2057",  "2008 Appendix 5 – Equity performance",
  "2044",  "2009 Overseas students",
  "1673",  "2010 List of HE providers",
  "1632",  "2011 Special courses",
  "1571",  "2012 Ethnicity related data",
  "2355",  "2013 Appendix 4 – Attrition",
  "2876",  "2014 Appendix 6 – Private unis / NUHEIs",
  "3023",  "2015 First half year summary",
  "3374",  "2015 Appendix 7 – Student-staff ratios",
  "3376",  "2015 Award course completions",
  # --- Staff ---
  "1598",  "2008 Staff FTE",
  "1603",  "2009 Staff Appendix 2 – AOU",
  "1584",  "2011 Staff indigenous",
  "2435",  "2014 Staff highest qualification",
  "3457",  "2016 Staff numbers",
  "3951",  "2017 Staff Appendix 2 – SSR",
  "4359",  "2018 Staff FTE (xlsm)",
  "10381", "2020 Staff Appendix 2 – SSR (xlsx)",
  "13196", "2021 Staff Pivot Table",
  "17046", "2022 Staff highest qualification",
  "18077", "2023 Staff Summary Time Series",
  "18073", "2023 Staff First Nations",
  "18777", "2024 Staff Appendix 1 – Actual FTE",
  "20237", "2025 Staff numbers"
)

test_sample <- crawled_urls |>
  mutate(download_id = str_match(url, "/download/(\\d+)/")[, 2]) |>
  inner_join(test_ids, by = "download_id")

missing_ids <- setdiff(test_ids$download_id, test_sample$download_id)
if (length(missing_ids)) cli_alert_warning("Test IDs not found in crawled_urls: {missing_ids}")

# Regex patterns accounting for optional "Table", "Section", or "Appendix" prefixes
code_core_rx <- "(?:(?:Table|Section|Appendix)\\s+)?[A-Za-z0-9]+(?:\\.[0-9]+)*[a-zA-Z]?"
id_only_rx   <- paste0("^", code_core_rx, "$")
combined_rx  <- paste0("^", code_core_rx, "\\s*[:\\-–]\\s*.+")
prefix_rx    <- paste0("^", code_core_rx, "(?=\\s*[:\\-–])")
strip_rx     <- paste0("^", code_core_rx, "\\s*[:\\-–]\\s*")

test_results <- list()

for (i in seq_len(nrow(test_sample))) {
  row <- test_sample[i, ]
  url <- row$url
  cli_alert_info("[{i}/{nrow(test_sample)}] Testing {row$year} {row$type} - {row$section_name}")

  # 1. Download to neutral temp file & detect .xlsx vs .xls via magic bytes
  raw_tmp <- tempfile()
  Sys.sleep(1.5)

  resp <- tryCatch({
    request(url) |>
      req_options(http_version = 2L, dns_cache_timeout = 3600L) |>
      req_user_agent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36") |>
      req_retry(max_tries = 3, backoff = ~ 2) |>
      req_perform(path = raw_tmp)
  }, error = function(e) {
    cli_alert_warning("Download failed: {conditionMessage(e)}")
    NULL
  })

  if (is.null(resp) || !file.exists(raw_tmp) || file.info(raw_tmp)$size < 100) next

  magic <- readBin(raw_tmp, what = "raw", n = 4)
  is_xlsx <- identical(magic, as.raw(c(0x50, 0x4b, 0x03, 0x04)))
  is_xls  <- identical(magic, as.raw(c(0xd0, 0xcf, 0x11, 0xe0)))

  if (!is_xlsx && !is_xls) {
    preview <- readChar(raw_tmp, nchars = 120, useBytes = TRUE)
    cli_alert_warning("Not a valid Excel file ({url}). Starts with: {str_squish(preview)}")
    unlink(raw_tmp)
    next
  }

  tmp_file <- paste0(raw_tmp, if (is_xlsx) ".xlsx" else ".xls")
  file.rename(raw_tmp, tmp_file)

  # 2. Read Sheet 1 and pad up to Columns A, B, C safely
  sheets <- excel_sheets(tmp_file)
  raw_sheet1 <- read_excel(tmp_file, sheet = 1, col_names = FALSE, .name_repair = "minimal")

  n_rows <- nrow(raw_sheet1)
  col_a <- if (ncol(raw_sheet1) >= 1) str_squish(as.character(raw_sheet1[[1]])) else rep(NA_character_, n_rows)
  col_b <- if (ncol(raw_sheet1) >= 2) str_squish(as.character(raw_sheet1[[2]])) else rep(NA_character_, n_rows)
  col_c <- if (ncol(raw_sheet1) >= 3) str_squish(as.character(raw_sheet1[[3]])) else rep(NA_character_, n_rows)

  # 3. Parse all 5 index formats:
  #    - 2-column: (Col A = ID, Col B = Title) OR (Col B = ID, Col C = Title)
  #    - 1-column: Combined "ID: Title" in Col B, Col C, or Col A
  parsed <- tibble(col_a = col_a, col_b = col_b, col_c = col_c) |>
    mutate(
      layout_type = case_when(
        # 2-column AB: Col A is standalone ID & Col B has title text
        !is.na(col_a) & str_detect(col_a, regex(id_only_rx, ignore_case = TRUE)) &
          !is.na(col_b) & col_b != "" & !str_detect(col_b, regex(id_only_rx, ignore_case = TRUE)) ~ "2col_AB",

        # 2-column BC: Col B is standalone ID & Col C has title text
        !is.na(col_b) & str_detect(col_b, regex(id_only_rx, ignore_case = TRUE)) &
          !is.na(col_c) & col_c != "" & !str_detect(col_c, regex(id_only_rx, ignore_case = TRUE)) ~ "2col_BC",

        # 1-column combined in B or C
        !is.na(col_b) & str_detect(col_b, regex(combined_rx, ignore_case = TRUE)) ~ "1col_B",
        !is.na(col_c) & str_detect(col_c, regex(combined_rx, ignore_case = TRUE)) ~ "1col_C",
        TRUE ~ NA_character_
      ),
      table_id = case_when(
        layout_type == "2col_AB" ~ col_a,
        layout_type == "2col_BC" ~ col_b,
        layout_type == "1col_B"  ~ str_squish(str_extract(col_b, regex(prefix_rx, ignore_case = TRUE))),
        layout_type == "1col_C"  ~ str_squish(str_extract(col_c, regex(prefix_rx, ignore_case = TRUE))),
        TRUE ~ NA_character_
      ),
      table_name = case_when(
        layout_type == "2col_AB" ~ col_b,
        layout_type == "2col_BC" ~ col_c,
        layout_type == "1col_B"  ~ str_squish(str_remove(col_b, regex(strip_rx, ignore_case = TRUE))),
        layout_type == "1col_C"  ~ str_squish(str_remove(col_c, regex(strip_rx, ignore_case = TRUE))),
        TRUE ~ NA_character_
      )
    ) |>
    filter(!is.na(layout_type)) |>
    mutate(
      year         = row$year,
      type         = row$type,
      section      = row$section_name,
      layout_type  = layout_type,
      table_id     = table_id,
      table_name   = table_name,
      total_sheets = length(sheets),
      url          = url
    )

  cli_alert_success("Captured {nrow(parsed)} rows [{paste(unique(parsed$layout_type), collapse = ', ')}] from {basename(url)}")
  test_results[[i]] <- parsed

  unlink(tmp_file)
}

final_test_df <- list_rbind(test_results) |>
  select(table_id, table_name, year, type, section, url)
print(final_test_df, n = 50)