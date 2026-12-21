---
pretty_name: Australian Higher Education Statistics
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

# Australian Higher Education Statistics

Data on students, staff, research funding and finances at Australian universities, sourced from the Department of Education.

The Department publishes these figures every year in hundreds of Excel files. Each file has its own layout, and labels change over time. This dataset brings them together into tidy tables that share the same university codes and years, so you can compare universities and track trends without cleaning the files yourself.

| | |
|---|---|
| 🌐 **Website** | [linhngo66.github.io/public-uni](https://linhngo66.github.io/public-uni/) |
| 🤗 **Hugging Face dataset** | [huggingface.co/datasets/lindseyngo66/public-uni](https://huggingface.co/datasets/lindseyngo66/public-uni) |
| 📖 **Data dictionary** | [dbdocs.io/linhngo2monashedu/public-uni](https://dbdocs.io/linhngo2monashedu/public-uni) |
| 💻 **GitHub repository** | [github.com/linhngo66/public-uni](https://github.com/linhngo66/public-uni) |

## Overview

### What's included

40 tables, each one CSV file in the `data/` folder: 19 data tables with the numbers, such as enrolments and income (names start `fct_`), and 21 reference tables that list universities, fields of education and other codes (names start `dim_`).

| Area | What you get | Years |
|---|---|---|
| **Students** | Enrolments, student load (EFTSL), course completions, HELP, First Nations students, outcome and completion rates | 2015–2025 |
| **Staff** | Staff numbers and FTE by job level, function and unit; student-staff ratios | 2014–2025 |
| **Research funding** | Research income by source; research block grants (RTP, RSP) | 1992–2026 |
| **Finance** | Income statement, balance sheet, cash flow and financial health ratios | 2018–2024 |

Student outcome rates start in 2011, and completion rates cover students who started from 2008 to 2022.

The [data dictionary](https://dbdocs.io/linhngo2monashedu/public-uni) describes every table and column, with a diagram of how the tables connect. The [bus matrix](https://linhngo66.github.io/public-uni/bus-matrix.html) shows what one row means in each data table, whether it can be added up, and which tables can be compared.

### Universities covered

All Table A and Table B universities (40 and 4 today), as listed in the Higher Education Support Act.

Some student tables (enrolments, load, completions and residency) also include Carnegie Mellon University Australia (Table C) and non-university providers.

## Before you analyse

- **Four tables are perturbed.** The Department slightly adjusts each count to protect privacy, so totals differ a little from published figures. The [bus matrix](https://linhngo66.github.io/public-uni/bus-matrix.html) tags these tables.
- **2025 staff totals exclude casual staff.** The Department has not yet published casual staff numbers for 2025, so 2025 headcount and FTE leave them out. Earlier years include them.

## Quick start in R

For Python, SQL and more examples, see [Get started](https://linhngo66.github.io/public-uni/get-started.html).

**1. Install once.** These are ready-built packages, so you do not need to compile anything. On Linux, see Get started.

```r
install.packages(c("duckdb", "dplyr", "dbplyr"), type = "binary")
```

**2. Connect.** This gives you `he()`, which opens any table by name.

```r
library(dplyr)
con <- DBI::dbConnect(duckdb::duckdb())
DBI::dbExecute(con, "INSTALL httpfs")
DBI::dbExecute(con, "LOAD httpfs")

he <- function(table) {
  path <- sprintf("hf://datasets/lindseyngo66/public-uni/data/%s.csv", table)
  types <- if (grepl("^fct_|^dim_institution$", table))
    ", types = {'institution_code': 'VARCHAR'}" else ""
  tbl(con, sql(sprintf("SELECT * FROM read_csv('%s'%s)", path, types)))
}
```

**3. Query your data.** Filter and total in DuckDB first, so only the result comes back to your machine.

```r
# Overseas students by university and year
he("fct_student_enrolment") |>
  filter(citizenship == "Overseas") |>
  summarise(students = sum(student_enrolment, na.rm = TRUE),
            .by = c(institution, year)) |>
  collect()
```

## Sources

All figures come from the Australian Government Department of Education:

- [Higher Education Statistics](https://www.education.gov.au/higher-education-statistics)
- [Higher Education Research Data Collection (HERDC) research income](https://www.education.gov.au/research-block-grants/resources/research-income-time-series)
- [Research block grant allocations](https://www.education.gov.au/research-block-grants/resources/research-block-grant-allocations-time-series)
- [Finance publication](https://www.education.gov.au/higher-education-publications/finance-publication)
- [TCSI provider codes and names](https://www.tcsisupport.gov.au/sites/default/files/2026-12/appendix-a-higher-education-vet-and-pir-provider-codes-and-names.xlsx)

This project is not produced or endorsed by the Department of Education.

## Licence

The source data is published by the Australian Government Department of Education under the [Creative Commons Attribution 4.0 International licence (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/). This dataset uses the same licence.

## Contact

Found a problem or have a question? Please [log an issue on GitHub](https://github.com/linhngo66/public-uni/issues).
