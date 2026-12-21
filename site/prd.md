# Public-uni website: PRD and design spec

Dec 21, 2026 · @Linh

## Summary

Build a four-page Quarto website that helps people find, understand and load the Australian higher education tables published on Hugging Face. The tables cover four areas: students, staff, research funding and finances. The site lives in the existing `linhngo66/public-uni` repo and deploys to GitHub Pages at `linhngo66.github.io/public-uni`.

The readers are analysts and researchers who work in R first, then Python and SQL. Many will use an AI copilot, so every page also needs to be readable by one.

The site is done when a new user can go from the home page to a correct first result in R in under ten minutes.

The prototype (`site/prototype.html`) shows the layout and tone. Its facts were updated on 21 December 2026 but may drift again. The DBML file and the data on Hugging Face are the source of truth for table names, grains, years and caveats.

## Current state of the data (21 December 2026)

- 40 tables: 19 fact tables (`fct_`) and 21 lookup tables (`dim_`), in four areas: Students (10 fact tables), Staff (3), Research funding (2), Finance (4).
- The DBML is at `schema/he_warehouse_docs.dbml`. `.github/workflows/sync-diagram.yml` pushes it to dbdocs on every change.
- Hugging Face serves one CSV per table at `data/<table>.csv`. All code on the site reads these CSV files.
- `README.md` at the repo root is both the GitHub readme and the Hugging Face dataset card. Its website link is still a placeholder.

## Where it lives

Keep the site in the same repo, in its own `site/` folder. One repo means the DBML, the data build and the docs change in the same commit, and the site can be rebuilt from the DBML every time it changes. A separate repo would need the DBML copied across and kept in sync by hand.

The site folder is a self-contained Quarto project. It reads from the rest of the repo but never writes to it.

```
public-uni/
├── R/, tests/, data-raw/, data/   # existing ingestion, models and tests
├── schema/
│   └── he_warehouse_docs.dbml    # existing; source of truth for tables
├── README.md                     # existing; GitHub readme and Hugging Face dataset card
├── site/
│   ├── prd.md                    # this spec
│   ├── prototype.html            # exported prototype, for reference only
│   ├── _quarto.yml
│   ├── index.qmd                 # Home
│   ├── bus-matrix.qmd
│   ├── get-started.qmd
│   ├── use-with-ai.qmd
│   ├── styles.scss
│   ├── styles-dark.scss          # dark theme colours, layered on styles.scss
│   ├── package.json              # pins @dbml/core for the build script
│   ├── data/
│   │   └── bus_matrix_meta.csv   # hand-kept fields the DBML lacks
│   └── R/
│       ├── build_site_data.R     # pre-render: writes the bus matrix and table counts
│       └── parse_dbml.js         # DBML to JSON, called by build_site_data.R
└── .github/workflows/
    ├── sync-diagram.yml          # existing; DBML to dbdocs
    └── site.yml                  # new
```

Exclude `prd.md` and `prototype.html` from the render (`render:` list or a leading underscore) so they are not published. Git-ignore `site/node_modules/`, `site/_generated/` and `site/_site/`.

Sources of truth:

| What | Comes from | Notes |
| --- | --- | --- |
| Table names, grain, column names, notes | DBML | Parsed at build time |
| Shared dimensions per fact table | DBML column names and `ref:` to `dim_` tables | Parsed at build time. Some shared columns have no `ref:` (`citizenship`, `commencing`, `broad_liability_status`, `broad_org_unit`), so match on column name too |
| Perturbed | DBML table notes | A table is perturbed when its note contains `**Perturbed.**` |
| Area, safe to add up, short grain | `site/data/bus_matrix_meta.csv` | Hand-kept, one row per fact table; build fails if a fact table is missing or the CSV names one the DBML lacks |
| Page copy, including the years covered on Home | The `.qmd` files | Written by hand. Update the years when new data is published |

Deploy with a GitHub Action on push to `main` when anything under `site/` or `schema/` changes. It installs the latest Quarto (1.9.36 or newer is needed for `llms.txt`), R and Node 22, runs `npm install` in `site/` to get `@dbml/core`, renders `site/` (Quarto runs `R/build_site_data.R` first, as its `pre-render` script), and publishes `site/_site` to GitHub Pages. The data pipeline’s own workflows stay separate.

