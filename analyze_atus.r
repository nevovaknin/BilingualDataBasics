library(tidyverse)
library(arrow)

atus <- read_parquet("data/atus_tidy.parquet")  # the long table made by tidy_atus.r

# one row per respondent, with minutes of sleep and work in separate columns
atus_wide <- atus |>
  mutate(category = case_when(activity == "010101" ~ "sleep",  # 010101 = sleeping
                              str_starts(activity, "0501") ~ "work",  # 0501xx = working
                              .default = "other")) |>  # keep the rest so no respondent disappears
  group_by(id, year, sex, category) |>
  summarise(minutes = sum(minutes), .groups = "drop") |>  # add up the codes inside each category
  pivot_wider(names_from = category, values_from = minutes,  # long to wide
              values_fill = 0)  # no row means 0 minutes

# average daily sleep (in minutes) for each year and sex
sleep_avg <- atus_wide |>
  group_by(year, sex) |>
  summarise(avg_sleep = mean(sleep), .groups = "drop")

print(sleep_avg, n = Inf)  # show all rows

# correlation between time spent sleeping and time spent working
cor(atus_wide$sleep, atus_wide$work) |>
  print()
