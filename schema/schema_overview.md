# HE Data Warehouse — Project Overview

> Status: design stage (December 2026). Student and staff gold models drafted in DBML; research publications, research funding and financial performance are planned.
> Documentation platform: **dbdocs.io**, written in **DBML**.

---

## 1. What this project is

An open, institution-keyed data warehouse of Australian higher education statistics for all Table A universities. It turns hundreds of published Excel files into a small number of clean, consistent tables that analysts can filter, aggregate and join without cleaning anything themselves.

| | |
|---|---|
| **Users** | Analysts and researchers in the higher education sector. Mostly R users; some Python, SQL (Databricks) and Power BI. Not data engineers. |
| **What users want** | A few large tables they can slice and dice, plus a few small lookup tables to join. No knowledge of facts or dimensions required. |
| **Core sources (must have)** | Department of Education: HE Statistics (student, staff), research block grants, research income, HERD, finance tables. |
| **Later sources** | University annual reports (finance continuation), Leiden Ranking, Nature Index, Highly Cited Researchers. |
| **Coverage** | Table A providers (Table B where the source includes it); roughly 2015–2025, varies by table. |
| **Licence** | Department data: CC BY 4.0, attribution "© Commonwealth of Australia (Department of Education)". Other sources: check before republishing. |

---

## 2. Architecture at a glance

```
Excel / PDF sources
      │  R scripts (bronze → silver → gold)
      ▼
Gold Parquet files ──► Hugging Face dataset (versioned, public)
      │                        │
      │                        ├── R: duckdb + dplyr (lazy, filter before download)
      │                        ├── Python / SQL: duckdb  hf://datasets/...
      │                        └── Databricks: synced copy
      ▼
DBML schema ──► dbdocs.io (documentation + interactive ERD)
```

| Layer | Contents | Tool |
|---|---|---|
| **Bronze / staging** | Raw tables extracted from Excel files (incl. pivot caches), with file hash and download date | R scripts |
| **Silver / intermediate** | Cleaned, standard names, `institution_code` attached, categories standardised | R scripts |
| **Gold / marts** | Facts, dimensions, user-facing wide tables, aggregates | R scripts → Parquet |
| **Serving** | Hugging Face dataset (gold only) | `hf` CLI |
| **Docs** | dbdocs.io from DBML | `dbdocs` CLI / GitHub Actions |
| **User package (later)** | R package: getter from Hugging Face, docs, metric definitions | R |

Transformation stays as plain, numbered R scripts (`01_bronze_*.R`, `02_silver_*.R`, `03_gold_*.R`, `run_all.R`) with shared helpers in `R/helpers.R` and `renv` for reproducibility. The user-facing R package is separate and contains no cleaning code.

---

## 3. Schema design principles

1. **Fact constellation, not one big table underneath.** One fact table per grain and business process, linked by shared (conformed) dimensions. Tables of different grains are never forced together; they are compared by rolling each up to a shared level (usually institution × year).
2. **Readable keys.** `institution_code` is a short readable code (e.g. `UMELB`). Small dimensions use their label as the key (e.g. `'Domestic'`). Users can filter without looking anything up.
3. **Labels denormalised into facts.** Every fact carries `institution_name` (filled from `dim_institution` at build time, never copied from the source). Dimensions remain the source of truth.
4. **Measures are nullable.** `NULL` = not published or suppressed (`np`).
5. **Every row traces to its source.** `source_table` links to `meta_source_table` (release, table code, URL, file hash).
6. **Rates are stored separately and never summed.** Rate tables carry `unit` (percent / ratio); recompute from numerator and denominator when aggregating.
7. **Data released yearly → full rebuild.** No incremental loading needed; gold Parquet files are split by year so a revision only replaces the affected file.

### Naming conventions