## Scope for v1

In scope:

- Four pages: Home, Bus matrix, Get started, Use with AI.
- A navbar linking those pages, the dbdocs data dictionary, the GitHub repo and the Hugging Face dataset.
- A bus matrix built from the DBML and the metadata CSV.
- A placeholder Use with AI page. The `SKILL.md` file it will offer is planned for later (see Later, not v1).
- Light and dark themes, and pages that work at phone width.
- `llms.txt` and a Markdown copy of each page, so AI tools can read the site. Set with `llms-txt: true` in `_quarto.yml`. Parts that read badly as text (hero buttons, resource cards, year bars) are swapped for plain lists with `.content-hidden` and `.content-visible when-format="llms-txt"`. The Use with AI page links to `llms.txt`.

Out of scope:

- An R package.
- `SKILL.md` and the copilot test questions.
- Version numbers, release notes or a "last updated" date. Versioning is not decided yet.
- A data dictionary on the site. dbdocs stays the dictionary, and the site links to it.
- A table-comparison tool. The prototype’s earlier “Can I compare two tables?” picker was dropped.
- Search beyond Quarto’s built-in search.
- Running any query when the site builds. All code chunks use `eval: false`.

## Site map and navigation

| Navbar item | Goes to | Notes |
| --- | --- | --- |
| Higher Education Statistics (site title, left) | `index.qmd` |  |
| Get started | `get-started.qmd` |  |
| Use with AI | `use-with-ai.qmd` |  |
| Bus matrix | `bus-matrix.qmd` |  |
| Data dictionary | https://dbdocs.io/linhngo2monashedu/public-uni | Opens dbdocs |
| GitHub | https://github.com/linhngo66/public-uni | Right side, GitHub icon plus label |
| Hugging Face | https://huggingface.co/datasets/lindseyngo66/public-uni | Right side |

