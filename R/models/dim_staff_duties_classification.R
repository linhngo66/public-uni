# dim_staff_duties_classification: staff job levels in fct_staff_fte.
# Grain: current_duties_classification.
# Source: hard-coded, values as in the pivot facts.

# ==== GOLD ====
dim_staff_duties_classification <- tibble::tribble(
  ~current_duties_classification,             ~is_professional_classification,
  "Above Senior Lecturer",                    FALSE,
  "Senior lecturer (Level C)",                FALSE,
  "Lecturer (Level B)",                       FALSE,
  "Below lecturer (Level A)",                 FALSE,
  "Professional",                             TRUE,
  "Non-academic classification level group",  TRUE,
  "No information",                           FALSE
)

readr::write_csv(dim_staff_duties_classification, "data/dim_staff_duties_classification.csv")
