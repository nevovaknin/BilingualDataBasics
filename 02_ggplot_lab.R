# ==============================================================================
# Principles of Data Science in Psychology
# Data visualization, lab: ggplot2            (week 9, Thursday)
#
# How to use this file
#   - Open it in Positron (or RStudio) from the project folder, which also holds
#     the folders "data" (deaf_numer.sav, deaf_numer_sinfo.csv) and "targets".
#   - Most of the class is your own work. Each of Parts 1 to 3 starts with a
#     short demonstration; then you work through the part at your own pace.
#   - Run the code line by line (Ctrl/Cmd + Enter) and look at each plot.
#     Every section ends with a TRY IT: a small change to make yourself.
#   - Each part ends with an exercise: recreate a target figure.
#     The scaffold is commented out. Select it, uncomment it
#     (Ctrl/Cmd + Shift + C) and replace every ___ with your own code.
#   - Stuck for more than two minutes? Ask your neighbour, then raise a hand.
#   - Part 4 and Exercise 4 are for home. Finished early? There are bonus
#     questions after each exercise and two challenges near the end.
# ==============================================================================

library(tidyverse)


# 0. Data -----------------------------------------------------------------------

# The tactile enumeration data from the tidyverse lesson: partial data from
# Hochman, Cohen, Ben-Shachar & Henik (2020), Cognitive Science,
# https://doi.org/10.1111/cogs.12880
#
# The task in the paper: a small vibrating motor sits under each fingertip.
# On each trial, one to five fingertips are stimulated at the same time for
# 800 ms, and the participant says aloud, as fast and as accurately as
# possible, how many stimuli there were. The reaction time runs from the start
# of the vibration to the start of the spoken answer. Two groups took part:
# profoundly deaf adults who use Israeli Sign Language, and hearing adults.
#
# Each row of the raw file is one trial.
#
# Put deaf_numer.sav and deaf_numer_sinfo.csv in the "data" folder.
# The steps below repeat the import, cleaning and join from that lesson.

participants <- read_csv(
  "data/deaf_numer_sinfo.csv",
  col_types = cols(
    sID   = col_integer(),
    Group = col_factor(levels = c("NH", "Deaf")),
    sex   = col_factor(levels = c("m", "f")),
    age   = col_integer()
  )
) |>
  mutate(Group = fct_recode(Group, Hearing = "NH"))

all_trials <- haven::read_sav("data/deaf_numer.sav") |>
  mutate(across(everything(), as.integer)) |>
  filter(block > 1, !sID %in% c(9, 32)) |>      # as in the tidyverse lesson
  left_join(participants, by = "sID")

# Table 1: one row per CORRECT TRIAL (about 50,000 rows)
#   sID       participant
#   nFingers  number of fingertips stimulated, 1 to 5
#   rt        reaction time in milliseconds (vibration onset to voice onset)
#   Group     Hearing or Deaf;  sex, age
trials <- all_trials |>
  filter(acc == 1) |>
  select(-acc)

# Table 2: one row per PARTICIPANT and NUMBER OF STIMULI (31 x 5 = 155 rows)
#   accuracy  proportion of correct trials
#   mean_rt   mean reaction time of the correct trials, in milliseconds
cells <- all_trials |>
  group_by(sID, Group, sex, age, nFingers) |>
  summarise(
    accuracy = mean(acc),
    mean_rt  = mean(rt[acc == 1]),
    .groups  = "drop"
  )

glimpse(trials)
glimpse(cells)


# ==============================================================================
# PART 1. From the grammar to code                               (demo, then your turn)
# ==============================================================================

# 1.1 The template --------------------------------------------------------------
#
#   ggplot(data, aes(<mappings>)) +
#     geom_<type>()
#
# Build it one piece at a time and look at what each piece adds.

ggplot(cells)                                    # data only: an empty canvas

ggplot(cells, aes(x = nFingers, y = mean_rt))    # + mappings: scales and axes

