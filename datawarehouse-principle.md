# Kimball Data Warehouse Toolkit Design Assessment Checklist

Dec 7, 2026 · @Linh

## How to use this checklist

Rate each principle against your design with the Rating dropdown: **Meets**, **Partial**, **Gap** or **N/A**. Record the evidence (table names, a sample query, a design document) in the Evidence column so the rating can be checked later.

-   **Source basis.** The principles paraphrase Ralph Kimball and Margy Ross, *The Data Warehouse Toolkit: The Definitive Guide to Dimensional Modeling*, 3rd edition (Wiley, July 2013). Chapter 2, "Kimball Dimensional Modeling Techniques Overview", catalogues most of the techniques; the case-study chapters apply them.
-   **Limitation.** This list was compiled from knowledge of the book, not from the text itself during drafting. Chapter references are given only where the chapter structure was confirmed; page numbers are omitted.
-   **Interpretation, not from the book.** Some performance advice (aggregate tables, physical tuning) was written for 2013-era platforms. On columnar cloud warehouses the modelling principles still apply, but rate the performance items against your platform's behaviour.

## A. Design process and business alignment

The book's four-step design process (introduced in Chapter 3, Retail Sales) orders every design decision: business process, grain, dimensions, facts.

| ID | Principle | What to check | Rating | Evidence |
|---------------|---------------|---------------|---------------|---------------|
| A1 | Model business processes, not departments or reports. | Does each fact table represent one operational activity (orders, shipments, payments) rather than a team's or a report's view? |  |  |
| A2 | Apply the four steps in order: select the process, declare the grain, identify the dimensions, identify the facts. | Can you state all four for every star schema, and was grain fixed before facts were chosen? |  |  |
| A3 | Design from both business requirements and source-data realities. | Were business users involved in modelling sessions, and was source data profiled before the model was finalised? |  |  |
| A4 | The two driving goals are understandability for business users and fast query performance. | Can a business user read table and column names and build a query without IT translating? |  |  |
| A5 | Deliver incrementally, one business process at a time, within an enterprise plan. | Is there a prioritised list of processes, and is each delivery a complete, usable star rather than a partial enterprise model? |  |  |
| A6 | Document the model: high-level diagram, attribute-level detail and source-to-target mapping. | Do these documents exist and match what is deployed? |  |  |

## B. Grain

The grain states exactly what one fact table row represents; the book treats an undeclared or mixed grain as a root cause of design failure.

| ID | Principle | What to check | Rating | Evidence |
|---------------|---------------|---------------|---------------|---------------|
| B1 | Declare the grain in business terms before choosing dimensions or facts. | Is there a one-sentence grain statement per fact table (e.g. "one row per scanned product per sales transaction")? |  |  |
| B2 | Prefer the atomic grain: the lowest level the process captures. | Is the most detailed fact table at source-transaction level, or has detail been summarised away before loading? |  |  |
| B3 | Every row in a fact table has the same grain. | Are there tables mixing daily and monthly rows, or order-header and order-line rows? |  |  |
| B4 | Facts at a different natural grain go to a separate fact table, or are allocated down to the lower grain. | Are header-level amounts (freight, discounts) either allocated to lines or kept in their own header-grain table, never repeated on each line? |  |  |

## C. Fact tables

Fact tables hold the numeric measurements of a process event, at one declared grain, keyed by foreign keys to dimensions.

| ID | Principle | What to check | Rating | Evidence |
|---------------|---------------|---------------|---------------|---------------|
| C1 | Facts are numeric measurements; descriptive text belongs in dimensions. | Are there text columns used for filtering or grouping sitting in fact tables? |  |  |
| C2 | Prefer additive facts. Store ratios and other non-additive values as their additive components. | Are percentages or unit prices stored without the numerator and denominator needed to re-aggregate them correctly? |  |  |
| C3 | Treat semi-additive facts (balances, inventory levels) as non-summable across time. | Are balance facts identified, and do BI definitions average or take period-end values rather than sum across dates? |  |  |
| C4 | Choose the fact table type that matches the measurement: transaction, periodic snapshot or accumulating snapshot. | Does each fact table have a declared type, and do pipeline processes with milestones (order to delivery) use accumulating snapshots? |  |  |
| C5 | Use factless fact tables for events with no measure, and for coverage (what could have happened but did not). | Are attendance, eligibility or promotion-coverage questions answerable? |  |  |
| C6 | No null foreign keys in fact tables; point to a default dimension row such as "Unknown" or "Not applicable". | Count null foreign keys per fact table. Nulls in the measure columns themselves are acceptable. |  |  |
| C7 | Keep operational control numbers (order, invoice, ticket number) in the fact table as degenerate dimensions. | Are transaction numbers present for grouping lines, without an empty dimension table built around them? |  |  |
| C8 | Conformed facts: identical names only where definitions and units are identical. | Do two tables use "revenue" with different definitions? Rename or align them. |  |  |
| C9 | Store facts in a consistent unit and currency; carry conversion factors or both local and standard currency where needed. | Can a user sum a measure across rows without mixing units or currencies? |  |  |
| C10 | Aggregate and consolidated fact tables supplement atomic facts; they never replace them. | Does every aggregate have an atomic table beneath it that it can be rebuilt from? |  |  |

