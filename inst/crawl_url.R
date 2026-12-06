library(httr2)
library(rvest)
library(dplyr)
library(stringr)
library(purrr)
library(tibble)
library(cli)

# --- 1. Polite HTTP/1.1 Helper ---
fetch_html_safe <- function(url) {
  Sys.sleep(1.5)
  tryCatch({
    resp <- request(url) |>
      req_options(http_version = 2L) |>
      req_user_agent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36") |>
      req_retry(max_tries = 3, backoff = ~ 2) |>
      req_perform()

    resp_body_html(resp)
  }, error = function(e) {
    cli_alert_warning("Skipped {url}: {conditionMessage(e)}")
    NULL
  })
}

# --- 2. Resource Subpage -> <a class="file type-xlsx"> url ---
extract_xlsx_from_resource <- function(resource_url) {
  doc <- fetch_html_safe(resource_url)
  if (is.null(doc)) return(NA_character_)

  xlsx_links <- doc |>
    html_elements("a.file.type-xlsx, .file.type-xlsx a, a.file.type-xls, .file.type-xls a, a.file.type-xlsm, .file.type-xlsm a") |>
    html_attr("href") |>
    unique()

  if (length(xlsx_links) == 0) {
    cli_alert_warning("No excel link found on {resource_url}")
    return(NA_character_)
  } 

  resolved_urls <- xml2::url_absolute(xlsx_links, resource_url)
  cli_alert_success("Found {length(resolved_urls)} URL(s) on {resource_url}")

  resolved_urls
}

# --- 3. Annual Landing Page -> Resource Subpage urls ---
scrape_annual_page <- function(year, type) {
  type_slug <- tolower(type)
  page_url <- glue::glue(
    "https://www.education.gov.au/higher-education-statistics/{type_slug}-data/selected-higher-education-statistics-{year}-{type_slug}-data"
  )

  cli_alert_info("Crawling {year} {type}...")
  doc <- fetch_html_safe(page_url)
  if (is.null(doc)) return(tibble())

  # Match <h2> "Full Year Data" OR <h3> "Information and Excel Table"
  # Grab all <h2> and <h3> nodes, then match cleanly in R (handles nested tags & non-breaking spaces)
  all_headings <- doc |> html_elements("h2, h3")
  heading_texts <- str_squish(html_text2(all_headings))

  heading_nodes <-  all_headings[
      (html_name(all_headings) == "h2" & str_detect(heading_texts, regex("full year data|award course completion", ignore_case = TRUE))) |
      (html_name(all_headings) == "h3" & str_detect(heading_texts, regex("information and (?:excel\\s+)?table|pivot tables", ignore_case = TRUE)))
    ]

  if (length(heading_nodes) > 0) {
    # Cases where there are headings on page
    resource_pages <- map(heading_nodes, function(h) {
      siblings <- h |> html_elements(xpath = "following-sibling::*")
      # Stop when the next <h2> or <h3> heading appears
      next_heading_idx <- which(html_name(siblings) %in% c("h2", "h3"))[1]
      if (!is.na(next_heading_idx)) {
        siblings <- siblings[seq_len(next_heading_idx - 1)]
      }
      links <- siblings |> html_elements("a")
      tibble(
        section_name = str_squish(html_text2(links)),
        href           = html_attr(links, "href")
      )
    }) |> list_rbind()
  } else {
    # Cases where no heading on page
    links <- doc |>
      html_elements("div.field__item a")
    resource_pages <- tibble(
      section_name = str_squish(html_text2(links)),
      href           = html_attr(links, "href")
    )
  }

  if (nrow(resource_pages) == 0) {
    cli_alert_warning("No resource links found on {page_url}")
    return(tibble())
  }

  # Clean and resolve resource subpage urls
  resource_pages <- resource_pages |>
    filter(
      !is.na(href),
      section_name != "",
      !str_starts(href, "#|mailto:")
    ) |>
    mutate(resource_url = xml2::url_absolute(href, page_url)) |>
    distinct(resource_url, .keep_all = TRUE)

  if (nrow(resource_pages) == 0) {
    cli_alert_warning("No valid 2-hop resource subpages found on {page_url}")
    return(tibble())
  }

  # Execute Hop 2 on each resource subpage
  resource_pages |>
    mutate(url = map(resource_url, extract_xlsx_from_resource)) |>
    tidyr::unnest(url) |>
    filter(!is.na(url)) |>
    mutate(
      year           = as.integer(year),
      type           = str_to_title(type),
      section_name = section_name,
      url            = url
    )
}

# --- 4. Run Across 2004–2025 for Student & Staff ---
grid <- tidyr::expand_grid(
  year = 2004:2025,
  type = c("Student", "Staff")
)

raw_urls <- grid |>
  pmap(scrape_annual_page) |>
  list_rbind() |> 
  select(-href, -resource_url)

readr::write_csv(raw_urls, "data-raw/crawled_urls.csv")