| Prefix | Meaning | Visible to users? |
|---|---|---|
| `stg_` | Staging: one per source table, as extracted | No |
| `int_` | Intermediate: cleaned, conformed, joins prepared | No |
| `fct_` | Fact (gold) | Yes |
| `dim_` | Dimension (gold) | Yes (lookup) |
| `agg_` | Aggregate built from facts (gold) | Yes |
| `mart_` | Wide, user-facing table per subject area (gold) | Yes, primary entry point |
| `map_` | Mapping tables (aliases, lineage) | Background |
| `meta_` | Metadata (source files, versions) | Yes (in the public docs, because facts link to it) |

**No schema prefixes in the user documentation.** Every table users see is gold, so a layer label such as `mart.` or `ref.` tells them nothing. The prefixes above already say what kind of table it is, and the table groups say the subject area. Tables are written as `fct_student_enrolment`, not `mart.fct_student_enrolment`.

### Table types shown to users

| Type | Meaning | User rule |
|---|---|---|
| **Detailed** | Lowest published grain | Slice and sum freely |
| **Summary** | Fixed breakdown, exact published totals | Use as is; don't expect it to match detailed sums exactly |
| **Rates** | Percentages and ratios | Never sum or average |
| **Reference** | Lookup lists | Join for labels and attributes |

---

## 4. Subject areas (TableGroups)

| Group | Layer | Status | Main tables |
|---|---|---|---|
| **Student** | Gold | Drafted | `fct_student_enrolment`, `fct_student_load`, `fct_award_course_completion`, supplementary and rate facts |
| **Staff** | Gold | Drafted | `fct_staff_fte`, `fct_staff_fte_ou`, `fct_student_staff_ratio` |
| **Research publications** | Gold | Planned | Leiden Ranking (institution × field × window), possibly Nature Index, Highly Cited Researchers |
| **Research funding** | Gold | Planned | RBG allocations, research income (categories 1–4), HERD |
| **Financial performance** | Mart | Planned | Department finance tables (2018 onward) continued with annual reports mapped to the same line items |
| **Shared dimensions** | Gold | Drafted | `dim_institution` (incl. state), `dim_year`, `dim_gender`, … |
| **Mappings** | Background | Drafted | `map_institution_alias`, `map_institution_lineage` |
| **Metadata** | Gold | Drafted | `meta_source_table` |
| **Staging / intermediate** | Background | Not modelled in DBML yet | `stg_*`, `int_*` |

---

## 5. Gold table inventory

### Student

| Table | Type | Grain | Years | Source |
|---|---|---|---|---|
| `fct_student_enrolment` | Detailed | institution × year × citizenship × course level × field (primary, secondary) × gender × mode × type of attendance × special course × commencing | 2016–2025 | Enrolment pivot (2020, 2025 releases) |
| `fct_student_load` | Detailed | institution × year × citizenship × course level × field of education (of units taught) × gender × liability status (broad) × commencing | 2016–2025 | Load pivot |
| `fct_award_course_completion` | Detailed | as enrolment, without commencing | 2016–2025 | Completion pivot |
| `fct_student_residency` | Summary | institution × year × residence status | 2015–2025 | Tables 1.10/1.12, 2.10/2.12 |
| `fct_student_liability_status` | Summary | institution × year × detailed liability status | 2015–2025 | Tables 5.4, 5.6 |
| `fct_student_first_nations` | Summary | institution × year | 2015–2025 | Tables 6.2, 6.3, 14.16/14.20 |
| `fct_student_help_assistance` | Summary | institution × year × HELP type (incl. FEE-FREE Uni Ready) | 2015–2025 | Tables 5.7, 5.9 |
| `fct_help_amounts` | Summary | institution × year × loan type | 2015–2025 | Table 5.8 |
| `fct_student_outcome_rate` | Rates | institution × year × population × equity group × metric (attrition, retention, success, access, participation) | 2011–2025 | Sections 15, 16 |
| `fct_student_completion_rate` | Rates | institution × cohort start year × population × equity group × completion window | TBC | Section 17 |

### Staff

