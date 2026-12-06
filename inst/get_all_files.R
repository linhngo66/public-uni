library(httr2)
library(stringr)
library(purrr)
library(cli)
library(readr)

# 1. Function to download and save a single URL into `data/`
download_excel <- function(url, out_dir = "data") {
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  raw_tmp <- tempfile()
  on.exit(unlink(raw_tmp), add = TRUE)

  Sys.sleep(1.5)
  resp <- tryCatch({
    request(url) |>
      req_options(http_version = 2L, dns_cache_timeout = 3600L) |>
      req_user_agent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36") |>
      req_retry(max_tries = 3, backoff = ~ 2) |>
      req_perform(path = raw_tmp)
  }, error = function(e) {
    cli_alert_warning("Failed: {url}")
    NULL
  })

  if (is.null(resp) || !file.exists(raw_tmp) || file.info(raw_tmp)$size < 100) return(NA_character_)

  # Detect true extension (.xlsx vs .xls) from magic bytes
  magic <- readBin(raw_tmp, what = "raw", n = 4)
  ext <- if (identical(magic, as.raw(c(0x50, 0x4b, 0x03, 0x04)))) ".xlsx"
         else if (identical(magic, as.raw(c(0xd0, 0xcf, 0x11, 0xe0)))) ".xls"
         else return(NA_character_)

  # Extract clean filename from Content-Disposition or URL slug
  cd <- resp_header(resp, "content-disposition")
  raw_name <- if (!is.null(cd) && str_detect(cd, "filename=")) {
    str_match(cd, 'filename="?([^";]+)"?')[, 2]
  } else if (str_detect(url, "/document/xlsx?$")) {
    str_match(url, "/download/[0-9]+/([^/]+)/")[, 2]
  } else {
    basename(str_remove(url, "\\?.*$"))
  }

  stem <- raw_name |>
    str_remove("\\.xlsx?$") |>
    str_replace_all("[^A-Za-z0-9._-]+", "_")

  dest_path <- file.path(out_dir, paste0(stem, ext))
  file.copy(raw_tmp, dest_path, overwrite = TRUE)
  cli_alert_success("Saved: {.path {dest_path}}")
  dest_path
}

# 2. Pull the URL column as a list and download all files
url_list <- raw_urls |> 
  filter(year >= 2015) |> 
  pull(url)
saved_files <- map_chr(url_list, download_excel)
