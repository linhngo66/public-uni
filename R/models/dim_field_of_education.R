# dim_field_of_education: ASCED broad fields of education.
# Grain: broad_field_of_education.
# Source: hard-coded, 2021+ spelling.

# ==== GOLD ====
dim_field_of_education <- tibble::tribble(
  ~broad_field_of_education,                        ~asced_code,
  "Natural and Physical Sciences",                  "01",
  "Information Technology",                         "02",
  "Engineering and Related Technologies",           "03",
  "Architecture and Building",                      "04",
  "Agriculture, Environmental and Related Studies", "05",
  "Health",                                         "06",
  "Education",                                      "07",
  "Management and Commerce",                        "08",
  "Society and Culture",                            "09",
  "Creative Arts",                                  "10",
  "Food, Hospitality and Personal Services",        "11",
  "Mixed Field Programmes",                         "12",
  "Non-award course",                               NA,
  "Not Provided",                                   NA,
  "Not a Combined Course",                          NA
)

readr::write_csv(dim_field_of_education, "data/dim_field_of_education.csv", na = "")