ggplot(cells, aes(x = nFingers, y = mean_rt)) +
  geom_point()                                   # + a geometry: the marks

# TRY IT: Put accuracy on the y axis.


# 1.2 Mapping an aesthetic vs setting it ------------------------------------------

# Mapping: inside aes(). The colour depends on a variable, and a legend appears.
ggplot(cells, aes(x = nFingers, y = mean_rt, colour = Group)) +
  geom_point()

# Setting: outside aes(). One fixed value for all points, and no legend.
ggplot(cells, aes(x = nFingers, y = mean_rt)) +
  geom_point(colour = "steelblue")

# A common mistake: a fixed value placed inside aes().
# ggplot treats "steelblue" as data (a variable with one value), gives it the
# first default colour and draws a legend for it.
ggplot(cells, aes(x = nFingers, y = mean_rt)) +
  geom_point(aes(colour = sex))

# TRY IT: Colour the points by sex. Then make every point size 4.
#         Which of the two goes inside aes()?


# 1.3 More aesthetics -------------------------------------------------------------

# colour mapped to a continuous variable gives a colour gradient
ggplot(cells, aes(x = nFingers, y = mean_rt, colour = age)) +
  geom_point()

# alpha (transparency), size and shape can be set ...
ggplot(cells, aes(x = nFingers, y = mean_rt)) +
  geom_point(alpha = 0.4, size = 3, shape = 16)

# ... or mapped
ggplot(cells, aes(x = nFingers, y = mean_rt, colour = Group, shape = sex)) +
  geom_point(size = 3, alpha = 0.6)

ggplot(cells, aes(x = nFingers, y = mean_rt, colour = Group, shape = sex, size = accuracy)) +
  geom_point(alpha = 0.6)

# TRY IT: Map size to accuracy. What does the legend show now?


# 1.4 Lines, and the group aesthetic -------------------------------------------------

# geom_line() connects the points. Without more information it connects
# all of them in one zigzag.
ggplot(cells, aes(x = nFingers, y = mean_rt)) +
  geom_line()

# group = sID tells ggplot which points belong together: one line per participant.
ggplot(cells, aes(x = nFingers, y = mean_rt, group = sID)) +
  geom_line()

# TRY IT: Replace group = sID with group = Group. What do the lines connect now?


# 1.5 Mappings for the whole plot vs for one layer --------------------------------

# Mappings in ggplot() are inherited by every layer:
# the points and the lines are both coloured by Group.
ggplot(cells, aes(x = nFingers, y = mean_rt, group = sID, colour = Group)) +
  geom_line() +
  geom_point()

# A mapping inside one geom applies to that layer only:
# grey lines, coloured points.
ggplot(cells, aes(x = nFingers, y = mean_rt, group = sID)) +
  geom_line(colour = "grey70") +
  geom_point(aes(colour = Group))

# TRY IT: Make the lines coloured by group and the points black.


# 1.6 Labels ----------------------------------------------------------------------

ggplot(cells, aes(x = nFingers, y = mean_rt, group = sID, colour = Group)) +
  geom_line(alpha = 0.5) +
  geom_point() +
  labs(
    title  = "Counting more stimuli takes longer, up to four",
    x      = "Number of stimuli",
    y      = "Mean reaction time (ms)",
    colour = "Group"
  )

# TRY IT: Add a subtitle and a caption inside labs().


# ------------------------------------------------------------------------------
# EXERCISE 1. Recreate targets/target_1.png
# ------------------------------------------------------------------------------

# Open targets/target_1.png and write the code that produces it.
# Things to work out from the figure: which table it uses, which variable is
# on each axis, what makes one line per participant, which variable is mapped
# to colour, and the title, axis titles and legend title.

