#### Visualization

# You already know how to design a figure, and the grammar of graphics, from the
# R lessons (02_ggplot_lab.R and 03_figure_design.R). In Python:
#
# - plotnine is {ggplot2} for Python. Unless you are working with people who don't know the grammar of graphics,
#   it's good to stick with the consistent grammar (also makes moving code between R and Python easy). 
# - matplotlib is the classic library. Most Python plots you'll meet (in papers,
#   tutorials, package outputs, AI-written code) are made with it.
# - seaborn is built on top of matplotlib, with shortcuts for statistical plots from tabular data.
#
# The matplotlib and seaborn sections here are a compressed version of
# https://wesmckinney.com/book/plotting-and-visualization

# import libraries with their conventional abbreviations
import matplotlib.pyplot as plt
import pandas as pd
import polars as pl
import seaborn as sns

# Data -------------------------------------------------------------------

# The same tables as in the R lessons (the tactile enumeration data):
participants = pl.read_csv("data/deaf_numer_sinfo.csv").with_columns(
    pl.col("Group").replace({"NH": "Hearing"}).cast(pl.Enum(["Hearing", "Deaf"]))
)

all_trials = (
    pl.from_pandas(pd.read_spss("data/deaf_numer.sav"))
    .cast(pl.Int64)
    .filter(pl.col("block") > 1, ~pl.col("sID").is_in([9, 32]))
    .join(participants, on="sID", how="left")
)

# One row per correct trial:
trials = all_trials.filter(pl.col("acc") == 1).drop("acc")

# One row per participant and number of stimuli:
cells = (
    all_trials
    .group_by("sID", "Group", "sex", "age", "nFingers")
    .agg(
        accuracy=pl.col("acc").mean(),
        mean_rt=pl.col("rt").filter(pl.col("acc") == 1).mean(),
    )
    .sort("sID", "nFingers")
)

# One row per group and number of stimuli:
group_means = (
    cells
    .group_by("Group", "nFingers")
    .agg(pl.col("mean_rt").mean())
    .sort("Group", "nFingers")
)
group_means

# Colorblind-friendly colors (Okabe-Ito):
group_colors = {"Hearing": "#0072B2", "Deaf": "#D55E00"}

# plotnine ---------------------------------------------------------------

# Everything you know from {ggplot2} works here, with four small differences:
# 1. Column names are strings: aes(x="nFingers"), facet_wrap("Group")
# 2. The whole plot is wrapped in (parentheses), and each line STARTS with "+"
# 3. Dots in argument names become underscores: legend.position -> legend_position
# 4. Save with a method: p.save("fig.png", width=15, height=10, units="cm")

from plotnine import aes, geom_line, geom_point, ggplot, labs, scale_color_manual, theme_bw

p = (
    ggplot(group_means, aes(x="nFingers", y="mean_rt", color="Group"))
    + geom_line(size=1)
    + geom_point(size=3)
    + scale_color_manual(values=group_colors)
    + labs(x="Number of stimuli", y="Mean reaction time (ms)", color="")
    + theme_bw()
)
p

# Docs: https://plotnine.org/reference/
# Gallery: https://plotnine.org/gallery/

# matplotlib -------------------------------------------------------------

## Figures and axes -----------------------------------

# A Figure is the whole image. It holds one or more Axes (= panels).
# plt.subplots() makes both:
fig, ax = plt.subplots()
# An empty panel. We draw on it by calling methods of ax.

# {ggplot2} describes a plot, and draws it when it's done.
# matplotlib is a canvas: each command draws one more thing on it.
# So from here on, select a whole block and run it all together.

fig, axs = plt.subplots(1, 2, figsize=(8, 3.5), layout="constrained") # 1 row, 2 columns (figsize is in inches)
axs[0].hist(trials["rt"], bins=50, color="grey")
axs[1].scatter(cells["nFingers"], cells["mean_rt"], alpha=0.4)
fig # end the block with the figure's name to see it

# You will also see code with no fig or ax, like this:
plt.figure() # start a new, empty figure
plt.hist(trials["rt"], bins=50)
# plt.hist() draws on whichever panel was used last. 
# Without plt.figure(), that might be your previous plot! 

## Building a plot ------------------------------------

# Let's recreate the plotnine plot from above.
# There is no aes(): to give each group a color - we loop over the groups.
fig, ax = plt.subplots(figsize=(6, 4), layout="constrained")

for group, color in group_colors.items():
    d = group_means.filter(pl.col("Group") == group)
    ax.plot(
        d["nFingers"], d["mean_rt"],
        color=color,
        marker="o",       # also "s" (square), "^" (triangle), ...
        linestyle="-",    # also "--", ":", ...
        label=group,      # the name for the legend
    )

