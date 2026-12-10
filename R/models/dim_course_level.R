# dim_course_level: detailed course level and its broad level.
# Grain: detailed_course_level.
# Source: hard-coded, values as in the pivot facts.

# ==== GOLD ====
dim_course_level <- tibble::tribble(
  ~detailed_course_level,       ~broad_course_level,
  "Postgraduate research",      "Postgraduate",
  "Postgraduate other",         "Postgraduate",
  "Bachelor",                   "Undergraduate",
  "Undergraduate other",        "Undergraduate",
  "Enabling",                   "Enabling",
  "Non-Award",                  "Non-Award",                  # to 2020 (enrolments) / 2023 (load)
  "Non-Award/Microcredentials", "Non-Award/Microcredentials", # from 2021 (enrolments) / 2024 (load)
  "Not provided",               "Not provided"
)

readr::write_csv(dim_course_level, "data/dim_course_level.csv")
