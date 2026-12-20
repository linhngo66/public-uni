---
pretty_name: Australian Higher Education Statistics Warehouse
license: cc-by-4.0
language:
  - en
tags:
  - higher-education
  - universities
  - australia
  - education-statistics
  - research-funding
  - financial-statements
  - star-schema
size_categories:
  - 100K<n<1M
configs:
  - config_name: fct_student_enrolment
    data_files: data/fct_student_enrolment.csv
    default: true
  - config_name: fct_student_load
    data_files: data/fct_student_load.csv
  - config_name: fct_award_course_completion
    data_files: data/fct_award_course_completion.csv
  - config_name: fct_student_residency
    data_files: data/fct_student_residency.csv
  - config_name: fct_student_liability_status
    data_files: data/fct_student_liability_status.csv
  - config_name: fct_student_first_nations
    data_files: data/fct_student_first_nations.csv
  - config_name: fct_student_help_assistance
    data_files: data/fct_student_help_assistance.csv
  - config_name: fct_student_help_amount
    data_files: data/fct_student_help_amount.csv
  - config_name: fct_student_outcome_rate
    data_files: data/fct_student_outcome_rate.csv
  - config_name: fct_student_completion_rate
    data_files: data/fct_student_completion_rate.csv
  - config_name: fct_staff_fte
    data_files: data/fct_staff_fte.csv
  - config_name: fct_staff_fte_ou
    data_files: data/fct_staff_fte_ou.csv
  - config_name: fct_student_staff_ratio
    data_files: data/fct_student_staff_ratio.csv
  - config_name: fct_research_income
    data_files: data/fct_research_income.csv
  - config_name: fct_research_block_grant
    data_files: data/fct_research_block_grant.csv
  - config_name: fct_financial_performance
    data_files: data/fct_financial_performance.csv
  - config_name: fct_financial_position
    data_files: data/fct_financial_position.csv
  - config_name: fct_financial_cash_flow
    data_files: data/fct_financial_cash_flow.csv
  - config_name: fct_financial_metric
    data_files: data/fct_financial_metric.csv
  - config_name: dim_institution
    data_files: data/dim_institution.csv
  - config_name: dim_year
    data_files: data/dim_year.csv
  - config_name: dim_gender
    data_files: data/dim_gender.csv
  - config_name: dim_residence_status
    data_files: data/dim_residence_status.csv
  - config_name: dim_course_level
    data_files: data/dim_course_level.csv
  - config_name: dim_field_of_education
    data_files: data/dim_field_of_education.csv
  - config_name: dim_mode_of_attendance
    data_files: data/dim_mode_of_attendance.csv
  - config_name: dim_type_of_attendance
    data_files: data/dim_type_of_attendance.csv
  - config_name: dim_special_course
    data_files: data/dim_special_course.csv
  - config_name: dim_liability_status
    data_files: data/dim_liability_status.csv
  - config_name: dim_help_type
    data_files: data/dim_help_type.csv
  - config_name: dim_loan_type
    data_files: data/dim_loan_type.csv
  - config_name: dim_equity_group
    data_files: data/dim_equity_group.csv
  - config_name: dim_staff_duties_classification
    data_files: data/dim_staff_duties_classification.csv
  - config_name: dim_staff_function
    data_files: data/dim_staff_function.csv
  - config_name: dim_org_unit
    data_files: data/dim_org_unit.csv
  - config_name: dim_work_contract
    data_files: data/dim_work_contract.csv
  - config_name: dim_research_income_category
    data_files: data/dim_research_income_category.csv
  - config_name: dim_research_income_subcategory
    data_files: data/dim_research_income_subcategory.csv
  - config_name: dim_rbg_program
    data_files: data/dim_rbg_program.csv
  - config_name: dim_financial_item
    data_files: data/dim_financial_item.csv
---

# Australian Higher Education Statistics Warehouse

Clean, ready-to-use statistics on Australian universities: students, staff, research funding and finances.

The Australian Government publishes these figures every year in hundreds of Excel files. Each file has its own layout, and labels change over time. This warehouse brings them together into tidy tables that share the same university codes and years. You can compare universities and track trends without cleaning the files yourself.

