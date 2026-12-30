from datetime import date
from pathlib import Path

import polars as pl
from plotnine import (
    aes, annotate, geom_col, geom_errorbar, geom_hline, geom_line, geom_ribbon,
    geom_text, ggplot, labs, scale_color_manual, scale_fill_manual, scale_x_date,
    scale_y_continuous, theme, theme_bw,
)
from scipy import stats

# Works when run from the project folder or from inside project3/
DATA = Path("data") if Path("data").exists() else Path("../data")
OUT = Path("project3/figures") if Path("project3").exists() else Path("figures")
OUT.mkdir(parents=True, exist_ok=True)

# Data ------------------------------------------------------------------

# The taxi files from the Big Data lesson (download commands: top of bigdata.py).
# Nothing is read until .collect().
nyc = pl.scan_parquet(f"{DATA}/nyc-taxi/**/*.parquet", hive_partitioning=True)

# The bill that each company's buttons take a percentage of:
#   Verifone (VTS): fare_amount + extra
#   CMT:            total_amount - tip_amount
bill = (
    pl.when(pl.col("vendor_name") == "VTS")
    .then(pl.col("fare_amount") + pl.col("extra"))
    .otherwise(pl.col("total_amount") - pl.col("tip_amount"))
)

# Did the passenger press a button? Yes if the tip is 20%, 25% or 30% of the
# bill, give or take one cent for rounding.
pressed_button = (
    ((pl.col("tip_amount") - 0.20 * bill).abs() <= 0.011)
    | ((pl.col("tip_amount") - 0.25 * bill).abs() <= 0.011)
    | ((pl.col("tip_amount") - 0.30 * bill).abs() <= 0.011)
)

# Rides with a fare under $15 and a recorded tip, January and February 2012.
# The rows are filtered and the columns are selected BEFORE collecting, so only
# the four columns we need are loaded into memory.
rides = (
    nyc
    .filter(
        pl.col("year") == 2012,
        pl.col("month") <= 2,
        pl.col("fare_amount") < 15,
        pl.col("tip_amount") > 0,
        pl.col("vendor_name").is_in(["CMT", "VTS"]),
    )
    .select(
        company=pl.col("vendor_name").replace({"VTS": "Verifone"}).cast(pl.Categorical),
        day=pl.col("pickup_datetime").dt.date(),
        tip_pct=pl.col("tip_amount") / bill * 100,
        button_pct=pressed_button.cast(pl.Float64) * 100, # 0 or 100, so the mean is a %
    )
    .collect()
)


def mean_ci(values):
    """Mean and 95% CI from a one-sample t-test. One observation = one ride."""
    ci = stats.ttest_1samp(values, 0).confidence_interval(confidence_level=0.95)
    return {"n": len(values), "mean": values.mean(), "low": ci.low, "high": ci.high}


colors = {"Verifone": "#D55E00", "CMT": "#0072B2"} # colorblind-friendly (Okabe-Ito)

# Graph 1 ---------------------------------------------------------------

february = rides.filter(pl.col("day") >= date(2012, 2, 1))
graph1 = pl.DataFrame([
    {"company": company, **mean_ci(february.filter(pl.col("company") == company)["button_pct"])}
    for company in colors
]).with_columns(label=pl.col("mean").round(0).cast(pl.Int64).cast(pl.String) + "%")

# Bars: share of February tips that are exactly 20%, 25% or 30% of the bill.
# Error bars: 95% CI of that share. One observation = one ride.
# (With millions of rides the intervals are too narrow to see.)
p1 = (
    ggplot(graph1, aes(x="company", y="mean", fill="company"))
    + geom_col(width=0.6)
    + geom_errorbar(aes(ymin="low", ymax="high"), width=0.1)
    + geom_hline(yintercept=50, linetype="dashed")
    + geom_text(aes(label="label"), nudge_y=4)
    + annotate("text", x=1.5, y=53, label="Half of tippers")
    + scale_fill_manual(values=colors)
    + scale_y_continuous(limits=(0, 100))
    + labs(
        title="Most tippers just press a button",
        x="Company that made the payment screen",
        y="Tips that match a button (% of rides)",
    )
    + theme_bw(base_size=13)
    + theme(legend_position="none") # the x axis already names the companies
)
p1.save(OUT / "taxi_tips_1.png", width=23, height=13, units="cm", dpi=300)

# Graph 2 ---------------------------------------------------------------

graph2 = pl.DataFrame([
    {"company": company, "day": day, **mean_ci(d["tip_pct"])}
    for (company, day), d in rides.group_by("company", "day")
]).sort("day")

# Lines: mean tip (% of the bill) on each day.
# Bands: 95% CI of that daily mean. One observation = one ride.
# CMT never changed its buttons, so it shows what happens to tips when nothing
# changes. Only Verifone's tips drop, so the drop is not just a change in season.
# (Verifone's line starts on January 2: the data has no Verifone rides on January 1.)
p2 = (
    ggplot(graph2, aes(x="day", y="mean", color="company", fill="company"))
    + geom_ribbon(aes(ymin="low", ymax="high"), alpha=0.3, color="none")
    + geom_line(size=1)
    + annotate(
        "text", x=date(2012, 1, 26), y=22.5, ha="left",
        label="Verifone switches from\ndollar to percent buttons",
    )
    + scale_color_manual(values=colors)
    + scale_fill_manual(values=colors)
    + scale_x_date(
        breaks=[date(2012, 1, 1), date(2012, 1, 15), date(2012, 2, 1), date(2012, 2, 15), date(2012, 2, 29)],
        labels=["Jan 1", "Jan 15", "Feb 1", "Feb 15", "Feb 29"],
    )
    + labs(
        title="When the buttons changed, so did the tips",
        x="Date of ride (2012)",
        y="Average tip (% of the bill)",
        color="Payment screen",
        fill="Payment screen",
    )
    + theme_bw(base_size=13)
)
p2.save(OUT / "taxi_tips_2.png", width=23, height=13, units="cm", dpi=300)

# How wide are the confidence intervals here, compared to Part 1? --------

# Very narrow. In Graph 1 the interval is about 0.1 percentage points wide (about
# 3 million rides per company), too narrow to see. In Graph 2 a daily interval is
# about 0.1 (CMT) to 0.3 (Verifone) points wide, while the drop is about 3 points.
# In Part 1 the intervals are 0.3-0.4 points wide on a 1-6 scale in Graph 1 (143
# participants), about as big as the differences themselves, and 0.2-0.7 points in
# Graph 2, where the widest belongs to the smallest subgroup (Modern, 31 people).
#
# What they do NOT tell us about:
# - Who is missing: cash tips are not recorded, so we only see card payers.
# - Generalizing: these are almost all the rides of two months, not a random
#   sample, so the CI says little about other months, years or cities.
# - Dependence: rides are not independent (the same drivers and passengers appear
#   many times), so the real uncertainty is larger than the interval.
# - Cause: Verifone's tips fall over about ten days (January 16-26), and anything
#   else that happened only in Verifone taxis then is mixed into the change.
# - Our definition: a typed tip that happens to equal 20%, 25% or 30% of the bill
#   is also counted as a button press.
print(graph1.with_columns(width=pl.col("high") - pl.col("low")))
print(
    graph2.with_columns(width=pl.col("high") - pl.col("low"))
    .group_by("company")
    .agg(pl.col("width").median())
)
