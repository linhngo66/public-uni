# Dim coverage test
course_level <- read_data("dim_course_level", text = TRUE)
org_unit <- read_data("dim_org_unit", text = TRUE)
liability <- read_data("dim_liability_status", text = TRUE)
subcategory <- read_data("dim_research_income_subcategory", text = TRUE)
duties <- read_data("dim_staff_duties_classification", text = TRUE)
financial_item <- read_data("dim_financial_item", text = TRUE)
financial_item_pair <- function(statement) {
  with(financial_item[financial_item$statement == statement, ], paste(financial_item_code, financial_item))
}

ref <- list(
  dim_year                   = read_data("dim_year", text = TRUE)$year,
  dim_gender                 = read_data("dim_gender", text = TRUE)$gender,
  dim_citizenship            = unique(read_data("dim_residence_status", text = TRUE)$citizenship),
  dim_residence_status       = read_data("dim_residence_status", text = TRUE)$residence_status,
  dim_course_level_pair      = paste(course_level$detailed_course_level, course_level$broad_course_level),
  dim_field_of_education     = read_data("dim_field_of_education", text = TRUE)$broad_field_of_education,
  dim_mode_of_attendance     = read_data("dim_mode_of_attendance", text = TRUE)$mode_of_attendance,
  dim_type_of_attendance     = read_data("dim_type_of_attendance", text = TRUE)$type_of_attendance,
  dim_special_course         = read_data("dim_special_course", text = TRUE)$special_course,
  dim_liability_status       = liability$detailed_liability_status,
  dim_broad_liability_status = unique(liability$broad_liability_status),
  dim_help_type              = read_data("dim_help_type", text = TRUE)$help_type,
  dim_loan_type              = read_data("dim_loan_type", text = TRUE)$loan_type,
  dim_equity_group           = read_data("dim_equity_group", text = TRUE)$equity_group,
  dim_broad_org_unit         = unique(org_unit$broad_org_unit),
  dim_org_unit_pair          = paste(org_unit$broad_org_unit, org_unit$detailed_org_unit),
  dim_research_category      = read_data("dim_research_income_category", text = TRUE)$category_code,
  dim_research_subcategory_pair = paste(subcategory$category_code, subcategory$subcategory_code),
  dim_rbg_program            = read_data("dim_rbg_program", text = TRUE)$program_code,
  dim_staff_duties_classification = duties$current_duties_classification,
  dim_staff_professional_pair = paste(duties$current_duties_classification, duties$is_professional_classification),
  dim_staff_function         = read_data("dim_staff_function", text = TRUE)$staff_function,
  dim_work_contract          = read_data("dim_work_contract", text = TRUE)$work_contract,
  dim_financial_item_performance = financial_item_pair("Income statement"),
  dim_financial_item_position    = financial_item_pair("Balance sheet"),
  dim_financial_item_cash_flow   = financial_item_pair("Cash flow"),
  financial_sector           = c("Higher education", "VET")
)

pivot_student_rules <- validate::validator(
  year %vin% dim_year,
  citizenship %vin% dim_citizenship,
  paste(detailed_course_level, broad_course_level) %vin% dim_course_level_pair,
  broad_field_of_education_primary %vin% dim_field_of_education,
  broad_field_of_education_secondary %vin% dim_field_of_education,
  gender %vin% dim_gender,
  mode_of_attendance %vin% dim_mode_of_attendance,
  type_of_attendance %vin% dim_type_of_attendance,
  special_course %vin% dim_special_course
)

rules <- list(
  fct_student_enrolment = pivot_student_rules,
  fct_award_course_completion = pivot_student_rules,
  fct_student_load = validate::validator(
    year %vin% dim_year,
    citizenship %vin% dim_citizenship,
    paste(detailed_course_level, broad_course_level) %vin% dim_course_level_pair,
    broad_field_of_education %vin% dim_field_of_education,
    gender %vin% dim_gender,
    broad_liability_status %vin% dim_broad_liability_status
  ),
  fct_student_residency = validate::validator(
    year %vin% dim_year,
    residence_status %vin% dim_residence_status
  ),
  fct_student_liability_status = validate::validator(
    year %vin% dim_year,
    detailed_liability_status %vin% dim_liability_status
  ),
  fct_student_help_assistance = validate::validator(
    year %vin% dim_year,
    help_type %vin% dim_help_type
  ),
  fct_student_help_amount = validate::validator(
    year %vin% dim_year,
    loan_type %vin% dim_loan_type
  ),
  fct_student_outcome_rate = validate::validator(
    year %vin% dim_year,
    equity_group %vin% dim_equity_group
  ),
  fct_student_completion_rate = validate::validator(
    cohort_start_year %vin% dim_year,
    cohort_end_year %vin% dim_year,
    equity_group %vin% dim_equity_group
  ),
  fct_student_first_nations = validate::validator(
    year %vin% dim_year
  ),
  fct_staff_fte = validate::validator(
    year %vin% dim_year,
    gender %vin% dim_gender,
    broad_org_unit %vin% dim_broad_org_unit,
    current_duties_classification %vin% dim_staff_duties_classification,
    paste(current_duties_classification, is_professional_staff) %vin% dim_staff_professional_pair,
    staff_function %vin% dim_staff_function,
    work_contract %vin% dim_work_contract
  ),
  fct_staff_fte_ou = validate::validator(
    year %vin% dim_year,
    paste(broad_org_unit, detailed_org_unit) %vin% dim_org_unit_pair
  ),
  fct_student_staff_ratio = validate::validator(
    year %vin% dim_year
  ),
  fct_research_income = validate::validator(
    year %vin% dim_year,
    category_code %vin% dim_research_category,
    paste(category_code, subcategory_code) %vin% dim_research_subcategory_pair
  ),
  fct_research_block_grant = validate::validator(
    year %vin% dim_year,
    program_code %vin% dim_rbg_program
  ),
  fct_financial_performance = validate::validator(
    year %vin% dim_year,
    paste(financial_item_code, financial_item) %vin% dim_financial_item_performance,
    sector %vin% financial_sector
  ),
  fct_financial_position = validate::validator(
    year %vin% dim_year,
    paste(financial_item_code, financial_item) %vin% dim_financial_item_position
  ),
  fct_financial_cash_flow = validate::validator(
    year %vin% dim_year,
    paste(financial_item_code, financial_item) %vin% dim_financial_item_cash_flow
  ),
  fct_financial_metric = validate::validator(
    year %vin% dim_year
  )
)

for (fact in names(rules)) {
  df <- read_data(fact, text = TRUE)
  cf <- validate::confront(df, rules[[fact]], ref = ref)
  s <- validate::summary(cf)
  year_col <- intersect(c("year", "cohort_start_year"), names(df))[1]
  for (i in seq_len(nrow(s))) {
    test_that(paste0(fact, ": ", s$expression[i]), {
      # Check if the rule could run. 
      expect(!s$error[i], paste("rule error:", s$expression[i]))
      # Group failing rows by the rule's cols: one row per bad value.
      gaps <- NULL
      if (s$fails[i] > 0) {
        cols <- intersect(validate::variables(rules[[fact]][i]), names(df))
        gaps <- validate::violating(df, cf[i]) |>
          dplyr::summarise(n_rows = dplyr::n(),
                           years = paste(sort(unique(.data[[year_col]])), collapse = ","),
                           .by = dplyr::all_of(cols))
      }
      expect(is.null(gaps), paste(c("values not in dim:", utils::capture.output(print(as.data.frame(gaps)))),
                                  collapse = "\n"))
    })
  }
}