| Table | Type | Grain | Years | Source |
|---|---|---|---|---|
| `fct_staff_fte` | Detailed | institution × year × classification × function × gender × organisational unit × work contract | 2017–2025 | Staff pivot (2021, 2024, 2025) |
| `fct_staff_fte_ou` | Summary | institution × year × OU subgroup | TBC | Appendix 1.12/1.17, 1.13/1.18 |
| `fct_student_staff_ratio` | Rates | institution × year | 2015–2024 | Appendix 2.01, 2.02 (2025 release) |

### Shared

| Table | Type | Purpose |
|---|---|---|
| `agg_institution_year` | Summary | Headline totals per institution × year; the join point across subject areas |
| `dim_institution` | Reference | Codes, names, state, Table A/B, HEP code, active years |

Dimensions: `dim_year`, `dim_residence_status` (incl. citizenship), `dim_course_level`, `dim_field_of_education`, `dim_gender`, `dim_mode_of_attendance`, `dim_type_of_attendance`, `dim_special_course`, `dim_liability_status`, `dim_help_type`, `dim_loan_type`, `dim_equity_group`, `dim_staff_classification`, `dim_staff_function`, `dim_organisational_unit`, `dim_work_contract`.

### Which tables share which attributes (bus matrix)

Every table also has `institution_code` and `year`. ● = column in table; ○ = available by rolling up.

| Table | State | Citizenship | Residence | Course level | Field | Mode | Type att. | Special | Liability | HELP | Loan | Equity | Gender | Classif. | Function | OU | Contract |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Student enrolments | ● | ● | | ● | ● | ● | ● | ● | | | | | ● | | | | |
| Student load | ● | ● | | ● | | | | | ● | | | | ● | | | | |
| Completions | ● | ● | | ● | ● | ● | ● | ● | | | | | ● | | | | |
| Staff FTE | | | | | | | | | | | | | ● | ● | ● | ● | ● |
| Residency | | ○ | ● | | | | | | | | | | | | | | |
| Liability status | | | | | | | | | ● | | | | | | | | |
| HELP assistance | | | | | | | | | | ● | | | | | | | |
| HELP amounts | | | | | | | | | | | ● | | | | | | |
| Staff FTE by OU | | | | | | | | | | | | | | | | ● | |
| Outcome rates | | | | | | | | | | | | ● | | | | | |

---

## 6. Key design decisions

| Topic | Decision |
|---|---|
| **Perturbed detailed tables** | The three detailed student tables are perturbed by the Department, so their sums differ slightly from exact published totals. Measure the gap at institution × year first. If small: use as is and document. If material: rescale each institution × year to the exact total in one step and keep the original value in `*_published`, flagged by `value_basis`. Never mix perturbed and exact values in one derived measure (e.g. offshore = all − onshore). |
| **Name variations** | `map_institution_alias` maps every spelling per source to one `institution_code`; the build fails on any unmatched name. |
| **Mergers** | `map_institution_lineage` records predecessor → successor (e.g. University of Adelaide + UniSA → Adelaide University, 2026, to confirm). Facts stay as published; users roll up only when they want a continuous series. |
| **Liability status** | `dim_liability_status` has one row per detailed status, with the broad status flattened into `broad_liability_status`. `fct_student_load` stores only the broad level, in a column of the same name with no ref; the build checks every value exists in `dim_liability_status.broad_liability_status`. Detailed table reconciles to `fct_student_load` at broad level. |
| **HELP + FEE-FREE Uni Ready** | Kept in one table; `dim_help_type.is_loan_scheme` separates loan recipients from program enrolments. |
| **Outcome rates** | Attrition, retention, success and equity performance rates share one long table with `metric` and `unit`. Completion rates have their own table, `fct_student_completion_rate`, keyed on `cohort_start_year`, so `year` never changes meaning between rows. |
| **2025 staff** | Actual casual staff published a year in arrears: no casual rows for 2025, so 2025 staff totals are not comparable. |
| **Staff type (academic / professional)** | Not stored. Derive at query time from `is_academic_classification` and `is_teaching_function` once the rule is agreed. |
| **Commencing vs all** | In supplementary tables kept as separate columns (not rows) because "all" includes commencing. |
| **Measure names** | One name = one definition. Same measure keeps its base name in every table (`student_enrolment`, `student_load`, `staff_fte`); subsets add a suffix (`_commencing`, `_casual`, `_onshore`, `_academic`). A different definition gets a different name (`help_recipients`). Precision (perturbed vs exact) is documented in the table note, not the name. |

