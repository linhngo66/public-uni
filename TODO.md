# TODO

Running list. Update after each task. Last review: 2026-12-21 (financial-data = e616383).

## Data and tests

-   [ ] Reconciliation flags still open (`tests/reconcile/`):
    -   Avondale (2252) and CMU (4374) are inside NUHEP_NSW / NUHEP_SA in the section tables, separate in the pivots.
    -   Load pivot puts domestic non-award under Domestic fee-paying from 2020 (Other domestic before).
    -   Griffith (3032) and JCU (1019) 2024 load \~1,000 below Section 5; check against the 2024-edition pivot.
    -   Professional staff 2017-2020: pivot 3-5 FTE per institution below the student-staff ratio table.

## Finance (PLAN-financial.md)

-   [ ] Section J metrics (finance + research): check whether finance research lines match HERDC and RBG (ARC vs `C1_ARC`; Education Research Grants vs RTP + RSP, allocation years; research-like lines vs HERDC total). Choose a source for each metric, then build the four columns, add range tests and update the dbml (columns are documented as planned).
-   [ ] Finance source warnings in `test-financial.R` (total columns, negative cash, cash flow vs balance sheet cash): review when a new year is added.
-   [ ] Finance reader re-reads sheet titles for every table: the four finance models add \~40 s to a full rebuild. Reuse `sheet_tops()` per workbook if it matters.

## Schema docs (schema/he_warehouse_docs.dbml)

-   [ ] Add a test that CSV columns match the dbml.
-   [ ] Column missing from the dbml: `is_active` (dim_institution).
-   [ ] Stale values in notes: dim_course_level lists Non-Award and Non-Award/Microcredentials separately; facts say "Non-award"; `broad_liability_status` says "International fee-paying" (now "Overseas students").
-   [ ] dim_institution: say `state` and `provider_table` are current values for all years (institution and university_group already documented).
-   [ ] Text columns with no lookup: `commencing`; outcome `metric`, `unit`, `population` (fit a dim_outcome_metric with definitions).
-   [ ] `subcategory_name` in fct_research_income can disagree with dim_research_income_subcategory (not tested). Fill from the lookup at build time, or drop.
-   [ ] Naming: money columns `amount_aud` vs `amount_charged` / `debt_amount`; pick one suffix. `function` and `value` are SQL keywords.
-   [ ] Non-additive pairs: `*_commencing` + total in fct_student_residency and fct_student_first_nations. Option: store commencing + continuing.
-   [ ] Overview: says "Table A providers" (now Table A/B, CMU and NUHEP placeholders); "Get access to the data" heading is empty; line 2 still lists `agg_` (table is commented out).

## Done

-   Refactor to one model per file, bronze/silver/gold, shared utils, checks in tests.
-   dim_institution from TCSI (Table A/B + CMU 4374 + NUHEP\_<state> placeholders).
-   institution_code on all facts; TCSI trading name in every fact.
-   Missing values written as empty cells.
-   Duplicate grain rows in pivot facts summed in silver (totals checked vs Staff Appendix and Section 5).
-   `id` surrogate key (md5 of the grain, `add_id()`) on every fact; `tests/testthat/test-keys.R` checks it is unique and non-null (validate). dbml: `id` pk, unique `grain` index, grain columns not null (except `equity_group`, NA by design for whole-population rows).
-   `broad_field_of_education_secondary` NA -\> "Not a Combined Course" in gold; dbml field-of-education column names match the CSVs.
-   Dim coverage as validate code-list rules (`col %vin% dim_x`, `ref =`), one test per rule; failures list missing values with row count and years. Now also checks year, org unit, research codes and block-grant programs.
-   Field of education: pre-2021 spellings mapped to the dim names (`fix_field_of_education()`) in load, enrolment and completions; column `broad_field_of_education` in load and dim_field_of_education.
-   Dim-coverage failures fixed: "Not provided" type of attendance in completions; "Overseas students" in load; Non-Award -\> Non-Award/Microcredentials in load, enrolment and dim_course_level.
-   Reconciliation tests: hard invariants (`test-invariants.R`) and soft z-score/bias checks across facts (`test-reconcile.R`, reports in `tests/reconcile/`). Load maps overseas citizens to Overseas students.
-   Old per-fact and slow (SLOW_TESTS) tests removed.
-   Test readers merged into `read_data(name, text =)`; `fact_column_values()` moved to test helpers (utils_dim.R removed).
-   Full rebuild (`R/run_all.R`) back to \~3 min; all models build with no warnings, tests pass.
-   Derived course level, org unit and research category columns checked against their lookups (dim pair rules in `test-dims.R`).
-   Model "Grain:" header lines checked: they match the `grain` vectors.
-   Value range tests (`test-ranges.R`): counts and amounts >= 0 (perturbed pivot counts >= -1, research income unchecked), percentages in [0, 100].
-   Test runner `Rscript tests/testthat.R`: results by file plus reconciliation summary (`tests/reconcile/summary.csv`); exits 1 on failure.
-   Finance 2018-2024: dim_financial_item, fct_financial_performance (by sector; expenses negative), fct_financial_position, fct_financial_cash_flow, fct_financial_metric (sections A-H); `is_dual_sector` on dim_institution. Tests in `test-financial.R` against the source workbooks; dbml documented (section J planned).
-   Staff dims built: dim_staff_duties_classification, dim_staff_function, dim_work_contract; dim coverage rules for fct_staff_fte, `is_professional_staff` checked against the dim. dbml updated (staff flags, example uses them).