## D. Dimension tables

Dimensions supply the who, what, where, when, how and why of each event; the book holds that their richness determines how useful the warehouse is.

| ID | Principle | What to check | Rating | Evidence |
|---------------|---------------|---------------|---------------|---------------|
| D1 | Dimensions are wide, flat and denormalised, with many verbose descriptive attributes. | Do users have the attributes they filter and group by, without extra joins? |  |  |
| D2 | Resist normalising dimensions into snowflakes; use outriggers sparingly. | Count dimension-to-dimension joins. Each one needs a stated reason. |  |  |
| D3 | Decode cryptic codes into descriptive labels; keep the code too if users know it. | Are there columns holding only codes such as "ST_04" with no matching description? |  |  |
| D4 | Use textual values for flags and indicators. | Are flags readable in a report ("Promotion" / "No promotion") rather than Y/N or 1/0? |  |  |
| D5 | Replace null attribute values with descriptive defaults ("Unknown", "Not applicable"). | Count nulls per dimension attribute. |  |  |
| D6 | Use an explicit date dimension with calendar and fiscal attributes; keep time of day separate. | Are fiscal periods, holidays and weekday flags in a date table, or computed in each query? |  |  |
| D7 | Flatten fixed-depth hierarchies into the dimension; several hierarchies can coexist in one table. | Is product to brand to category held as columns in one product dimension, not separate tables or dimensions? |  |  |
| D8 | Role-playing dimensions: one physical dimension, exposed through separately named views per role. | Do order date, ship date and due date use one date table via views with distinct column names? |  |  |
| D9 | Combine low-cardinality flags and indicators into a junk dimension. | Are miscellaneous flags held in many tiny dimensions or as text in the fact table? |  |  |
| D10 | Split rapidly changing attributes of a large dimension into a mini-dimension. | For a large customer dimension, are frequently changing bands (age, income, score) causing excessive type 2 row growth? |  |  |
| D11 | Handle ragged or variable-depth hierarchies with a bridge table (or a path string). | Can organisation or account hierarchies of uneven depth be rolled up correctly? |  |  |
| D12 | Handle multivalued dimensions (several diagnoses, account holders) with a bridge table and an allocation weighting factor. | Do many-to-many relationships double-count measures when summed? |  |  |
| D13 | Avoid an excessive number of dimensions on one fact table; merge correlated dimensions. | Does any fact table carry dozens of foreign keys, several of which describe the same entity? |  |  |

## E. Keys

Dimension primary keys are warehouse-assigned surrogate keys; operational keys are kept as ordinary attributes.

| ID | Principle | What to check | Rating | Evidence |
|---------------|---------------|---------------|---------------|---------------|
| E1 | Use meaningless integer surrogate keys as dimension primary keys and fact foreign keys. | Do any fact tables join to dimensions on source-system or "smart" keys? |  |  |
| E2 | Keep the natural (operational) key as an attribute in the dimension. | Can each dimension row be traced to its source record? |  |  |
| E3 | Provide a durable key that stays constant across all type 2 versions of the same entity. | Can you select every historical version of one customer without parsing natural keys from several sources? |  |  |
| E4 | The date dimension is the accepted exception: a meaningful key such as YYYYMMDD is acceptable there. | Is the date key convention consistent across all fact tables, including a default row for unknown dates? |  |  |

## F. Slowly changing dimensions

The 3rd edition catalogues SCD types 0 to 7: 0 retain original, 1 overwrite, 2 add new row, 3 add new attribute, 4 mini-dimension, 5 mini-dimension plus type 1 outrigger, 6 type 1 attributes added to a type 2 dimension, 7 dual type 1 and type 2 dimensions.

| ID | Principle | What to check | Rating | Evidence |
|---------------|---------------|---------------|---------------|---------------|
| F1 | Choose the change-handling technique per attribute, not per table, based on business need. | Is there a documented SCD type for every dimension attribute? |  |  |
| F2 | Track history (type 2) where analysis must reflect the attribute value at the time of the event. | Do reports by region or segment show history as it was, where the business requires it? |  |  |
| F3 | Type 2 rows carry row effective date, row expiration date and a current-row indicator. | Are these columns present, non-overlapping and with exactly one current row per durable key? |  |  |
| F4 | Fact rows link to the dimension version in effect when the event occurred. | Does the ETL surrogate-key lookup use the event date, not the load date or the current row? |  |  |
| F5 | When users need both "as was" and "as is" views, provide them (type 6 or type 7) rather than forcing one. | Can users report on both historical and current attribute values? |  |  |
| F6 | Type 1 overwrites invalidate aggregates built on the changed attribute. | Is there a process to rebuild affected aggregates after type 1 changes? |  |  |

## G. Integration: conformed dimensions and bus architecture

Conformed dimensions, planned on the enterprise bus matrix, are what turn separate stars into one integrated warehouse (introduced in Chapter 4, Inventory).