ggplot(cells, aes(x = nFingers, y = accuracy, group = sID, colour = Group)) +
  geom_line(alpha = 0.5) +
  geom_point() +
  labs(
    title  = "Most participants are accurate for every number of stimuli",
    x      = "Number of stimuli",
    y      = "Proportion of correct trials",
    colour = "Group"
  )

# Bonus: two participants are far less accurate than the rest. Find out who
# they are with filter() on the table (their points are hard to tell apart
# in the figure).


# ==============================================================================
# PART 2. Distributions and amounts                              (demo, then your turn)
# ==============================================================================

# From here on we also use the trial-level table.

# 2.1 One variable: histogram and density ------------------------------------------

# geom_histogram() computes the counts for us: this is a statistic.
ggplot(trials, aes(x = rt)) +
  geom_histogram()

# The number of bins is our choice, and it changes the picture.
ggplot(trials, aes(x = rt)) +
  geom_histogram(bins = 10)

ggplot(trials, aes(x = rt)) +
  geom_histogram(binwidth = 50, fill = "steelblue")

# A density curve is a smoothed histogram.
ggplot(trials, aes(x = rt)) +
  geom_density(fill = "steelblue")

# Several groups: map fill, and set alpha so that the curves stay visible.
ggplot(trials, aes(x = rt, fill = Group)) +
  geom_density(alpha = 0.5)

# TRY IT: Run the histogram with bins = 5 and with bins = 200.
#         What appears and what disappears?


# 2.2 Position ---------------------------------------------------------------------

# By default the bars of a grouped histogram are stacked.
ggplot(trials, aes(x = rt, fill = Group)) +
  geom_histogram(binwidth = 50)

# position = "identity" draws each group from zero, so they overlap.
ggplot(trials, aes(x = rt, fill = Group)) +
  geom_histogram(binwidth = 50, position = "identity", alpha = 0.5)

# TRY IT: Use position = "dodge". Which of the three versions makes the
#         two groups easiest to compare?


# 2.3 A numeric variable across groups ----------------------------------------------

# nFingers is a number, so ggplot sees ONE group and draws one box
# (and warns: "did you forget aes(group = ...)?") ...
ggplot(trials, aes(x = nFingers, y = rt)) +
  geom_boxplot()

# ... factor() turns it into a categorical variable: one box per number.
ggplot(trials, aes(x = factor(nFingers), y = rt)) +
  geom_boxplot()

ggplot(trials, aes(x = factor(nFingers), y = rt)) +
  geom_violin()

# The raw data: 50,000 trials on five vertical lines ...
ggplot(trials, aes(x = factor(nFingers), y = rt)) +
  geom_point()

# ... geom_jitter() spreads them sideways (position again), and a very low
# alpha shows where the trials are dense.
ggplot(trials, aes(x = factor(nFingers), y = rt)) +
  geom_jitter(width = 0.3, alpha = 0.02)

# Layers are drawn in order: the raw data first, the summary on top.
ggplot(trials, aes(x = factor(nFingers), y = rt)) +
  geom_jitter(width = 0.3, alpha = 0.02) +
  geom_boxplot(width = 0.3, outlier.shape = NA, fill = NA, colour = "red")

# TRY IT: Add fill = Group inside aes() of the boxplot with factor(nFingers).
#         How many boxes are there per number of stimuli?


# 2.4 Summaries computed inside the plot ---------------------------------------------

# stat_summary() computes a summary of y at each x and draws it.
ggplot(trials, aes(x = factor(nFingers), y = rt)) +
  geom_jitter(width = 0.3, alpha = 0.02) +
  stat_summary(fun = mean, geom = "point", colour = "red", size = 4)

# One mean per group: map colour, and the summary is computed within groups.
ggplot(trials, aes(x = factor(nFingers), y = rt, colour = Group)) +
  stat_summary(fun = mean, geom = "point", size = 4)

# TRY IT: Draw the median instead of the mean. Then draw both, in two colours.


# 2.5 Amounts ------------------------------------------------------------------------

