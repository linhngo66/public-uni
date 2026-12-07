library(dplyr)
library(readr)


### Staff
staff_2021 <- read_csv("data-raw/bronze/stg_staff_2021.csv") |> janitor::clean_names()
staff_2025 <- read_csv("data-raw/bronze/stg_staff_2025.csv") |> janitor::clean_names()

staff_pivot <- staff_2021 |> 
  filter(year != 2021) |> 
  bind_rows(staff_2025) |> 
  rename(
    staff_fte = fte_staff_count,
    broad_org_unit = organisational_unit
  ) |> 
  select(-state)

### Student enrollment
student_enrolment_2021 <- read_csv("data-raw/bronze/stg_student_enrolment_2021.csv") |> janitor::clean_names() |> 
  select(1:14)
student_enrolment_2025 <- read_csv("data-raw/bronze/stg_student_enrolment_2025.csv") |> janitor::clean_names() |> 
  select(1:14)

student_enrolment <- student_enrolment_2021 |> 
  filter(year != 2021) |> 
  bind_rows(student_enrolment_2025) |> 
  rename(
    student_enrolment = enrolment_count
  ) |> 
  select(-state)

### Student load
student_load_2021 <- read_csv("data-raw/bronze/stg_student_load_2021.csv") |> janitor::clean_names()
student_load_2025 <- read_csv("data-raw/bronze/stg_student_load_2025.csv") |> janitor::clean_names()

student_load <- student_load_2021 |> 
  filter(year != 2021) |> 
  bind_rows(student_load_2025) |> 
  rename(
    field_of_education     = discipline,
    broad_liability_status = liability_status
  ) |> 
  select(-state)

### Award course completion
award_course_completion_2021 <- read_csv("data-raw/bronze/stg_student_award_course_completion_2021.csv") |> janitor::clean_names() |> 
  select(1:13)
award_course_completion_2025 <- read_csv("data-raw/bronze/stg_student_award_course_completion_2025.csv") |> janitor::clean_names() |> 
  select(1:13)

award_course_completion <- award_course_completion_2021 |> 
  filter(year != 2021) |> 
  bind_rows(award_course_completion_2025) |> 
  select(-state)

# Write csv
write_csv(staff_pivot, "data/fct_staff_fte.csv")
write_csv(student_enrolment, "data/fct_student_enrolment.csv")
write_csv(student_load, "data/fct_student_load.csv")
write_csv(award_course_completion, "data/fct_award_course_completion.csv")
