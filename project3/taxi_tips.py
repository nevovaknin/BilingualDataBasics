from datetime import date
from pathlib import Path

import matplotlib.dates as mdates
import matplotlib.pyplot as plt
import numpy as np
import polars as pl
from scipy import stats

# Works when run from the project folder or from inside project3/
DATA = Path("data") if Path("data").exists() else Path("../data")
OUT = Path("project3/figures") if Path("project3").exists() else Path("figures")
OUT.mkdir(parents=True, exist_ok=True)

# Scan the taxi files lazily (as in bigdata.py). Nothing is read until .collect().
nyc = pl.scan_parquet(f"{DATA}/nyc-taxi/**/*.parquet", hive_partitioning=True)

# Rides paid by card (tip > 0) with a fare under $15, January and February 2012.
# Tip as a percent of the bill before the tip:
#   Verifone (VTS): fare_amount + extra, CMT: total_amount - tip_amount
# "button" = 1 if the tip is (to the cent) 20%, 25% or 30% of that bill, else 0.
bill = (
    pl.when(pl.col("vendor_name") == "VTS")
    .then(pl.col("fare_amount") + pl.col("extra"))
    .otherwise(pl.col("total_amount") - pl.col("tip_amount"))
)
is_button = (
    ((pl.col("tip_amount") - 0.20 * bill).abs() <= 0.011)
    | ((pl.col("tip_amount") - 0.25 * bill).abs() <= 0.011)
    | ((pl.col("tip_amount") - 0.30 * bill).abs() <= 0.011)
)
rides = (
    nyc
    .filter(
        pl.col("year") == 2012,
        pl.col("month") <= 2,
        pl.col("fare_amount") < 15,
        pl.col("tip_amount") > 0,
        pl.col("vendor_name").is_in(["CMT", "VTS"]),
    )
    .with_columns(
        tip_pct=pl.col("tip_amount") / bill * 100,
        button=is_button.cast(pl.Float64),
        company=pl.when(pl.col("vendor_name") == "VTS").then(pl.lit("Verifone")).otherwise(pl.lit("CMT")),
    )
)


def add_ci(d):
    # 95% CI of a mean from n, mean and sd (the same interval as a t-test)
    half = stats.t.ppf(0.975, d["n"] - 1) * d["sd"] / np.sqrt(d["n"])
    return d.with_columns(low=d["mean"] - half, high=d["mean"] + half)


colors = {"Verifone": "#D55E00", "CMT": "#0072B2"}  # colorblind-friendly (Okabe-Ito)
plt.rcParams.update({"font.size": 13})

# Graph 1 ---------------------------------------------------------------
# Bars and dots: share of February card tips that are exactly 20%, 25% or 30% of
# the bill. Lines: 95% CI of that share (a mean of 0/1 values). One observation = one ride.
graph1 = add_ci(
    rides
    .filter(pl.col("month") == 2)
    .group_by("company")
    .agg(n=pl.len(), mean=pl.col("button").mean(), sd=pl.col("button").std())
    .sort("company")
    .collect()
)

fig, ax = plt.subplots(figsize=(9, 5))
ax.bar(graph1["company"], graph1["mean"] * 100, color="lightgrey")
ax.errorbar(
    graph1["company"], graph1["mean"] * 100,
    yerr=[(graph1["mean"] - graph1["low"]) * 100, (graph1["high"] - graph1["mean"]) * 100],
    fmt="o", color="#0072B2",
)
ax.axhline(50, linestyle="--", color="black")
ax.set(
    title="Most tippers just press a button",
    xlabel="Taxi payment screen",
    ylabel="Tippers who pressed a button, % of rides",
    ylim=(0, 100),
)
ax.spines[["top", "right"]].set_visible(False)
fig.tight_layout()
fig.savefig(OUT / "taxi_tips_1.png", dpi=300)

# Graph 2 ---------------------------------------------------------------
# Lines: mean tip (% of the bill) for each day. Bands: 95% CI of that daily mean.
# One observation = one ride. CMT never changed its buttons, so it shows
# what happens to tips when nothing changes.
graph2 = add_ci(
    rides
    .with_columns(day=pl.col("pickup_datetime").dt.date())
    .group_by("day", "company")
    .agg(n=pl.len(), mean=pl.col("tip_pct").mean(), sd=pl.col("tip_pct").std())
    .sort("day")
    .collect()
)

fig, ax = plt.subplots(figsize=(9, 5))
# grey area: the two weeks in which Verifone's tips fall (read off the lines)
ax.axvspan(date(2012, 1, 16), date(2012, 1, 26), color="lightgrey", alpha=0.5)
ax.text(date(2012, 1, 21), 25, "Verifone switches\nto percent buttons", ha="center", va="top", fontsize=11)
for company, color in colors.items():
    d = graph2.filter(pl.col("company") == company)
    ax.fill_between(d["day"], d["low"], d["high"], color=color, alpha=0.3)
    ax.plot(d["day"], d["mean"], color=color, label=company)
ax.set(
    title="When the buttons changed, so did the tips",
    xlabel="Date of ride (2012)",
    ylabel="Average tip, % of the bill",
)
ax.legend(title="Payment screen", frameon=False)
ax.spines[["top", "right"]].set_visible(False)
ax.xaxis.set_major_formatter(mdates.DateFormatter("%b %d"))
fig.tight_layout()
fig.savefig(OUT / "taxi_tips_2.png", dpi=300)

# How wide are the confidence intervals here, compared to Part 1? --------
# Very narrow. In Graph 1 the interval is about 0.11 percentage points wide
# (about 3 million rides per company), so it is hidden behind the dot.
# In Graph 2 a daily interval is about 0.1 (CMT) to 0.3 (Verifone) points of tip,
# while the change we care about is about 3 points. In Part 1 the intervals were
# roughly 0.3 points wide on a 1-6 scale with 143 people, about the size of the effects.
#
# What they do NOT tell us about:
# - Who is missing: cash tips are not recorded, so we only see card payers.
# - Sampling: this is (almost) all rides, not a random sample of passengers,
#   so the CI says little about other months, years or cities.
# - Dependence: rides are not independent (same drivers, same passengers),
#   which makes the real interval wider than the one drawn.
# - Cause: Verifone's screens were switched over about two weeks, and anything else
#   that happened to Verifone taxis in January is mixed into the change.
# - Our definition: "button" means exactly 20%, 25% or 30% to the cent of the bill.
print(graph1.with_columns(width=(pl.col("high") - pl.col("low")) * 100))
print(
    graph2.with_columns(width=pl.col("high") - pl.col("low"))
    .group_by("company")
    .agg(median_width=pl.col("width").median())
)
