# TODO

Running list. Update after each task. Last review: 2026-12-21 (financial-data = 4b9f5f8).

## Data and tests

-   [ ] Reconciliation flags still open (`tests/reconcile/`):
    -   Avondale (2252) and CMU (4374) are inside NUHEP_NSW / NUHEP_SA in the section tables, separate in the pivots.
    -   Load pivot puts domestic non-award under Domestic fee-paying from 2020 (Other domestic before).
    -   Griffith (3032) and JCU (1019) 2024 load \~1,000 below Section 5; check against the 2024-edition pivot.
    -   Professional staff 2017-2020: pivot 3-5 FTE per institution below the student-staff ratio table.

## Publish to Hugging Face

-   [ ] `write_model(df, name)` helper: write Parquet (`nanoparquet`) from the data frame, keep CSV while tests read it. One call per model.
-   [ ] Stop tracking `data/` in git (`.gitignore`, `git rm --cached data/`); `fct_student_enrolment.csv` is already 90 MB (GitHub limit 100 MB).
-   [ ] GitHub Action: set up R, run `R/run_all.R` and tests, then `hf upload` the Parquet files (secret `HF_TOKEN`). Publish only when tests pass.
-   Note: Parquet (zstd) is ~10x smaller: enrolment 90.3 -> 8.5 MB, completions 38.2 -> 3.8 MB, load 31.8 -> 4.0 MB. DuckDB (installed) can write it.

## Website

-   [ ] Upgrade local Quarto to 1.9.36 or newer to preview `llms.txt`. Installed: 1.7.24 (Positron bundles 1.7.32). The GitHub Action already uses the latest (1.11.9). `winget upgrade --id Posit.Quarto` needs admin approval.

## Done

-   Website live at <https://linhngo66.github.io/public-uni/>, with `llms.txt`.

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
-   Finance 2018-2024: dim_financial_item, fct_financial_performance (by sector; expenses negative), fct_financial_position, fct_financial_cash_flow, fct_financial_metric (sections A-J; J uses HERDC research income and RBG RTP + RSP, not finance lines); `is_dual_sector` on dim_institution. Tests in `test-financial.R` against the source workbooks; dbml documented.
-   Staff dims built: dim_staff_duties_classification, dim_staff_function, dim_work_contract; dim coverage rules for fct_staff_fte, `is_professional_staff` checked against the dim. dbml updated (staff flags, example uses them).
-   Renamed columns: `function` -> `staff_function` (dim_staff_function, fct_staff_fte), `value` -> `metric_value` (fct_student_outcome_rate); money columns end in `amount_aud` (fct_student_help_amount: `charged_amount_aud`, `upfront_amount_aud`, `debt_amount_aud`). dbml: `is_active` added; overview lists Table A and B (plus CMU and non-university providers), no `agg_`.
-   `README.md` at the repo root, used as the GitHub readme and the Hugging Face dataset card: CC BY 4.0, one `configs` entry per CSV table, links to Hugging Face (lindseyngo66/public-uni), dbdocs and GitHub. dbml overview "Get access to the data" links to the Hugging Face dataset.
