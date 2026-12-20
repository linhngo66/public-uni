# Plan: financial statements in the warehouse (2018–2024)

## Context

`data-raw/source/financial/` holds the published university financial statements: one xlsx per year for 2018–2024 (5 sheets each), plus income-statement CSV extracts for 2022–2024. We agreed a Kimball design (Ch 7 Accounting):
- atomic statement facts at leaf-line grain
- a chart-of-accounts dim
- a wide metrics table for financial health, mixing finance with student, staff and research facts

The xlsx is the only source. The CSVs are used once, as an informal background check of the extraction, with no test or file kept.

Agreed decisions:
- **Facts:** `fct_financial_performance` (income statement), `fct_financial_position` (balance sheet), `fct_financial_cash_flow`, and `fct_financial_metric` (wide, derived).
- **Changes in Equity sheet:** no fact. It is used in tests only.
- **Grain:** leaf line items only.
  - Subtotals, state subtotal columns, "Table B", "All Institutions…" and "Total Institution" are dropped from the facts and used only in tests.
- **Balance-sheet memo lines are split into two additive leaves:**
  - Interest bearing + other (derived), for current and non-current borrowings.
  - Due after 12 months + due within 12 months (derived), for current provisions.
- **Sector:** a plain `sector` column ("Higher education" / "VET") in `fct_financial_performance` only. There is no `dim_sector`. `is_dual_sector` is added to `dim_institution`.
- **Amounts:** $'000 × 1000 → `amount_aud`.
- **Section J metrics** (finance + research) are documented in the dbml now, but are not built or tested until the HERDC/RBG investigation is done.

## Source layout (profiled across all 7 workbooks)

**Two layouts:**
- **2018–2021 (page-split):**
  - 69–76 columns. State subtotal columns (named after the state) and blank spacer columns sit between the institutions. "Total" / "All Institutions" is last. 2021 also has a "Table B" subtotal column.
  - Performance and dual-sector sheets have two stacked blocks (revenue, then expenses), each with its own header row.
- **2022–2024:** one block, 43–44 institution columns + "All Institutions (Table A and B)".

**Reader rules** (prototype tested on all files: 69,946 cells, 0 non-numeric, no duplicate keys):
- **Label column:** the leftmost column holding a `^Table \d+\.` title. That is col 2 in all years except 2023 (col 1). Col 1 in the other years is an internal "cube" label, which equals the CSV label.
- **Header rows:** every row containing `^All Institutions`, or "HED" on the dual-sector sheet. The data block runs to the next header row.
- **Institution columns:** keep headers that are not a state name, "Other", "Table B", "Total", `^All Institutions` or blank.
- **Year:** from the title. The equity sheet title "2023 and 2024" gives the later year.

**Dual-sector sheet:**
- 2018–2021 has only HED + Total Institution, so **VET = Total − HED** (derived; documented in the dbml).
- 2022–2024 has HED / VET / Total.
- The 2018 expense-block header names Federation "University of Ballarat". The existing alias already maps it to 2154.

**Institutions:**
- 39 in 2018–2020.
- 42 in 2021–2022, adding Bond, Torrens and Divinity (Table B).
- 43 in 2023–2024, adding Avondale.

**Labels** are stable apart from these:
- New items: Service Concession revenue (2020+), STARTUP-HELP (2024), contract assets/liabilities, right-of-use assets and lease liabilities (2019+), service concession assets (2020+). These set the items' `first_year`.
- CF "Repayment of Finance Leases" (2018) maps to the same item as "Repayment of Lease Liabilities".
- Repeated labels within a sheet are mapped by (statement, label, occurrence): "Other Property, Plant and Equipment" (subtotal, then leaf) and "Interest Bearing" in some years.
- Equity labels contain years ("Total Equity at end of 2023"). Tests normalise them.

**Signs:**
- Income statement: expenses are positive.
- Cash flow: already signed.
- Balance sheet: positive, except reserves and retained surplus, which can be negative.

