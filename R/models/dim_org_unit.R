# dim_org_unit: organisational units in fct_staff_fte_ou.
# Grain: detailed_org_unit.
# Source: hard-coded org_unit_labels (utils_reference.R).
source("R/utils/utils_reference.R")

# ==== GOLD ====
# "Academic OUs" parent (detailed_org_unit = NA) is not a unit.
dim_org_unit <- org_unit_labels |>
  dplyr::filter(!is.na(detailed_org_unit)) |>
  dplyr::distinct(detailed_org_unit, broad_org_unit) |>
  dplyr::mutate(is_academic_ou = broad_org_unit == "Academic Organisational Units")

readr::write_csv(dim_org_unit, "data/dim_org_unit.csv")
