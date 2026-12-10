# dim_gender: gender categories in student and staff tables.
# Grain: gender.
# Source: hard-coded. Years as found in the pivot facts (student 2016-2025, staff 2017-2025).

# ==== GOLD ====
dim_gender <- tibble::tribble(
  ~gender,                              ~label_history,
  "Male",                               "Published as \"Males\" in the older summary tables.",
  "Female",                             "Published as \"Females\" in the older summary tables.",
  "Indeterminate/Intersex/Unspecified", "Student data to 2020 (replaced by Other Genders and Not provided from 2021); staff data to 2024.",
  "Other Genders",                      "Student data from 2021.",
  "Not provided",                       "Student data from 2020; staff data from 2024."
)

readr::write_csv(dim_gender, "data/dim_gender.csv")