---

## 7. Presenting a large schema on dbdocs

The full model will exceed 40 tables once research and finance are added. Most users need 3–5 of them. The documentation should lead with those and keep the rest one click away.

### 7.1 Three tiers of visibility

| Tier | Audience | Tables | Where it appears |
|---|---|---|---|
| **1. Start here** | Everyone | One wide `mart_*` table per subject area, plus the 3 detailed student facts and `fct_staff_fte` | Project landing note, default diagram view |
| **2. Subject areas** | Analysts | All gold facts, dimensions, aggregates in a subject | Table groups, per-subject views |
| **3. Background** | Developers | `stg_*`, `int_*`, `map_*`, `meta_*` | Background table group / separate docs project |

### 7.2 DBML features to use

**Project note as the landing page.** The `Project` note renders as Markdown on the dbdocs overview page: put a "Start here" list there, with the tier-1 tables, the table-type legend and the attribution.

```dbml
Project he_warehouse {
  database_type: 'DuckDB'
  Note: '''
  # Australian HE Statistics Warehouse
  **Start here:** `mart_student`, `mart_staff`, `fct_student_enrolment`, `fct_student_load`, `fct_award_course_completion`, `fct_staff_fte`.

  | Type | Rule |
  |---|---|
  | Detailed | slice and sum freely |
  | Rates | never sum or average |

  Source: © Commonwealth of Australia (Department of Education), CC BY 4.0.
  '''
}
```