| | |
|---|---|
| 🌐 **Website** | `[TODO: website link]` |
| 🤗 **Hugging Face dataset** | [huggingface.co/datasets/lindseyngo66/public-uni](https://huggingface.co/datasets/lindseyngo66/public-uni) |
| 📖 **Data dictionary** | [dbdocs.io/linhngo2monashedu/public-uni](https://dbdocs.io/linhngo2monashedu/public-uni) |
| 💻 **GitHub repository** | [github.com/linhngo66/public-uni](https://github.com/linhngo66/public-uni) |

## Data overview

| Subject | What you get | Years |
|---|---|---|
| **Students** | Enrolments, load (EFTSL), course completions, HELP loans, First Nations students, attrition, retention, success and completion rates | 2015-2025 (rates from 2008) |
| **Staff** | Staff numbers and FTE, FTE by organisational unit, student-staff ratios | 2014-2025 |
| **Research funding** | Research income by source (e.g. ARC, NHMRC, industry), research block grants (RTP, RSP) | 1992-2026 |
| **Finance** | Income statement, balance sheet, cash flow, and 40 financial health metrics | 2018-2024 |

**Who is covered:** all Table A and Table B universities. Some student tables also include Table C and non-university providers, grouped by state. The research tables include a few providers outside Table A.

**Format:** 19 fact tables and 21 lookup tables, each published as one CSV file in the `data/` folder.

- **Fact tables (`fct_`)** hold the numbers: counts, dollars, FTE, rates. These are the tables you query.
- **Lookup tables (`dim_`)** hold lists of labels, such as universities, fields of education or equity groups. Join them to add roll-up levels or flags.

The [data dictionary](https://dbdocs.io/linhngo2monashedu/public-uni) describes every table and column, with a diagram of how the tables join.

## Where to start

| If you want to know… | Use |
|---|---|
| How many students a university has, and who they are | `fct_student_enrolment` |
| Teaching volume (EFTSL) by field of education or funding type | `fct_student_load` |
| How many students finish a course | `fct_award_course_completion` |
| Attrition, retention, success and equity rates | `fct_student_outcome_rate` |
| Share of students who finish within 4, 6 or 9 years | `fct_student_completion_rate` |
| Staff numbers and FTE | `fct_staff_fte` |
| Student-staff ratio | `fct_student_staff_ratio` |
| Research income, e.g. from the ARC | `fct_research_income` |
| Research block grants (RTP, RSP) | `fct_research_block_grant` |
| Revenue, expenses and operating result | `fct_financial_performance` |
| Assets, liabilities and equity | `fct_financial_position` |
| Cash flows | `fct_financial_cash_flow` |
| Financial health ratios, e.g. operating margin | `fct_financial_metric` |
| University names, codes, states and networks | `dim_institution` |

## All tables

### Fact tables

| Table | One row per… | Years | Rows |
|---|---|---|---|
| **Students** | | | |
| `fct_student_enrolment` | university, year, citizenship, commencing, course level, field, gender, mode, type of attendance, special course | 2017-2025 | 401,092 |
| `fct_student_load` | university, year, citizenship, commencing, course level, field, gender, liability status | 2016-2025 | 172,905 |
| `fct_award_course_completion` | university, year, citizenship, course level, field, gender, mode, type of attendance, special course | 2016-2025 | 178,452 |
| `fct_student_residency` | university, year, residence status | 2015-2025 | 3,121 |
| `fct_student_liability_status` | university, year, liability status | 2015-2025 | 5,053 |
| `fct_student_first_nations` | university, year | 2015-2025 | 545 |
| `fct_student_help_assistance` | university, year, HELP type | 2015-2025 | 2,178 |
| `fct_student_help_amount` | university, year, loan type | 2015-2025 | 912 |
| `fct_student_outcome_rate` | university, year, population, equity group, metric | 2011-2025 | 24,621 |
| `fct_student_completion_rate` | university, cohort start year, population, equity group, completion window | 2008-2022 cohorts | 8,303 |
| **Staff** | | | |
| `fct_staff_fte` | university, year, job level, function, gender, organisational unit, work contract | 2017-2025 | 24,202 |
| `fct_staff_fte_ou` | university, year, detailed organisational unit | 2014-2024 | 8,478 |
| `fct_student_staff_ratio` | university, year | 2015-2024 | 430 |
| **Research funding** | | | |
| `fct_research_income` | university, year, income source | 1992-2024 | 23,089 |
| `fct_research_block_grant` | university, year, grant program | 2001-2026 | 4,571 |
| **Finance** | | | |
| `fct_financial_performance` | university, year, sector, income statement line | 2018-2024 | 19,446 |
| `fct_financial_position` | university, year, balance sheet line | 2018-2024 | 12,277 |
| `fct_financial_cash_flow` | university, year, cash flow line | 2018-2024 | 8,610 |
| `fct_financial_metric` | university, year | 2018-2024 | 287 |

### Lookup tables

| Group | Tables |
|---|---|
| Shared | `dim_institution`, `dim_year`, `dim_gender` |
| Students | `dim_residence_status`, `dim_course_level`, `dim_field_of_education`, `dim_mode_of_attendance`, `dim_type_of_attendance`, `dim_special_course`, `dim_liability_status`, `dim_help_type`, `dim_loan_type`, `dim_equity_group` |
| Staff | `dim_staff_duties_classification`, `dim_staff_function`, `dim_org_unit`, `dim_work_contract` |
| Research | `dim_research_income_category`, `dim_research_income_subcategory`, `dim_rbg_program` |
| Finance | `dim_financial_item` |

## Quick start

### R

```r
library(duckdb)

con <- dbConnect(duckdb())
base <- "hf://datasets/lindseyngo66/public-uni/data"
metric <- dbGetQuery(con, sprintf(
  "SELECT institution, year, operating_margin_pct FROM '%s/fct_financial_metric.csv'", base
))
```

### Python

```python
import pandas as pd

base = "hf://datasets/lindseyngo66/public-uni/data"
enrolment = pd.read_csv(f"{base}/fct_student_enrolment.csv", dtype={"institution_code": str})
institution = pd.read_csv(f"{base}/dim_institution.csv", dtype={"institution_code": str})
```

### SQL (DuckDB)

DuckDB can query the files in place, without downloading them first. This example counts overseas commencing students by university network:

```sql
SELECT i.university_group, e.year, SUM(e.student_enrolment) AS students
FROM read_csv('hf://datasets/lindseyngo66/public-uni/data/fct_student_enrolment.csv',
               types = {'institution_code': 'VARCHAR'}) e
JOIN read_csv('hf://datasets/lindseyngo66/public-uni/data/dim_institution.csv',
              types = {'institution_code': 'VARCHAR'}) i USING (institution_code)
WHERE e.citizenship = 'Overseas' AND e.commencing = 'Commencing'
GROUP BY ALL
ORDER BY year, university_group;
```

## Before you analyse

- **Small differences in totals.** The Department slightly adjusts detailed student counts to protect privacy. Their sums can differ a little from the summary tables.

## Sources

All figures come from the Australian Government Department of Education:

- **Higher Education Statistics:** <https://www.education.gov.au/higher-education-statistics>
- **Higher Education Research Data Collection (HERDC):** <https://www.education.gov.au/research-block-grants/resources/research-income-time-series>
- **Research Block Grants:** <https://www.education.gov.au/research-block-grants/resources/research-block-grant-allocations-time-series>
- **Finance publication:** <https://www.education.gov.au/higher-education-publications/finance-publication>
- **TCSI:** <https://www.tcsisupport.gov.au/sites/default/files/2026-12/appendix-a-higher-education-vet-and-pir-provider-codes-and-names.xlsx>

This dataset is not produced or endorsed by the Department of Education.

## Licence

The source data is published by the Australian Government Department of Education under the [Creative Commons Attribution 4.0 International licence (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/). This dataset uses the same licence.

## Contact

Found a problem or have a question? Please [log an issue on GitHub](https://github.com/linhngo66/public-uni/issues).
