#### Big Data with {duckplyr}

# When data is too big for memory, we don't load it - we describe what we want
# (a "query"), and let a fast engine read only what it needs from disk.
# {duckplyr} lets us write regular {dplyr} code that runs on DuckDB, a fast
# database engine that works directly on files.
#
# Adapted from Grant McDermott's workshop:
# https://grantmcdermott.com/duckdb-polars/
# See also https://duckplyr.tidyverse.org/

# Getting the data -------------------------------------------------------

# We'll use one year (2012) of the New York City taxi data:
# ~180 million rows, ~8.5 GB on disk. Downloading takes 10-20 minutes.
#
# Easiest is the aws command line tool (no AWS account needed):
# https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
# Then run in the terminal (from the project folder):
#   mkdir -p data/nyc-taxi/year=2012
#   aws s3 cp s3://arrow-datasets/nyc-taxi/year=2012 data/nyc-taxi/year=2012 --recursive --no-sign-request
#
# Short on time or disk space? Just get a couple of months (keep the folder
# structure!):
#   aws s3 cp s3://arrow-datasets/nyc-taxi/year=2012/month=1 data/nyc-taxi/year=2012/month=1 --recursive --no-sign-request
#   aws s3 cp s3://arrow-datasets/nyc-taxi/year=2012/month=2 data/nyc-taxi/year=2012/month=2 --recursive --no-sign-request
#
# No aws tool? Download with {arrow} instead (slower):
# arrow::open_dataset("s3://arrow-datasets/nyc-taxi/year=2012") |>
#   arrow::write_dataset("data/nyc-taxi/year=2012", partitioning = "month")

# Look at how the data is stored:
list.files("data/nyc-taxi", recursive = TRUE)
# - The files are Parquet: a compressed, column-based format.
# - The folders are "Hive-style" partitions: the folder names (year=2012,
#   month=1, ...) are actually columns in the data. A query that only needs
#   month 1 never has to open the other folders.

# Load libraries ---------------------------------------------------------

library(duckplyr)
# Notice the message: {duckplyr} overrides the {dplyr} verbs (filter(),
# summarise(), ...) - it is a drop-in replacement for {dplyr}.

# Scan data --------------------------------------------------------------

# This does NOT read the data into memory - it just points to the files:
nyc <- read_parquet_duckdb(
  "data/nyc-taxi/**/*.parquet", # ** = any sub-folders
  options = list(hive_partitioning = TRUE)
)
nyc # printing only reads the first few rows

# First example ----------------------------------------------------------

# This runs instantly because nothing is computed yet (lazy evaluation) 
# - q1 is just a query:
q1 <- nyc |>
  summarise(
    mean_tip = mean(tip_amount),
    .by = passenger_count
  )

# We can see the plan that DuckDB will follow:
explain(q1)

# To actually run the query and pull the result into R, we collect():
start <- Sys.time()
dat1 <- collect(q1)
Sys.time() - start # 180 million rows in ~1 second!

dat1

# {duckplyr} protects you from accidentally pulling huge data into memory:
try(nrow(nyc)) # Error: Materialization would result in more than ... rows
# (this is called "prudence" - see ?read_parquet_duckdb. Use count() instead:)
nyc |> count() |> collect()

# Aggregation ------------------------------------------------------------

# Filtering on a partition column (month) means DuckDB only reads 3 of the 12
# folders:
q2 <- nyc |>
  filter(month <= 3) |>
  summarise(
    across(c(tip_amount, fare_amount), mean),
    .by = c(month, passenger_count)
  )
q2

# The plan only reads the columns it needs ("projection"), and only 3 files:
# Scanning Files: 3/12
explain(q2)

# Grouping by many values (passenger_count x trip_distance = lots of groups):
q3 <- nyc |>
  summarise(
    across(c(tip_amount, fare_amount), mean),
    .by = c(passenger_count, trip_distance)
  )

start <- Sys.time()
dat3 <- collect(q3)
Sys.time() - start

dat3

# Pivot (reshape) --------------------------------------------------------

# {tidyr} functions are not translated to DuckDB, so we reshape the (much
# smaller) result after collecting it:
dat3 |>
  tidyr::pivot_longer(tip_amount:fare_amount)

# Joins ------------------------------------------------------------------

mean_tips <- nyc |> summarise(mean_tips = mean(tip_amount), .by = month)
mean_fares <- nyc |> summarise(mean_fares = mean(fare_amount), .by = month)
# (instant again - nothing has been computed yet)

mean_fares |>
  left_join(mean_tips, by = "month") |>
  arrange(month) |>
  collect()

# Save -------------------------------------------------------------------

# Write a query result straight to a Parquet file, without going through R's
# memory:
compute_parquet(q2, "data/nyc_q2.parquet")

# Appendix: other interfaces ---------------------------------------------

## {duckdb} + {dbplyr} ---------------------------------
# The older way: connect to DuckDB as a database, and {dbplyr} translates
# {dplyr} code to SQL.
con <- DBI::dbConnect(duckdb::duckdb())
nyc_db <- tbl(
  con,
  "read_parquet('data/nyc-taxi/**/*.parquet', hive_partitioning = true)"
)
nyc_db |>
  summarise(mean_tip = mean(tip_amount), .by = passenger_count) |>
  show_query() # see the SQL!
DBI::dbDisconnect(con)

## {arrow} -----------------------------------------
# {arrow} has its own engine, and can also hand data to DuckDB:
nyc_arrow <- arrow::open_dataset("data/nyc-taxi")
nyc_arrow # shows the columns and their types
nyc_arrow |>
  arrow::to_duckdb() |>
  summarise(mean_tip = mean(tip_amount), .by = passenger_count) |>
  collect()