Every page shares the same footer. Left: “Source and licence” with the Department of Education attribution and CC BY 4.0. Right: “Something looks wrong?” with a link to GitHub issues (https://github.com/linhngo66/public-uni/issues) for error reports. No date or version.

Table names anywhere on the site link to that table’s dbdocs page: `https://dbdocs.io/linhngo2monashedu/public-uni?table=<name>&schema=public&view=table_structure`.

## Page specs

Copy in the prototype is a starting point. Rewrite any line that no longer matches the DBML or the data.

### Home (`index.qmd`)

Sections, in this order:

1. Hero on the deep teal band. Title: “Australian university statistics, ready to analyse”. One sentence on what the tables cover and that they load from R, Python or SQL. Two buttons: “Quick start” (jumps to the Quick start section) and “Bus matrix”.
2. Overview, with three parts.
   1. What’s included: the count of fact and lookup tables, computed from the DBML (today 19 and 21), then four rows, each with its colour square and a one-line list of topics:
      - Students: enrolments, student load (EFTSL), course completions, HELP, First Nations students, outcome and completion rates.
      - Staff: staff numbers and FTE by job level, function and unit; student-staff ratios.
      - Research funding: research income by source; research block grants (RTP, RSP).
      - Finance: income statement, balance sheet, cash flow and financial health ratios.
   2. Universities covered: all Table A and Table B universities (40 and 4 today). Say that `dim_institution` holds each one’s code, name, state and network, and that `provider_table` filters to Table A. Some student tables (enrolments, load, completions, residency) also include Carnegie Mellon University Australia (Table C) and non-university providers grouped by state (`NUHEP_<state>`). Research, staff and finance tables cover Table A and B only.
   3. Years covered: one horizontal bar per area on a shared axis from 1992 to the latest year, labelled with its range. Written by hand in `index.qmd`. Today: Research funding 1992–2026 (2026 is the planned block grant allocation; research income runs to 2024), Students 2015–2025 (outcome rates from 2011, completion-rate cohorts from 2008), Staff 2014–2025, Finance 2018–2024.
3. Quick start in R, on the soft grey band. Three steps, each a row with a short heading and one line on the left and a code block on the right: install, connect, query your data. A link on the right of the heading reads “Python, SQL and more examples” and goes to Get started.
4. Resources, on white. Three cards linking to Bus matrix, Data dictionary and Use with AI, each with one sentence and an “Open” link. The Use with AI card says the AI guide is coming.

### Bus matrix (`bus-matrix.qmd`)

- Title, then two sentences: read across for what one row means and how it breaks down; read down for which tables share a breakdown. A third sentence points to the data dictionary for column details.
- Before you analyse: a small pale orange box under the intro, above the legend. Two caveats only, both confirmed in the DBML: four tables are perturbed (`fct_student_enrolment`, `fct_student_load`, `fct_award_course_completion`, `fct_staff_fte`; they carry the Perturbed pill in the table), and 2025 staff totals exclude casual staff.
- Legend: the four area colours; filled dot = same definition across tables; hollow dot = different level or meaning, check before comparing; the “Perturbed” pill = values slightly adjusted for privacy.
- The table, one row per fact table (19 today), grouped Students, Staff, Research, Finance. Columns: “Table, and what one row is” (name in monospace linked to dbdocs, grain in grey below, Perturbed pill if flagged), “Safe to add up?” (Yes, Within a year, or a red warning such as Never), then one column per shared dimension: University, Year, Gender, Citizenship, Course level, Field of education, Attendance, Liability status, Equity group.
- Finance tables share only University and Year. `fct_financial_performance` also has `sector` (Higher education or VET), which no other table has, so it gets no column.
- Under the table, one short note on what “Within a year” means (a staff member or balance sheet line present in two years would be counted twice).
- Wide tables scroll sideways in their own box on narrow screens. The page itself never scrolls sideways.

### Get started (`get-started.qmd`)

- Title and one sentence: four steps from install to a first comparison, with tables read straight from Hugging Face.
- A language switch: R, Python, SQL. Use Quarto tabsets with `group="language"` in every step, so choosing a language once changes every step on the page.
- Four steps, each a heading plus one sentence, then the code for the chosen language:
  1. Install once. R uses `type = "binary"` on Windows and Mac, with a commented Linux alternative from Posit Package Manager. Python: `pip install duckdb pandas`. SQL: install the DuckDB CLI and run `duckdb -ui`.
  2. Connect. R loads `httpfs` explicitly (`INSTALL httpfs` and `LOAD httpfs`), because the R package does not install extensions on its own, then defines `he()`. Python defines `he()` returning a `read_csv(...)` call. SQL creates views.
  3. Query one table: student load by field of education.
  4. Combine two tables: research income per unit of student load, totalling each table first, then joining. Link to the bus matrix.
- Reading the CSV files: read `institution_code` as text, as the README does. Left to guess, DuckDB reads it as a number in some tables (research, finance) and as text in others (student tables with `NUHEP_<state>` rows), and the join in step 4 then fails. DuckDB also errors if `types` names a column the file lacks (checked with duckdb 1.5.2). Every `fct_` table and `dim_institution` has `institution_code`; the other `dim_` tables don't. So `he()` adds the type only for those:

  ```r
  he <- function(table) {
    path <- sprintf("hf://datasets/lindseyngo66/public-uni/data/%s.csv", table)
    types <- if (grepl("^fct_|^dim_institution$", table))
      ", types = {'institution_code': 'VARCHAR'}" else ""
    tbl(con, sql(sprintf("SELECT * FROM read_csv('%s'%s)", path, types)))
  }
  ```

  Tested locally with duckdb 1.5.2 on `dim_gender` and on the step 4 join (load and research income).

  Python's `he()` does the same. The SQL views add `types` directly, since both are `fct_` tables.
- DuckDB reads a whole CSV file on every query (`fct_student_enrolment` is about 90 MB). Don't promise that only the needed rows are downloaded. Point people who query a large table often to the download section.
- “Prefer to download the files?”: one Terminal block using `hf download` for all tables, named tables (`data/fct_student_load.csv data/dim_institution.csv`), and a pattern. Files are saved as CSV in `public-uni/data/`. One line notes that people without Python can download single files from the Hugging Face Files tab.
- A pale band at the end: “Just want to look?” (link to the Hugging Face dataset viewer) and “Connection error at work?” (DuckDB downloads `httpfs`; the network may block it or huggingface.co).

### Use with AI (`use-with-ai.qmd`), placeholder in v1

- Title and two sentences: a file that tells an AI copilot what each table means and which totals to avoid is coming; until then, give the copilot the data dictionary.
- Nothing else. The full page is described under Later, not v1. The prototype’s Use with AI artboard shows that future page, not the v1 placeholder.

## Generated content

`site/R/build_site_data.R` runs before render and writes everything below into `site/_generated/`, which is git-ignored. It fails loudly instead of writing a partial file.

### Bus matrix

1. Parse `schema/he_warehouse_docs.dbml` with `@dbml/core` through Node (the repo has no R parser). Pin version 13.1.1 in `site/package.json` and call `new Parser().parse(text, 'dbmlv2')`. The default `'dbml'` parser stops at the first `Records` block (line 588 today); `'dbmlv2'` reads the whole file, checked with 13.1.1. Export tables, columns, notes and refs as JSON.
2. Keep tables starting `fct_`. For each, read the grain from its note (the text after “**Grain:**”) and its columns. Use refs to `dim_` tables where they exist, and column names for the shared columns that have no ref.
3. Map columns to the nine matrix dimensions. Keep this mapping in a small named list in the script, with a comment per exception. Today's mapping:

   | Dimension | Same definition (filled) | Different (hollow) |
   | --- | --- | --- |
   | University | `institution_code` (all 19) | |
   | Year | `year` | `cohort_start_year` (`fct_student_completion_rate`) |
   | Gender | `gender` (enrolment, load, completions, staff FTE) | |
   | Citizenship | `citizenship` (enrolment, load, completions) | `residence_status` (`fct_student_residency`) |
   | Course level | `detailed_course_level` (enrolment, load, completions) | |
   | Field of education | `broad_field_of_education_primary` (enrolment, completions) | `broad_field_of_education`, field of units taught (`fct_student_load`) |
   | Attendance | `mode_of_attendance`, `type_of_attendance` (enrolment, completions) | |
   | Liability status | `detailed_liability_status` (`fct_student_liability_status`) | `broad_liability_status` (`fct_student_load`) |
   | Equity group | `equity_group` (outcome rate, completion rate) | |

4. Join `bus_matrix_meta.csv`, with columns `table`, `area` (Student, Staff, Research or Finance), `safe_to_add` and `short_grain` (optional, to override a long grain). `perturbed` comes from the DBML note, not the CSV. Current values:

   | Table | safe_to_add | perturbed |
   | --- | --- | --- |
   | `fct_student_enrolment` | Yes | TRUE |
   | `fct_student_load` | Yes | TRUE |
   | `fct_award_course_completion` | Yes | TRUE |
   | `fct_student_residency` | Yes | FALSE |
   | `fct_student_liability_status` | Load only | FALSE |
   | `fct_student_first_nations` | Yes | FALSE |
   | `fct_student_help_assistance` | Not across types | FALSE |
   | `fct_student_help_amount` | Yes | FALSE |
   | `fct_student_outcome_rate` | Never | FALSE |
   | `fct_student_completion_rate` | Never | FALSE |
   | `fct_staff_fte` | Within a year | TRUE |
   | `fct_staff_fte_ou` | Within a year | FALSE |
   | `fct_student_staff_ratio` | Never | FALSE |
   | `fct_research_income` | Yes | FALSE |
   | `fct_research_block_grant` | Yes | FALSE |
   | `fct_financial_performance` | Yes | FALSE |
   | `fct_financial_position` | Within a year | FALSE |
   | `fct_financial_cash_flow` | Yes | FALSE |
   | `fct_financial_metric` | Never | FALSE |
5. Write `bus_matrix.csv`. The page renders it with `gt` or raw HTML, not a screenshot, so it stays readable as text.

The build fails if a fact table has no row in the metadata CSV, or the CSV names a table not in the DBML.

### Table counts

Count `fct_` and `dim_` tables in the DBML and write them to `site/_generated/table_counts.csv` for the Home page.

## Design spec

Match the prototype’s look with a Bootstrap theme override in `styles.scss`. Use Quarto’s defaults for anything not listed here.

### Colour

| Token | Light | Use |
| --- | --- | --- |
| ink | #17211f | Body text, table rules |
| muted | #4b5a57 | Secondary text, grain lines |
| line | #d5dedb | Dividers, table row borders |
| soft | #eef4f2 | Pale bands (Resources, Get started end band) |
| deep | #0d4f4a | Hero band, footer |
| student | #0f766e | Student area; links and accents |
| staff | #b4520f | Staff area |
| research | #6b3fa0 | Research area |
| finance | #1f5fad | Finance area (blue, so it stands apart from student teal) |
| caution band | #fbf0e6 | “Before you analyse” box, Perturbed pill background |
| caution text | #8a3b0b | Perturbed pill text |
| warning | #a3230f | “Never” and other warnings in Safe to add up |
| code bg | #10211f | Code blocks |

For dark mode, use Quarto’s `theme: light: [...] dark: [...]` with the same hues: background #0f1716, ink #e6efec, soft #17231f, and the four area colours lightened enough to pass 4.5:1 on the dark background.

### Type

- Headings and body: Hanken Grotesk (Google Fonts), 400/500/600/700.
- Code and table names: JetBrains Mono.
- Body 17px, line height 1.5. h1 clamps from 34px to 54px, h2 32px, h3 20 to 22px. Nothing below 13px.
- Turn off code ligatures so `|>` and `<-` show as typed.

### Components

- Code block: dark background, 10px radius, a header strip with the language label on the left and Quarto’s copy button on the right.
- Area marker: a 10px square in the area colour before table names and area labels.
- Matrix dots: a 16px filled circle for the same definition; a 16px ring with a 4px border for a different level or meaning; an empty cell for no relation. Each dot carries an accessible label.
- Perturbed pill: small rounded label, caution band background, caution text colour, 13px bold.
- Step row: heading and one sentence on the left (about one third), code on the right (two thirds); stacked on narrow screens.
- Resource card: white card, 1px line border, 12px radius, title 24px, one sentence, an “Open” link in the student colour.
- Years bar: a row per area on a shared 1992 to latest-year axis, with the range written inside the bar.

### Layout and accessibility

- Content max width 1200px with 24px side padding; bands run the full width.
- Every page works at 360px wide without sideways page scroll. The bus matrix scrolls inside its own box.
- Text contrast at least 4.5:1, links underlined in body text, visible focus rings, and touch targets at least 44px.
- The matrix uses a real `<table>` with header cells, so screen readers can read it.

## Writing rules for site copy

Run every piece of page copy through the humanizer skill before committing it. In practice that means:

- Plain, specific sentences under 25 words. State the fact; skip the run-up.
- No em or en dashes in prose. Use a comma, colon, full stop or brackets.
- Sentence case for every heading, button and label.
- No “not X but Y” contrasts, one-line closers, or lists of three added for rhythm.
- No sales words (powerful, seamless, robust, unlock) and no inflated claims.
- Bold only for a word the reader must not miss, at most once per section.
- Australian spelling: analyse, organisation, licence (noun).
- Name things the way the data does: “student load (EFTSL)”, “Table A”, “perturbed”.
- Leave code, table names, column names, paths and URLs exactly as they are.

## Build plan for Claude Code

Work in this order and stop for review after steps 3 and 5.

1. Read the repo: `schema/he_warehouse_docs.dbml`, the file names on Hugging Face, and `.github/workflows/`. Write down anything in this spec that the repo contradicts, then ask before going on.
2. Scaffold `site/` with `_quarto.yml` (navbar, footer, theme), `styles.scss` and four empty pages. Render locally.
3. Write `build_site_data.R` and `bus_matrix_meta.csv`, and render the bus matrix page. Review point: check every row against the DBML.
4. Build Home, using the generated table counts.
5. Build Get started with the synced R, Python and SQL tabsets. Review point: run every snippet against Hugging Face.
6. Build the Use with AI placeholder.
7. Add `.github/workflows/site.yml` and turn on GitHub Pages (source: GitHub Actions). Replace the `[TODO: website link]` in `README.md` with the site URL.
8. Run the humanizer pass over all page copy, then check the acceptance criteria.

The prototype at `site/prototype.html` shows layout and style only. Take numbers, names and caveats from the repo.

## Acceptance criteria

- [ ] `quarto render site/` succeeds from a clean checkout after `build_site_data.R` runs.
- [ ] The Action deploys to `linhngo66.github.io/public-uni` on push to `main`.
- [ ] Every fact table in the DBML appears once in the bus matrix, and no other table does.
- [ ] Every table name on the site opens the right dbdocs page.
- [ ] Choosing Python on Get started switches all four steps to Python.
- [ ] Each R step, run in order in a fresh R session, returns rows from Hugging Face.
- [ ] Each Python and SQL step runs the same way and gives the same totals as R.
- [ ] `hf download` for one named table saves it to `public-uni/data/`.
- [ ] Every page works at 360px wide, in light and dark mode, without sideways page scroll.
- [ ] Page copy has passed the humanizer and contains no em dashes.
- [ ] The website link in `README.md` points to the live site.
- [ ] `llms.txt` lists all four pages, and the bus matrix copy gives each dot as text.

## Open items

- Versioning and releases. Until this is decided, the site shows no date, version or release notes.

Settled since the first draft:

- Data format: CSV, at `data/<table>.csv` on Hugging Face.
- Licence: CC BY 4.0 for all the data, as in `README.md`.
- “Within a year”: student enrolment tables add up freely. The DBML notes for `fct_staff_fte` and `fct_staff_fte_ou` say to sum within a year only, and the Table types row says staff numbers, FTE and balances add up only within a year. The dictionary and the bus matrix agree.
- DBML path: `schema/he_warehouse_docs.dbml`.
- Perturbed tables: `fct_student_enrolment`, `fct_student_load`, `fct_award_course_completion` and `fct_staff_fte`, per the DBML. A few 2024 `student_enrolment` and `staff_count` cells are -1.
- Research block grant 2026 is still the planned allocation. Research income runs to 2024.
- Error reports go to GitHub issues (https://github.com/linhngo66/public-uni/issues), as in the README.
- Research tables cover Table A and B only, so the old note about providers outside Tables A and B is gone.

### The prototype

`site/prototype.html` is a single self-unpacking file with four artboards (Home, Bus matrix, Get started, Use with AI). Open it in a browser. To read its markup, decode the `__bundler/manifest` script: each artboard is a gzipped, base64 HTML page whose own `__bundler/template` holds the markup. The Use with AI artboard shows the future page, not the v1 placeholder.

## Later, not v1

Kept here so the work is ready when it starts. Nothing in this section is built in v1.

### Use with AI, full page

- Title and two sentences: a copilot that only sees column names adds up things it shouldn’t; this file tells it what each row means, how to load the data and which totals to avoid.
- Left: “Add it to your project”, with R code that downloads `SKILL.md` from the Hugging Face repo into `.agents/skills/he-data/`, and a table of where the file goes per tool (GitHub Copilot and Posit btw: `.agents/skills/he-data/`; Claude Code: `.claude/skills/he-data/`; chat tools: attach the file).
- Right: “What’s in it”, an extract of the real `SKILL.md`, the first 20 or so lines, read from the generated file at render time.
- A line with the site’s `llms.txt` URL.
- “Check your copilot first”: the four test questions below, each with what a good answer does.

### SKILL.md

A hand-written header (YAML front matter with `name: he-data` and a one-line description; how to load a table in R; the rules), followed by the DBML file as it stands. Written to `site/_generated/SKILL.md` and uploaded to the top level of the Hugging Face repo. The rules:

- Never join two `fct_` tables directly. Total each to shared columns first.
- Never sum or average a Rates table (`fct_student_outcome_rate`, `fct_student_completion_rate`, `fct_student_staff_ratio`, `fct_financial_metric`). Recalculate group figures from the counts or statement lines.
- Don’t add headcounts, FTE or balance sheet lines (`fct_financial_position`) across years.
- Name the latest-year staff caveat: 2025 excludes casual staff.
- In `fct_financial_performance`, expenses are negative, and dual-sector universities need both sectors added for the whole university.
- Use only table and column names that appear in the model.

A data version line at the top waits on the versioning decision.

### Copilot test questions

With the skill loaded, a copilot should handle all four:

1. Which university had the most overseas commencing students in 2024? It filters `fct_student_enrolment` on citizenship and commencing, then sums `student_enrolment`.
2. What was the sector-wide student–staff ratio in 2024? It divides total load by total academic FTE and does not average the published ratios.
3. How many students used a HELP loan? It says a student can use more than one scheme, so schemes can’t be added together.
4. How has academic staffing changed to 2025? It says 2025 excludes casual staff and is not comparable.
