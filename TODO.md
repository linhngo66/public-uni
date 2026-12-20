# TODO

Running list. Update after each task. Last review: 2026-12-20 (main = 9bf0ab7).

## Data and tests

-   [ ] Test redesign, next items: value ranges, test runner and report.
-   [ ] Reconciliation flags still open (`tests/reconcile/`):
    -   Avondale (2252) and CMU (4374) are inside NUHEP_NSW / NUHEP_SA in the section tables, separate in the pivots.
    -   Load pivot puts domestic non-award under Domestic fee-paying from 2020 (Other domestic before).
    -   Griffith (3032) and JCU (1019) 2024 load ~1,000 below Section 5; check against the 2024-edition pivot.
    -   Professional staff 2017-2020: pivot 3-5 FTE per institution below the student-staff ratio table.
-   [ ] Floating-point noise in fct_student_staff_ratio ratios.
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
-   Field of education: pre-2021 spellings mapped to the dim names (`fix_field_of_education()`) in load, enrolment and completions; column `broad_field_of_education` in load and dim_field_of_education.
-   Dim-coverage failures fixed: "Not provided" type of attendance in completions; "Overseas students" in load; Non-Award -> Non-Award/Microcredentials in load, enrolment and dim_course_level.
-   Reconciliation tests: hard invariants (`test-invariants.R`) and soft z-score/bias checks across facts (`test-reconcile.R`, reports in `tests/reconcile/`). Load maps overseas citizens to Overseas students.
-   Old per-fact and slow (SLOW_TESTS) tests removed.
-   Test readers merged into `read_data(name, text =)`; `fact_column_values()` moved to test helpers (utils_dim.R removed).
-   Full rebuild (`R/run_all.R`) back to ~3 min; all models build with no warnings, tests pass.