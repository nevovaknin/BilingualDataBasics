#### Big Data with Polars

# When data is too big for memory, we don't load it - we describe what we want
# (a "query"), and let a fast engine read only what it needs from disk.
# Polars has a "lazy" mode that does exactly this, with the same syntax as the
# regular (eager) Polars we already know.
#
# Adapted from Grant McDermott's workshop:
# https://grantmcdermott.com/duckdb-polars/
# See also https://docs.pola.rs/user-guide/lazy/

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
# No aws tool? Download with pyarrow instead (slower):
# import pyarrow.dataset as ds
# from pyarrow import fs
# ds.write_dataset(
#     ds.dataset("arrow-datasets/nyc-taxi/year=2012", partitioning="hive",
#                filesystem=fs.S3FileSystem(anonymous=True, region="us-east-2")),
#     "data/nyc-taxi/year=2012", format="parquet",
#     partitioning=["month"], partitioning_flavor="hive",
# )

# Look at how the data is stored:
from pathlib import Path
sorted(str(p) for p in Path("data/nyc-taxi").rglob("*.parquet"))
# - The files are Parquet: a compressed, column-based format.
# - The folders are "Hive-style" partitions: the folder names (year=2012,
#   month=1, ...) are actually columns in the data. A query that only needs
#   month 1 never has to open the other folders.

# Load libraries ---------------------------------------------------------

import time
import polars as pl

# Scan data --------------------------------------------------------------

# pl.read_parquet() would read everything into memory.
# pl.scan_parquet() just points to the files - it returns a LazyFrame:
nyc = pl.scan_parquet(
    "data/nyc-taxi/**/*.parquet", # ** = any sub-folders
    hive_partitioning=True,
)
nyc # printing shows the (naive) query plan, not the data
nyc.collect_schema() # the columns and their types
nyc.head().collect() # peek at the first few rows

# First example ----------------------------------------------------------

# This runs instantly because nothing is computed yet (lazy evaluation) 
# - q1 is just a query:
q1 = (
    nyc
    .group_by("passenger_count")
    .agg(mean_tip=pl.col("tip_amount").mean())
)

# We can see the (optimized) plan that Polars will follow:
print(q1.explain())

# To actually run the query and get a DataFrame, we .collect():
start = time.perf_counter()
dat1 = q1.collect()
time.perf_counter() - start # 180 million rows in ~1 second!

dat1

# Unlike {duckplyr}, Polars never computes anything until you .collect(), so
# there is no risk of accidentally pulling huge data into memory... until you
# .collect() a huge result. To count rows:
nyc.select(pl.len()).collect()

# Aggregation ------------------------------------------------------------

# Filtering on a partition column (month) means Polars only reads 3 of the 12
# folders:
q2 = (
    nyc
    .filter(pl.col("month") <= 3)
    .group_by("month", "passenger_count")
    .agg(pl.col("tip_amount", "fare_amount").mean()) # like across()
)
q2.head().collect()

# The plan only reads the columns it needs ("projection"), and the files for
# months 4-12 show up as empty scans: Parquet SCAN []
print(q2.explain())
# q2.show_graph() # the same plan as a picture (needs graphviz installed)

# Grouping by many values (passenger_count x trip_distance = lots of groups):
q3 = (
    nyc
    .group_by("passenger_count", "trip_distance")
    .agg(pl.col("tip_amount", "fare_amount").mean())
)

start = time.perf_counter()
dat3 = q3.collect()
time.perf_counter() - start

dat3

# Pivot (reshape) --------------------------------------------------------

# We reshape the (much smaller) result after collecting it:
dat3.unpivot(index=["passenger_count", "trip_distance"])
# (LazyFrames can .unpivot() too, but not .pivot() - the new column names
#  depend on the data, so Polars can't plan ahead)

# Joins ------------------------------------------------------------------

mean_tips = nyc.group_by("month").agg(mean_tips=pl.col("tip_amount").mean())
mean_fares = nyc.group_by("month").agg(mean_fares=pl.col("fare_amount").mean())
# (instant again - nothing has been computed yet)

(
    mean_fares
    .join(mean_tips, on="month", how="left")
    .sort("month")
    .collect()
)

# Save -------------------------------------------------------------------

# Write a query result straight to a Parquet file, without going through
# Python's memory:
q2.sink_parquet("data/nyc_q2.parquet")

# Appendix: other interfaces ---------------------------------------------

## DuckDB -------------------------------------------
# DuckDB also works from Python - with SQL:
import duckdb
duckdb.sql("""
    SELECT passenger_count, AVG(tip_amount) AS mean_tip
    FROM read_parquet('data/nyc-taxi/**/*.parquet', hive_partitioning = true)
    GROUP BY passenger_count
""").pl() # .pl() returns a Polars DataFrame

## Ibis ---------------------------------------------
# Ibis is like {dbplyr}: one syntax, many engines (DuckDB, Polars, ...)
import ibis
con = ibis.duckdb.connect() # or ibis.polars.connect()
nyc_ibis = con.read_parquet("data/nyc-taxi/**/*.parquet")
(
    nyc_ibis
    .group_by("passenger_count")
    .agg(mean_tip=nyc_ibis.tip_amount.mean())
    .to_polars()
)
con.disconnect()