**Institution names:** three finance names don't match `dim_institution`. They are renamed to the dim name in the finance reader, so the shared alias list stays unchanged:
- "University of Adelaide" → "The University of Adelaide" (3010, not the new Adelaide University 6102)
- "Australian National University" → "The Australian National University" (3033)
- "Torrens University" → "Torrens University Australia" (4449)

## Stage 1: build the statement models (all at once; ask during the build if a choice comes up)

- **New [R/utils/utils_financial.R](R/utils/utils_financial.R)**, used by 3 facts, dim_institution, the metric model and tests:
  - A small rename vector (the 3 names above → `dim_institution` names), applied before `add_institution_code()`.
  - `financial_files()`: year → path, for the 7 workbooks. Sheet names differ by year, so pick sheets by title (`Table 1.`–`Table 5.`) using `sheet_tops()` / `read_titled_sheet()` ([R/utils/utils_excel.R](R/utils/utils_excel.R)) where they fit.
  - `read_financial_sheet(path, table_no)`: returns long bronze with `year, block, row_order, label, occurrence, institution_raw, sector, value` ($'000). It follows the reader rules above. Fail-fast guards: title, header and numeric values.
  - `financial_items`: tribble of the dim content. Columns:
    - `financial_item_code`, `financial_item`, `statement`
    - `level_1`..`level_4` (missing levels filled by repeating the parent label)
    - No `sign` column. `fct_financial_performance` stores expenses and income tax as negative, so SUM(amount_aud) = net result. Position and cash flow are stored as published.
    - `sort_order` (steps of 10), `first_year`, `last_year`, `is_derived`
  - `financial_item_labels`: (statement, source_label, occurrence) → leaf `financial_item_code`, or `subtotal_level` + `subtotal_value` for subtotal rows. It covers every label in all years. Models stop on any unmapped label.
- **[R/models/dim_financial_item.R](R/models/dim_financial_item.R):** writes `financial_items`. Pattern: [R/models/dim_rbg_program.R](R/models/dim_rbg_program.R). CF excludes the opening and closing cash balances. FX effects are kept as a leaf.
- **[R/models/fct_financial_performance.R](R/models/fct_financial_performance.R):**
  - **Grain:** institution × year × sector × financial_item_code.
  - Non-dual providers come from Table 1, with sector "Higher education". Dual providers come from Table 2 as HED/VET, with VET derived for 2018–2021.
  - Then `add_institution_code()`, `amount_aud`, `add_id()`. Pattern: [R/models/fct_research_block_grant.R](R/models/fct_research_block_grant.R).
- **[R/models/fct_financial_position.R](R/models/fct_financial_position.R):** grain institution × year × financial_item_code. Builds the 3 derived leaves.
- **[R/models/fct_financial_cash_flow.R](R/models/fct_financial_cash_flow.R):** same grain, flow lines only.
- **`is_dual_sector`** in [R/models/dim_institution.R](R/models/dim_institution.R): TRUE if the provider is on the latest year's dual-sector sheet (current value, like the other attributes).
- **Background check** (scratchpad script, not kept): compare bronze Table 1/2 with the 2022–2024 CSVs on (institution, sector, cube label). Report any differences in chat.

## Stage 2: tests for the statement facts

- New `tests/testthat/test-financial.R`. It reads gold CSVs, and the source via `utils_financial.R`:
  - Every source subtotal = roll-up of gold leaves through the dim levels (per statement, institution, year, and sector where present).
  - "All Institutions…" = sum of gold over institutions. State subtotal columns (2018–2021) = sum over that state's institutions.
  - Dual providers: Table 1 value = HED + VET in gold.
  - IS: Σ amount over Revenue and Expense = "Operating Result Before Income Tax"; over all items = net operating result. Flip expenses back before comparing with source subtotals.
  - BS: assets − liabilities (filtered by level_1) = equity = "NET ASSETS". Derived leaves ≥ 0. Asset and liability leaves ≥ 0.
  - CF: opening cash + net increase + FX = closing cash (source). Closing cash = BS cash and cash equivalents. Opening cash = the prior year's BS cash, where both years exist.
  - Equity sheet (current-year block): closing equity = BS equity. Net operating result = IS net result.
  - Items appear only in years within `first_year`/`last_year`.
- [tests/testthat/test-dims.R](tests/testthat/test-dims.R): `year %vin% dim_year`, `financial_item_code` in the dim codes for that fact's statement, and `sector %vin%` the two fixed values.
- `test-keys.R` and `test-institution-code.R` cover the new facts automatically. No `test-ranges.R` rows for the statement facts, because amounts are signed.

## Stage 3: `fct_financial_metric` (sections A–H)

- [R/models/fct_financial_metric.R](R/models/fct_financial_metric.R). **Grain:** institution × year, one column per metric from the agreed list:
  - A size and growth, B profitability, C revenue mix + HHI, D cost structure (incl. academic/non-academic), E current and debt ratio, F cash flow, G per EFTSL, H per FTE.
- Inputs: the 3 statement gold CSVs, `financial_items`, [data/fct_student_load.csv](data/fct_student_load.csv), [data/fct_staff_fte.csv](data/fct_staff_fte.csv). Per-EFTSL and per-FTE metrics use HED amounts. Check whether staff FTE excludes VET staff before finalising H.
- One formula tribble in the model (column → numerator and denominator item sets), which the dbml copies.
- Growth columns are empty for 2018. The debt service ratio is empty when operating cash flow ≤ 0. Percentages are 0–100.
- [R/run_all.R](R/run_all.R): run `fct_financial_metric.R` after all facts and dims.
- Tests:
  - `test-ranges.R`: shares in [0, 100], HHI in (0, 1], ratios ≥ 0, per-unit values > 0.
  - `test-financial.R`: recompute total revenue and operating margin from the atomic facts.

## Stage 4: docs

- [schema/he_warehouse_docs.dbml](schema/he_warehouse_docs.dbml): add the 4 facts + `dim_financial_item`.
  - Notes give the grain, signed amounts, the $'000 conversion, the derived leaves and derived VET for 2018–2021.
  - Each metric column gets its formula and question.
  - **Section J columns** are documented and marked "planned, pending source investigation".
  - Add `is_dual_sector`, and update the Overview.
- Update `TODO.md` (add a J investigation item) and the financial-model memory (equity in tests only, memo split, years 2018–2024).

## Stage 5: section J (after the other stages; not built or tested before this)

- Investigation (report only):
  - Finance ARC vs HERDC `C1_ARC`.
  - Finance Education Research Grants vs RBG RTP + RSP (RBG uses allocation years).
  - Finance research-like lines vs HERDC total.
  - Recommend a source for each J metric. The user decides.
- Then add the J columns and range tests, and update the dbml notes.

## Verification

- Build everything: `"C:/Program Files/R/R-4.4.3/bin/Rscript.exe" -e "setwd('//ad.monash.edu/home/User049/lngo0016/Documents/PublicUni'); source('R/run_all.R')"`. It should finish with no warnings. Existing `data/` CSVs should be unchanged except `dim_institution.csv` (new column).
- Run the tests: `Rscript tests/testthat.R` (same setwd). It should exit 0, with the new tests listed by file.
- Spot checks:
  - Monash 2024 HED CGS = 385,340,000.
  - RMIT 2024 VET CGS = 32,829,000.
  - Federation 2018 Higher education revenue 299,728,000 and VET 31,178,000 (330,906 − 299,728, in $'000).
  - Charles Sturt 2024: non-current borrowings 630,000 interest bearing + 0 other; current provisions 41,357,000 after 12 months + 56,852,000 within 12 months.
- Background CSV vs xlsx check for 2022–2024: no differences, or each one explained.