ax.set(
    title="Reaction time peaks at four stimuli",
    xlabel="Number of stimuli",
    ylabel="Mean reaction time (ms)",
)
ax.set_xticks([1, 2, 3, 4, 5])
ax.legend() # there is no legend until you ask for one

# Annotate with an arrow. xy = where it points, xytext = where the text goes
ax.annotate(
    "Faster again at five",
    xy=(5, 1221), xytext=(3.6, 1080),
    arrowprops={"arrowstyle": "->"},
)
fig

## Saving ---------------------------------------------

# The file type comes from the extension:
fig.savefig("my_first_python_figure.pdf") # vector
# fig.savefig("my_first_python_figure.png", dpi=300) # bitmap, so set the dpi

# Docs: https://matplotlib.org/stable/users/explain/quick_start.html
# Gallery (find a similar plot, copy the code): https://matplotlib.org/stable/gallery/
# Cheat sheets: https://matplotlib.org/cheatsheets/

# seaborn ----------------------------------------------------------------

# seaborn takes a tidy data frame and column names, a bit like aes().
# It needs pandas, so we convert:
cells_pd = cells.to_pandas()
trials_pd = trials.to_pandas()

sns.set_theme(style="whitegrid") # like theme_set(). Affects matplotlib plots too

# hue = color by group. No loop needed:
plt.figure() # seaborn also draws on the last panel used, so start a new one
sns.histplot(trials_pd, x="rt", hue="Group", binwidth=50)

## Automatic summaries --------------------------------

# seaborn often summarizes for you. Here: the mean and a 95% CI at each x.
plt.figure()
sns.lineplot(cells_pd, x="nFingers", y="mean_rt", hue="Group", palette=group_colors)

# Careful! The CI treats every ROW as an independent observation. That's why we
# used cells (one row per participant at each x). What happens with trials_pd?
plt.figure()
sns.lineplot(trials_pd, x="nFingers", y="rt", hue="Group", palette=group_colors)
# (See "What counts as an observation?" in 03_figure_design.R)

## Combining with matplotlib --------------------------

# Most seaborn functions draw on a matplotlib Axes, so we can layer them, and
# then adjust the result with the ax methods we already know:
fig, ax = plt.subplots(figsize=(6, 4), layout="constrained")
sns.stripplot(cells_pd, x="nFingers", y="mean_rt", color="black", alpha=0.4, ax=ax)
sns.pointplot(cells_pd, x="nFingers", y="mean_rt", color="red", linestyle="none", ax=ax)
ax.set(xlabel="Number of stimuli", ylabel="Mean reaction time (ms)")
fig

## Facets ---------------------------------------------

# relplot(), displot() and catplot() make a whole figure, with one panel per
# value of col= and/or row=:
g = sns.relplot(
    cells_pd, x="nFingers", y="mean_rt", col="Group",
    kind="line", units="sID", estimator=None, # one line per participant, no summary
    color="grey", height=3.5,
)
g.set_axis_labels("Number of stimuli", "Mean reaction time (ms)")
# (these functions make their own figure, so they have no ax= argument)

# Also useful for a first look at a new dataset: sns.pairplot(cells_pd)

# Which function do I need? https://seaborn.pydata.org/tutorial/function_overview.html
# Gallery: https://seaborn.pydata.org/examples/index.html

# Interactive plots ------------------------------------------------------

# Hover, zoom, click on the legend. Great for exploring data and for websites,
# but a paper still needs a static figure.

# Plotly is a popular option, and works with Polars:
import plotly.express as px

fig = px.line(
    cells, x="nFingers", y="mean_rt", color="Group",
    line_group="sID", # like group = sID in ggplot
    hover_data=["age", "accuracy"],
    markers=True, color_discrete_map=group_colors,
)
fig # hover over the slowest participant. Who is it?

fig.write_html("my_interactive_figure.html") # opens in any browser

# Docs and gallery: https://plotly.com/python/
# (Plotly works in R too: plotly::ggplotly() turns a ggplot into an interactive plot)

# Other options:
# - Altair: also based on the grammar of graphics. https://altair-viz.github.io/gallery/
# - Bokeh: good for large or streaming data. https://docs.bokeh.org/en/latest/docs/gallery.html

# 3D ---------------------------------------------------------------------

# Three numeric variables, one point per participant:
by_participant = cells.group_by("sID", "Group", "age").agg(
    pl.col("accuracy", "mean_rt").mean()
)

px.scatter_3d(
    by_participant, x="age", y="accuracy", z="mean_rt",
    color="Group", color_discrete_map=group_colors, hover_name="sID",
)
# Drag to rotate. Now stop, and try to read one participant's reaction time...

# On a flat page depth is hard to judge, so 3D rarely works in a static figure.
# Usually better: map the third variable to color or size, or use facets.
# (For real 3D objects, like brains or surfaces, matplotlib can also do it:
# https://matplotlib.org/stable/gallery/mplot3d/)
