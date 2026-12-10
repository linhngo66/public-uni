# dim_rbg_program: Research Block Grant programs, with the program that replaced each.
# Grain: program_code.
# Source: rbg.xlsx, sheet "Notes", block "RBG program names".

# ==== BRONZE: read program block ====
notes <- readxl::read_excel("data-raw/source/rbg.xlsx", sheet = "Notes", col_names = FALSE,
                            col_types = "text", .name_repair = "unique_quiet")
prog_header <- which(notes[[1]] %in% "RBG program names")
prog_end    <- which(notes[[1]] %in% "Cohort details") - 1

bronze <- notes[(prog_header + 1):prog_end, c(1, 3, 4, 5)] |>
  stats::setNames(c("program_name", "program_code", "years", "replaced_by")) |>
  dplyr::filter(!is.na(program_code))

# ==== SILVER: parse years and replacement ====
silver <- bronze |>
  dplyr::mutate(
    program_name = trimws(program_name, whitespace = "[\\h\\v]"),
    first_year   = as.integer(sub("^(\\d{4}).*$", "\\1", years)),
    last_year    = as.integer(dplyr::if_else(grepl("ongoing", years), NA_character_, sub("^.*(\\d{4})$", "\\1", years))),
    is_current   = replaced_by == "current",
    replaced_by  = dplyr::if_else(grepl("^[A-Z]+$", replaced_by), replaced_by, NA_character_)
  )

# ==== GOLD ====
# Follow replaced_by until a current program (NA if the chain ends).
current_of <- function(code) {
  row <- silver[silver$program_code == code, ]
  if (row$is_current) return(code)
  if (is.na(row$replaced_by)) return(NA_character_)
  current_of(row$replaced_by)
}

dim_rbg_program <- silver |>
  dplyr::mutate(current_program = vapply(program_code, current_of, character(1))) |>
  dplyr::select(program_code, program_name, first_year, last_year, is_current, replaced_by, current_program)

readr::write_csv(dim_rbg_program, "data/dim_rbg_program.csv", na = "")