# geom_bar() counts the rows in each category: here, correct trials per group.
ggplot(trials, aes(x = Group)) +
  geom_bar()

ggplot(trials, aes(x = factor(nFingers), fill = Group)) +
  geom_bar(position = "dodge")

# geom_col() draws values that are already in the data,
# for example a table of means computed with summarise().
group_means <- cells |>
  group_by(Group, nFingers) |>
  summarise(mean_rt = mean(mean_rt), .groups = "drop")

group_means

ggplot(group_means, aes(x = factor(nFingers), y = mean_rt, fill = Group)) +
  geom_col(position = "dodge")

# TRY IT: Remove position = "dodge" from the last plot.
#         Why is the stacked version misleading for means?


# ------------------------------------------------------------------------------
# EXERCISE 2. Recreate targets/target_2.png
# ------------------------------------------------------------------------------

# Open targets/target_2.png. It uses the table of participant means (cells)
# and has three layers, drawn in this order: the raw data, a boxplot, and the
# means in red.

 ggplot(cells, aes(x = nFingers, y = mean_rt, group = nFingers)) +
   geom_jitter(width = 0.1, alpha = 0.5) +
   geom_boxplot(width = 0.4, outlier.shape = NA, fill = NA) +
   stat_summary(fun = mean, geom = "point", colour = "red", size = 4) +
   labs(
     title = "Participants means: raw data, boxplot, and mean (red)",
     x     = "Number of stimuli",
     y     = "Mean reaction time (ms)"
  )

# Question: what happens if x is nFingers and not factor(nFingers)?
# Question: why does the boxplot need outlier.shape = NA here?

# Bonus: compute the mean and the median reaction time of the trials for each
# number of stimuli with group_by() and summarise(). The mean is above the
# median every time. Why?


# ==============================================================================
# PART 3. Scales, coordinates, facets, and saving                (demo, then your turn)
# ==============================================================================

p <- ggplot(trials, aes(x = factor(nFingers), y = rt, colour = Group)) +
  stat_summary(fun = mean, geom = "point", size = 4)
p

# 3.1 Scales --------------------------------------------------------------------------

# A scale controls how data values become positions or colours.
# Axis breaks are set on the scale.
p + scale_y_continuous(breaks = seq(1000, 1500, by = 100))

# Colour scales work the same way.
p + scale_colour_brewer(palette = "Dark2")

p + scale_colour_manual(values = c(Hearing = "grey40", Deaf = "darkorange"))

# A log scale for a skewed variable
ggplot(trials, aes(x = rt)) +
  geom_histogram(bins = 50) +
  scale_x_log10()

# TRY IT: Put a break every 50 ms.


# 3.2 Zooming: coord_cartesian() vs limits ----------------------------------------------

# coord_cartesian() zooms in. All the trials still go into the means.
p + coord_cartesian(ylim = c(900, 1600))

# ylim() removes the trials outside the range first (note the warning),
# so the means are computed from a different dataset. Compare the two plots.
p + ylim(900, 1600)

# TRY IT: Read the mean of the hearing group at four stimuli off both plots.
#         Which one is the mean of the data?


# 3.3 Facets: small multiples ------------------------------------------------------------

ggplot(cells, aes(x = nFingers, y = mean_rt, group = sID)) +
  geom_line() +
  facet_wrap(~ Group)

# one panel per participant
ggplot(cells, aes(x = nFingers, y = mean_rt)) +
  geom_line() +
  geom_point() +
  facet_wrap(~ sID)

ggplot(cells, aes(x = nFingers, y = mean_rt, group = sID)) +
  geom_line() +
  facet_grid(sex ~ Group)

# TRY IT: Draw a histogram of rt from trials with one panel per number of stimuli.


# 3.4 Theme and saving --------------------------------------------------------------------

p + theme_bw()

# ggsave() saves the last plot that was displayed, at the size you give it.
ggsave("my_first_figure.png", width = 15, height = 10, units = "cm")