**No schemas.** Tables are named without a schema (they fall into dbdiagram's default `public` schema). The table prefix (`fct_`, `dim_`, `agg_`, `map_`) shows the kind of table, and table groups show the subject area (see section 3, naming conventions).

```dbml
Table fct_student_enrolment { ... }
Table dim_institution { ... }
Table map_institution_alias { ... }
```

**TableGroups per subject area, with colour and a Markdown note.** Each table's `headercolor` uses its group's colour, so a table can be placed at a glance. DBML has no colour inheritance, so if a group's colour changes, change its tables' header colours to match.

```dbml
TableGroup student [color: #0B5E5E, note: 'Enrolments, load, completions, HELP and outcome rates'] {
  fct_student_enrolment
  fct_student_load
  fct_award_course_completion
}

Table fct_student_enrolment [headercolor: #0B5E5E] { ... }
```

**Tier tags as custom properties** (for filtering and for generating the docs site later):

```dbml
Table fct_student_enrolment [tier: 'core', type: 'detailed'] { ... }
```

**Diagram views** to open on the core tables:

```dbml
DiagramView Default {
  Tables {
    fct_student_enrolment
    fct_student_load
    fct_award_course_completion
    fct_staff_fte
    dim_institution
  }
}
```

**Lineage.** DBML now has a dependency (`Dep`) syntax for showing how tables are derived; usable in the developer project for stg → int → mart.

### 7.3 Plan limits to check before relying on a feature

From dbdiagram/dbdocs documentation (checked December 2026):
- **Named diagram views are paid.** Free plans can only use `DiagramView Default`.
- **Table groups and table header colours** are listed under the Personal Pro plan in the dbdiagram docs. Confirm whether they render on a free dbdocs project.
- **Free plan:** up to 10 diagram/doc projects, unlimited viewers, single editor.
- **No native file includes.** A proposal to split large DBML into multiple files exists but is not a feature.

### 7.4 Recommended set-up (works on the free plan)

DBML has no `include` or `import`: dbdocs always reads **one** `.dbml` file per project. The folder structure below is only for editing convenience. A small build script pastes the chosen files together, in order, into one file per project, and publishes **two dbdocs projects**:

| dbdocs project | Contents | Audience | Visibility |
|---|---|---|---|
| `he-warehouse` | Gold tables only (`fct_`, `dim_`, `agg_`, `mart_`, incl. `meta_source_table`); default view = tier 1 | Users | Public |
| `he-warehouse-dev` | Everything, incl. `stg_`, `int_`, `map_`, `meta_`, lineage | Developers | Private or password |

```
schema/
  00_project.dbml           # Project + landing note
  gold/dimensions.dbml
  gold/student.dbml
  gold/staff.dbml
  gold/research_publications.dbml
  gold/research_funding.dbml
  gold/financial_performance.dbml
  gold/metadata.dbml        # meta_source_table (facts link to it, so it must be public)
  background/mappings.dbml  # map_* tables
  background/staging.dbml
  views/default_view.dbml
build_docs.R                 # concatenates files per project, runs `dbdocs build`
```

The folders are only for editing; they are not DBML schemas.

`build_docs.R` (or a GitHub Action) writes `build/he-warehouse.dbml` (project + gold + default view) and `build/he-warehouse-dev.dbml` (everything), validates both, then publishes with `dbdocs build build/<file>.dbml --project <name>`. The dbdocs CLI is already set up on the development machine.

```r
# build_docs.R (sketch)
public <- c("schema/00_project.dbml",
            list.files("schema/gold", full.names = TRUE),
            "schema/views/default_view.dbml")
dev    <- c(public, list.files("schema/background", full.names = TRUE))

dir.create("build", showWarnings = FALSE)
writeLines(unlist(lapply(public, readLines)), "build/he-warehouse.dbml")
writeLines(unlist(lapply(dev,    readLines)), "build/he-warehouse-dev.dbml")

system("dbdocs build build/he-warehouse.dbml --project he-warehouse")
system("dbdocs build build/he-warehouse-dev.dbml --project he-warehouse-dev")
```

Tested with the official DBML parser (`@dbml/core`) on a small example:
- Pasting files together works, including references to tables defined in a later file, table groups and a `DiagramView`.
- **A reference to a table that isn't included fails the build.** So links may only point from background tables to public ones, never the other way. For this reason `meta_source_table` is in the public project (users benefit from seeing sources anyway); `map_*` tables point to `dim_institution`, which is allowed.
- A `TableGroup` or `DiagramView` must only list tables present in that project, so keep them in the same file as their tables (or in the `views/` file used only by the matching project).

If a paid plan becomes available, the two projects can collapse into one with named views (`Users`, `Student`, `Staff`, `Developers`).

---

## 8. Repository layout (proposed)

```
he-warehouse/
├── R/helpers.R
├── 01_bronze_*.R
├── 02_silver_*.R
├── 03_gold_*.R
├── run_all.R
├── data/{bronze,silver,gold}/        # git-ignored; gold uploaded to Hugging Face
├── schema/                           # DBML source (section 7.4)
├── build_docs.R
├── renv.lock
└── overview.md
```

---

## 9. Open questions

1. Hugging Face: public or private dataset at launch; which organisation account hosts it.
2. Time range to clean: proposal is the most recent 10 years.
3. Perturbation: size of the gap at institution × year; calibrate or document.
4. ~~`fct_staff_fte` organisational unit level.~~ Resolved: the staff pivot is at broad OU level, stored as `broad_organisational_unit` with no ref (same values as `dim_organisational_unit.broad_organisational_unit`).
5. `fct_staff_fte_ou` year range.
6. Pivot `state`: dropped from the facts on the assumption it is the institution's state (taken from `dim_institution`). If the pivots report campus state, it is a real attribute and must come back. Load `field_of_education` values must match `dim_field_of_education`; double counting of combined courses by field.
7. Academic / professional staff rule (if needed as a column later).
8. Licensing for Leiden, Nature Index, Highly Cited Researchers, annual reports.
9. dbdocs plan: free (two projects) or paid (named views).