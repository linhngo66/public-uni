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
  "Non-Award/Microcredentials", "Non-Award/Microcredentials", # applied to all years with Non-Award
  "Not provided",               "Not provided"
)

readr::write_csv(dim_course_level, "data/dim_course_level.csv")