# TRY IT: Replace theme_bw() with theme_minimal() and with theme_classic().


# ------------------------------------------------------------------------------
# EXERCISE 3. Recreate targets/target_3.png
# ------------------------------------------------------------------------------

# Open targets/target_3.png. This time there is no scaffold.
# Ingredients: the table of participant means; one faint line per participant;
# the mean across participants as a red line with red points (stat_summary
# can draw a line: geom = "line"); one panel per group; a title and axis
# titles; theme_bw().
# Save your figure as exercise_3.png, 20 cm wide and 9 cm high.





# Bonus: show reaction time and accuracy in one figure, with one row of panels
# per measure. The two measures sit in two columns, and facets need them in
# one column, so reshape the data to long format first with pivot_longer()
# (week 1: tidy data). Then use facet_grid(); look up its scales argument.


# ==============================================================================
# PART 4. The same data as a bad figure and as a good figure        (at home)
# ==============================================================================
#
# Monday's lecture gave three answers to the question of what makes a
# visualization good. Each pair below breaks one answer and then repairs it.
# Within a pair the data and the message stay the same; only the design changes.

# 4.1 Answer 1: show the data ------------------------------------------------------------

# Five bars stand in for 31 participants. The fill colour repeats the x axis,
# so the legend adds nothing, and the title names variables.
means_by_number <- cells |>
  group_by(nFingers) |>
  summarise(mean_rt = mean(mean_rt))

bad_1 <- ggplot(means_by_number,
                aes(x = factor(nFingers), y = mean_rt, fill = factor(nFingers))) +
  geom_col(colour = "black", linewidth = 1.5) +
  labs(title = "mean_rt by nFingers") +
  theme_dark()
bad_1

# Every participant is drawn, the summary sits on top of the data,
# and the title states what the reader should see.
good_1 <- ggplot(cells, aes(x = factor(nFingers), y = mean_rt)) +
  geom_jitter(width = 0.1, height = 0, alpha = 0.4) +
  stat_summary(fun = mean, geom = "point", colour = "red", size = 4) +
  labs(
    title    = "Reaction time peaks at four stimuli",
    subtitle = "Black: participants. Red: their mean.",
    x        = "Number of stimuli",
    y        = "Mean reaction time (ms)"
  ) +
  theme_bw()
good_1

# 4.2 Answer 2: use what people decode accurately ----------------------------------------

# Reaction time is mapped to colour. Try to answer from the figure:
# is the deaf group at four stimuli slower than the hearing group at two?
bad_2 <- ggplot(group_means, aes(x = factor(nFingers), y = Group, fill = mean_rt)) +
  geom_tile()
bad_2

# The same ten numbers, with reaction time mapped to position on a common scale.
good_2 <- ggplot(group_means, aes(x = nFingers, y = mean_rt, colour = Group)) +
  geom_line() +
  geom_point(size = 3) +
  labs(
    title  = "The same ten means, read from position",
    x      = "Number of stimuli",
    y      = "Mean reaction time (ms)",
    colour = NULL
  ) +
  theme_bw()
good_2

# 4.3 Answer 3: be truthful --------------------------------------------------------------

# The two groups at five stimuli. The bars start at 1200 ms, so their heights
# no longer stand for the means: one bar is about eleven times as tall as the
# other, while the two means differ by 17%.
five <- cells |>
  filter(nFingers == 5)

bad_3 <- ggplot(five, aes(x = Group, y = mean_rt)) +
  stat_summary(fun = mean, geom = "bar") +
  coord_cartesian(ylim = c(1200, 1450))
bad_3

# Points mark positions, so the axis may start anywhere, and the participants
# show how much the two groups overlap.
good_3 <- ggplot(five, aes(x = Group, y = mean_rt)) +
  geom_jitter(width = 0.08, height = 0, alpha = 0.5, size = 2) +
  stat_summary(fun = mean, geom = "point", colour = "red", size = 4) +
  labs(
    title    = "At five stimuli the groups overlap",
    subtitle = "Black: participants. Red: group means.",
    x        = NULL,
    y        = "Mean reaction time (ms)"
  ) +
  theme_bw()
