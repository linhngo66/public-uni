path <- "data-raw/source/rbg.xlsx"

read_raw <- function(sheet) {
  readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text", .name_repair = "unique_quiet")
}

# ---- fct_research_block_grant -------------------------------------------------
raw <- read_raw("Table 2")
header_row <- which(raw[[1]] %in% "HEP Code")
rbg <- raw[-seq_len(header_row), ] |>
  stats::setNames(unlist(raw[header_row, ])) |>
  dplyr::filter(grepl("^\\d{4}$", `HEP Code`)) |>
  dplyr::transmute(
    institution_code = `HEP Code`,
    institution      = `HEP Name`,
    year             = as.integer(Year),
    state            = State,
    university_group = Cohort,
    program_code     = Program,
    amount_aud       = as.numeric(Amount)
  )

fct_research_block_grant <- rbg |>
  dplyr::select(institution_code, institution, year, program_code, amount_aud) |>
  dplyr::arrange(dplyr::desc(year), institution, program_code)

# ---- dim_rbg_program (Notes sheet: "Program names and details") ---------------
notes <- read_raw("Notes")
prog_header <- which(notes[[1]] %in% "RBG program names")
prog_end <- which(notes[[1]] %in% "Cohort details") - 1

dim_rbg_program <- notes[(prog_header + 1):prog_end, c(1, 3, 4, 5)] |>
  stats::setNames(c("program_name", "program_code", "years", "replaced_by")) |>
  dplyr::filter(!is.na(program_code)) |>
  dplyr::mutate(
    program_name = trimws(program_name, whitespace = "[\\h\\v]"),
    first_year   = as.integer(sub("^(\\d{4}).*$", "\\1", years)),
    last_year    = as.integer(dplyr::if_else(grepl("ongoing", years), NA_character_, sub("^.*(\\d{4})$", "\\1", years))),
    is_current   = replaced_by == "current",
    replaced_by  = dplyr::if_else(grepl("^[A-Z]+$", replaced_by), replaced_by, NA_character_)
  )

current_of <- function(code) {
  row <- dim_rbg_program[dim_rbg_program$program_code == code, ]
  if (row$is_current) return(code)
  if (is.na(row$replaced_by)) return(NA_character_)
  current_of(row$replaced_by)
}

dim_rbg_program <- dim_rbg_program |>
  dplyr::mutate(current_program = vapply(program_code, current_of, character(1))) |>
  dplyr::select(program_code, program_name, first_year, last_year, is_current, replaced_by, current_program)

readr::write_csv(fct_research_block_grant, "data/fct_research_block_grant.csv", na = "")
readr::write_csv(dim_rbg_program, "data/dim_rbg_program.csv", na = "")
