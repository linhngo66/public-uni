library(tidyverse)
library(readr)
library(here)

dim_institution <- read_csv(here("data/dim_institution.csv"))
fct_student_enrolment <- read_csv(here("data/fct_student_enrolment.csv"))
fct_student_load <- read_csv(here("data/fct_student_load.csv"))

# What is the trend in the student-to-academic-staff ratio, overall and by field of education, compared with the sector?
fct_student_staff_ratio <- read_csv(here("data/fct_student_staff_ratio.csv"))

# uni | group | value | year
df <- fct_student_staff_ratio |> 
  inner_join(dim_institution, by = "institution_code") |> 
  filter(provider_table == "A") |> 
  filter(institution_code != 1034) |> 
  filter(institution_code != 2246) 

df |> 
  ggplot(aes(y = student_staff_ratio_academic, x = year)) +
  geom_line(aes(group = institution.x)) +
  facet_wrap(~institution.x)

df |> 
  ggplot(aes(y = student_staff_ratio_professional, x = year)) +
  geom_line(aes(group = institution.x)) +
  facet_wrap(~institution.x)

df |> 
  filter(year >= 2024) |>  
  # filter(university_group %in% c("ATN", "RUN", "Go8")) |> 
  ggplot(aes(
    color = university_group,
    x = student_load_onshore, y = student_staff_ratio_academic,
  )) +
  geom_point() 
  # geom_density2d()

# field of edu
fct_staff_fte_ou <- read_csv(here("data/fct_staff_fte_ou.csv"))
dim_org_unit <- read_csv(here("data/dim_org_unit.csv"))

fct_staff_fte <- read_csv(here("data/fct_staff_fte.csv"))
fct_student_staff_ratio |> 
  filter(institution == "RMIT University") |> 
  filter(year == 2024) |> 
  mutate(fte = staff_fte_academic+ staff_fte_professional) |> 
  select(fte, staff_fte_academic, staff_fte_professional)

fct_staff_fte |> 
  filter(institution == "RMIT University") |> 
  filter(year == 2024) |> 
  group_by(`function`) |>
  summarise(fte = sum(staff_fte))