good_3


# ------------------------------------------------------------------------------
# EXERCISE 4 (at home, in pairs). One message, two figures
# ------------------------------------------------------------------------------

# Choose ONE message:
#   a. Participants differ a lot in how fast they answer.
#   b. Reaction times are skewed: a few trials are very slow.
#   c. Five stimuli are answered faster than four.
#
# Make two figures of the same data for that message.
#   bad.png   breaks at least three things from Monday's lecture, on purpose.
#   good.png  repairs them.
# Under each figure, write comments that name every design choice you made and
# the answer from Monday (1, 2 or 3) that it breaks or follows.
# Save both with ggsave(), 15 cm wide and 10 cm high.
#
# Rules: both figures use the same rows of the same table, and neither changes
# a number. The bad figure may only be bad in its design.




# ------------------------------------------------------------------------------
# CHALLENGES (optional). No target figures and no scaffolds
# ------------------------------------------------------------------------------

# Challenge A. Are slower participants less accurate?
# Build a table with one row per participant: accuracy over all trials and the
# mean reaction time of the correct trials (start from all_trials, which still
# has acc). Draw a scatterplot with a straight line fitted through the points
# (geom_smooth has a method argument). Two participants sit far from the rest:
# label them with their sID (geom_text takes its own data), then add a second
# fitted line, in another colour, that leaves them out. What changed?



# Challenge B. What does trimming do?
# The published analysis removed reaction times below 150 ms and above 2500 ms.
# 1. Draw the histogram of rt in trials, with the removed trials in another
#    colour (between() gives TRUE or FALSE for each trial).
# 2. In one figure, show the mean reaction time at each number of stimuli
#    with and without the removed trials. Which means move the most?


# ==============================================================================
# If you get stuck
# ==============================================================================
#
#   ?geom_point            the help page of any function
#   A "+" at the START of a line is an error; it goes at the END of a line.
#   "object not found": the variable name is misspelled, or it is outside aes().
#   A legend that shows a colour name: a fixed value was put inside aes().
#   Nothing is drawn: there is no geom yet.
#   One box or one zigzag line where you expected several: the grouping
#   variable is a number (use factor()), or group = is missing.


ggplot(cells, aes(x = nFingers, y = mean_rt)) +
  geom_line(aes(group = sID), colour = "grey70", alpha = 0.5) +
  stat_summary(fun = mean, geom = "line", colour = "red", linewidth = 1.5, aes(group = 1)) +
  stat_summary(fun = mean, geom = "point", colour = "red", size = 4) +
  facet_wrap(~ Group) +
  labs(
    title = "In both groups, five stimuli are counted faster than four",
    x     = "Number of stimuli",
    y     = "Mean reaction time (ms)"
  ) +
  theme_bw()

ggsave("exercise_3.png", width = 20, height = 9, units = "cm")

#bad_plot
bad_fig <- ggplot(trials, aes(x = factor(nFingers), y = rt, fill = factor(nFingers))) +
  stat_summary(fun = mean, geom = "col", colour = "black", linewidth = 2) +
  coord_cartesian(ylim = c(1000, 1500)) +
  labs(title = "rt by nFingers") +
  theme_dark()
bad_fig

ggsave("bad.png", bad_fig, width = 15, height = 10, units = "cm")


#good_plot

good_fig <- ggplot(trials, aes(x = rt)) +
  geom_histogram(bins = 60) +
  labs(
    title = "Most reaction times are fast, but a few trials are very slow",
    x     = "Reaction time (ms)",
    y     = "Number of trials"
  ) +
  theme_bw()
good_fig

ggsave("good.png", good_fig, width = 15, height = 10, units = "cm")
