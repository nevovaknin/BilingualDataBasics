library(tidyverse)
library(arrow)

atus <- read_csv("data/atussum-0325/atussum_0325.dat",  # read the comma-separated file and store it as `atus`
                 col_types = cols(TUCASEID = col_character(), .default = col_double()))  # ID is text, all other columns are numbers

atus_tidy <- atus |>  # start from `atus`; |> passes the result to the next step
  select(id = TUCASEID, year = TUYEAR, sex = TESEX,  # keep these three columns and rename them
         matches("^t\\d{6}$", ignore.case = FALSE)) |>  # also keep columns named: lowercase t + exactly 6 digits
  mutate(sex = factor(sex, levels = c(1, 2), labels = c("Male", "Female"))) |>  # turn codes 1 and 2 into Male and Female
  group_split(year) |>  # cut the table into a list of smaller tables, one per year
  map(\(d) d |>  # repeat the steps below for each table; `d` is the current one
        pivot_longer(matches("^t\\d{6}$", ignore.case = FALSE),  # stack all activity columns (wide to long)
                     names_to = "activity", names_prefix = "t",  # old column names go into `activity`, without the "t"
                     values_to = "minutes") |>  # the numbers go into `minutes`
        filter(minutes > 0)) |>  # keep only activities the person actually did
  list_rbind()  # glue the yearly tables back into one table

write_parquet(atus_tidy, "data/atus_tidy.parquet")  # save the result in the data folder
