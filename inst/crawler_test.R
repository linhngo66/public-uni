library(httr2)
library(rvest)
library(dplyr)
library(stringr)
library(purrr)
library(tibble)

# 1. Define target page and fetch HTML (Hop 1)
year <- 2017
type <- "Student"
page_url <- "https://www.education.gov.au/higher-education-statistics/student-data/selected-higher-education-statistics-2017-student-data"

doc <- request(page_url) |>
  req_options(http_version = 2L) |> # Force HTTP/1.1 to bypass HTTP/2 framing error
  req_user_agent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36") |>
  req_retry(max_tries = 3, backoff = ~ 2) |>
  req_perform() |>
  resp_body_html()

# 2. Extract resource subpage links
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
      `Section Name` = str_squish(html_text2(links)),
      href           = html_attr(links, "href")
    )
  }) |> list_rbind()
} else {
  # Cases where no heading on page
  links <- doc |>
    html_elements("div.field__item a")
  resource_pages <- tibble(
    `Section Name` = str_squish(html_text2(links)),
    href           = html_attr(links, "href")
  )
}

# Continue directly to filtering and resolving resource URLs
resource_pages <- resource_pages |>
  filter(
    !is.na(href),
    `Section Name` != "",
    !str_starts(href, "#|mailto:"),
    !str_detect(href, "\\.xlsx?($|\\?)")
  ) |>
  mutate(resource_url = xml2::url_absolute(href, page_url)) |>
  distinct(resource_url, .keep_all = TRUE)

# 3. Visit each resource subpage and extract <a class="file type-xlsx"> links (Hop 2)
raw_urls <- resource_pages |>
  mutate(
    URL = map(resource_url, function(res_url) {
      Sys.sleep(1.5)
      res_doc <- request(res_url) |>
        req_options(http_version = 2L) |> # Force HTTP/1.1 to bypass HTTP/2 framing error
        req_user_agent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36") |>
        req_retry(max_tries = 3, backoff = ~ 2) |>
        req_perform() |>
        resp_body_html()

      xlsx_hrefs <- res_doc |>
        html_elements("a.file.type-xlsx, .file.type-xlsx a") |>
        html_attr("href") |>
        unique()

      if (length(xlsx_hrefs) == 0) return(NA_character_)
      xml2::url_absolute(xlsx_hrefs, res_url)
    })
  ) |>
  tidyr::unnest(URL) |>
  filter(!is.na(URL)) |>
  mutate(
    Year           = as.integer(year),
    Type           = type,
    `Section Name` = `Section Name`,
    URL            = URL
  )

print(raw_urls)