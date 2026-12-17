# TODO

Running list. Update after each task. Last review: 2026-12-15 (main = a9c78d4).

## Data and tests

-   [ ] Fix 8 failing dim-coverage rules (`tests/testthat/test-dims.R`):
    -   field of education spellings without commas (2016-2020): "Agriculture Environmental and Related Studies", "Food Hospitality and Personal Services", "Mixed Field Programs" (enrolment, completions, load)
    -   "Non-Award course" as enrolment primary field (2017-2020)
    -   "Not a Combined Course" not in dim_field_of_education (secondary field, all years)
    -   "Not Provided": completions field (2022-2025) and type_of_attendance (2021-2025)
    -   broad liability "Overseas fee-paying students" in fct_student_load
    -   course level pair Non-Award -\> Non-Award/Microcredentials in fct_student_load (2021-2023)
-   [ ] Test redesign, next items: reconciliation checks across facts, value ranges, test runner and report.
-   [ ] Slow sum tests (SLOW_TESTS=true): maybe models write small totals files instead.
-   [ ] Floating-point noise in fct_student_staff_ratio ratios.
-   [ ] Full rebuild takes \~14 min (was \~5.5). Pivot facts alone take \< 30 s each, so look elsewhere.
-   [ ] `fact_column_values()` default path is relative to cwd; tests must pass `files =`.
-   [ ] Model header "Grain:" lines are older/shorter than the dbml grain notes; align.

## Schema docs (schema/he_warehouse_docs.dbml)

-   [ ] Add a test that CSV columns match the dbml.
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
-   `id` surrogate key (md5 of the grain, `add_id()`) on every fact; `tests/testthat/test-keys.R` checks it is unique and non-null (validate). dbml: `id` pk, unique `grain` index, grain columns not null (except `equity_group`, NA by design for whole-population rows).
-   `broad_field_of_education_secondary` NA -> "Not a Combined Course" in gold; dbml field-of-education column names match the CSVs.
-   Dim coverage as validate code-list rules (`col %vin% dim_x`, `ref =`), one test per rule; failures list missing values with row count and years. Now also checks year, org unit, research codes and block-grant programs.