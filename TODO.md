# TODO

Running list. Update after each task. Last review: 2026-12-14 (main = a9c78d4).

## Data and tests

-   [ ] Fix 8 failing dim-coverage tests (`tests/testthat/test-dims.R`):
    -   field of education spellings without commas (2021 edition): "Agriculture Environmental and Related Studies", "Food Hospitality and Personal Services", "Mixed Field Programs"
    -   "Not a Combined Course", "Not Provided" (field, type_of_attendance)
    -   broad liability "Overseas fee-paying students" in fct_student_load
    -   course level pair Non-Award -\> Non-Award/Microcredentials
-   [ ] Add a grain test: every fact has one row per grain (all non-measure columns).
-   [ ] Slow sum tests (SLOW_TESTS=true): maybe models write small totals files instead.
-   [ ] Floating-point noise in fct_student_staff_ratio ratios.
-   [ ] Full rebuild takes \~14 min (was \~5.5). Pivot facts alone take \< 30 s each, so look elsewhere.
-   [ ] `fact_column_values()` default path is relative to cwd; tests must pass `files =`.
-   [ ] Model header "Grain:" lines are older/shorter than the dbml grain notes; align.

## Schema docs (schema/he_warehouse_docs.dbml)

-   [ ] Composite pk index on every fact (only research tables have one). Facts are now unique on grain, so this is possible.
-   [ ] Nullable foreign keys: field_of_education_secondary, equity_group, student attribute columns. Add "Not applicable" / "Unknown" rows to lookups and mark not null. Clears most dbdiagram validate notices.
-   [ ] dbml column names differ from CSVs, e.g. dbml `field_of_education_secondary` vs CSV `broad_field_of_education_secondary`. Add a test that CSV columns match the dbml.
-   [ ] Document how changing attributes are handled in dim_institution (provider_table, state, university_group = current value for all years).
-   [ ] Text columns with no lookup: `commencing`; outcome `metric`, `unit`, `population` (fit a dim_outcome_metric with definitions).
-   [ ] Derived columns that can disagree with their lookup: `broad_course_level` (facts), `broad_org_unit` (fct_staff_fte_ou), `category_code` and `subcategory_name` (fct_research_income). Fill from the lookup at build time, or drop.
-   [ ] No flag for late or provisional data: 2025 casual staff, 2026 planned block grants. Add a status column or a flag in dim_year.
-   [ ] Thin lookups: dim_year has only `year` (could add CPI deflator, coverage flags, release label); several dims have one column (add sort_order, description).
-   [ ] Naming: money columns `amount_aud` vs `amount_charged` / `debt_amount`; pick one suffix. `function` and `value` are SQL keywords.
-   [ ] Non-additive pairs: `*_commencing` + total in fct_student_residency and fct_student_first_nations. Option: store commencing + continuing.
-   [ ] Overview: says "Table A providers" (now Table A/B, CMU and NUHEP placeholders); "Get access to the data" heading is empty; line 2 still lists `agg_` (table is commented out).

## Done

-   Refactor to one model per file, bronze/silver/gold, shared utils, checks in tests.
-   dim_institution from TCSI (Table A/B + CMU 4374 + NUHEP_<state> placeholders).
-   institution_code on all facts; TCSI trading name in every fact.
-   Missing values written as empty cells.
-   Duplicate grain rows in pivot facts summed in silver (totals checked vs Staff Appendix and Section 5).