| ID | Principle | What to check | Rating | Evidence |
|---------------|---------------|---------------|---------------|---------------|
| G1 | Share conformed dimensions across business processes: identical tables, or strict subsets of rows or columns (shrunken dimensions). | Do two fact tables use different customer or product tables with different keys or labels? |  |  |
| G2 | Maintain an enterprise bus matrix: business processes as rows, conformed dimensions as columns. | Does the matrix exist, is it current, and does it drive delivery priorities? |  |  |
| G3 | Avoid independent, stovepipe data marts. | Has any mart been built with its own private versions of shared dimensions? |  |  |
| G4 | Combine processes by drilling across: query each fact table separately, then merge results on conformed attributes. | Do any queries or views join two fact tables directly on their foreign keys? |  |  |
| G5 | Shrunken roll-up dimensions must conform to their base dimension (same attribute names, definitions and values). | Is a monthly or brand-level dimension derived from the base date or product dimension rather than built separately? |  |  |
| G6 | Conformed dimensions require data governance: agreed definitions and named stewards. | Is there an owner for each conformed dimension and an agreed definition for each attribute? |  |  |

## H. Architecture, ETL and data quality

Kimball's architecture separates the back room (extraction, transformation, staging) from a dimensional presentation area that users query. The ETL chapters describe 34 ETL subsystems; the items below cover those most relevant to model integrity.

| ID | Principle | What to check | Rating | Evidence |
|---------------|---------------|---------------|---------------|---------------|
| H1 | The presentation area is dimensional, holds atomic detail, and is organised around the bus architecture. | Is the queryable layer star schemas at atomic grain, rather than only summaries? |  |  |
| H2 | Users do not query the back room: staging or normalised integration layers are not the reporting interface. | Do reports or analysts query staging or normalised tables directly? |  |  |
| H3 | Run a surrogate key pipeline that swaps natural keys for current surrogate keys on every fact load. | Are unmatched natural keys routed to a default row or error handling rather than dropped silently? |  |  |
| H4 | Handle late-arriving facts and late-arriving (early-arriving fact) dimensions explicitly. | Is there a defined process, such as inserting a placeholder dimension row and updating it later? |  |  |
| H5 | Apply data quality screens and record failures in an error event schema. | Are quality failures logged with enough detail to report on them over time? |  |  |
| H6 | Use an audit dimension to record lineage and quality metadata for each fact row or load. | Can a user tell which load produced a row and whether it passed quality checks? |  |  |

## I. Usability and performance

The book judges a design by whether business users can navigate it and get fast answers.

| ID | Principle | What to check | Rating | Evidence |
|---------------|---------------|---------------|---------------|---------------|
| I1 | Use consistent business vocabulary for table and column names across the warehouse. | Does the same concept carry the same name in every star? |  |  |
| I2 | Aggregates should be navigated transparently, so users and BI tools query the base model and get aggregate speed. | Must users choose between base and aggregate tables themselves? |  |  |
| I3 | Aggregate tables use shrunken conformed dimensions and are kept consistent with the atomic data. | Do totals from aggregates match totals from atomic facts? |  |  |
| I4 | Model so that common business questions need simple, predictable star joins. | Do frequent reports need complex SQL, subqueries or many-table joins? |  |  |

## J. Common modelling mistakes to check for

Kimball and Ross list ten common dimensional modelling mistakes; they are paraphrased below in the order the authors rank them, most serious first. Their exact chapter location in the 3rd edition was not confirmed. Rate "Meets" where the mistake is absent.

| ID | Mistake to avoid | Related items | Rating | Evidence |
|---------------|---------------|---------------|---------------|---------------|
| J1 | Failing to conform facts and dimensions across fact tables. | C8, G1 |  |  |
| J2 | Expecting business users to query normalised atomic data. | H1, H2 |  |  |
| J3 | Designing the model from a specific report instead of from the business process. | A1 |  |  |
| J4 | Not declaring the grain, or not keeping every row to it. | B1, B3 |  |  |
| J5 | Joining facts to dimensions on operational or smart keys instead of surrogate keys. | E1 |  |  |
| J6 | Relying on more hardware to solve all performance problems instead of design (aggregates, model shape). | I2, I3 |  |  |
| J7 | Ignoring the need to track changes in dimension attributes. | F1, F2 |  |  |
| J8 | Splitting hierarchies and hierarchy levels into separate dimensions. | D7 |  |  |
| J9 | Restricting verbose descriptive attributes in dimensions to save space. | D1, D3 |  |  |
| J10 | Putting text attributes used for filtering and grouping in the fact table. | C1 |  |  |

## Sources

-   Kimball, R. and Ross, M., *The Data Warehouse Toolkit: The Definitive Guide to Dimensional Modeling*, 3rd ed., Wiley, 2013, ISBN 978-1-118-53080-1. Publisher-confirmed edition and chapter titles: [Wiley-VCH listing](https://www.wiley-vch.de/en/areas-interest/computing-computer-sciences/the-data-warehouse-toolkit-978-1-118-53080-1), [O'Reilly listing](https://oreilly.com/library/view/the-data-warehouse/9781118530801). Principle content is paraphrased from knowledge of the book, not checked against its text in this drafting.