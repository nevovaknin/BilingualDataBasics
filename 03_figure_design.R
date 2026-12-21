# ==============================================================================
# Principles of Data Science in Psychology
# Data visualization II: figure design          (week 10, Monday)
#
# Companion script to the lecture. Every figure on the slides is produced
# here, in the order of the slides, with the same data as Thursday's lab.
# Run it line by line (Ctrl/Cmd + Enter) and change things.
#
#   Part 1. Uncertainty
#   Part 2. Colour
#   Part 3. Axes
#   Part 4. From the default figure to a publication figure
#
# Packages: tidyverse, haven, patchwork (composing figures), colorspace
# (simulating colour-vision deficiency), lme4 and lmerTest (the mixed
# model), emmeans, and four easystats packages: datawizard (describing and
# transforming data), parameters, performance and modelbased (estimated
# means and contrasts from a model). Statistics are computed with these
# packages and never typed out as formulas.
# ==============================================================================

library(tidyverse)
library(patchwork)

# Functions from other packages are written as package::function(), so that
# it is always clear where a function comes from. These packages have to be
# installed, and need no library() call: datawizard, parameters, performance,
# modelbased, emmeans, lme4, lmerTest, colorspace, RColorBrewer, viridisLite,
# scales and haven.


# 0. Data -----------------------------------------------------------------------

# The tactile enumeration data from Thursday's lab: partial data from
# Hochman, Cohen, Ben-Shachar & Henik (2020), Cognitive Science,
# https://doi.org/10.1111/cogs.12880
# One to five fingertips are vibrated at the same time, and the participant
# says aloud how many stimuli there were. rt is the time from the start of the
# vibration 
# to the start of the spoken answer, in milliseconds.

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

# The ten group means are used in several places.
group_means <- cells |>
  group_by(Group, nFingers) |>
  summarise(mean_rt = mean(mean_rt), accuracy = mean(accuracy), .groups = "drop")

# One theme for the whole script (Part 4 returns to themes).
theme_set(theme_bw())

# The figures for the slides are saved here at the end of the script.
dir.create("figures", showWarnings = FALSE)


# ==============================================================================
# PART 1. Uncertainty
# ==============================================================================

# 1.0 One model for all the estimates -------------------------------------------------

# Means and their confidence intervals are taken from one model of all the
# trials, and never computed condition by condition. The model is a linear
# mixed model with the same structure as in the paper: the number of stimuli,
# the group and their interaction as fixed effects, and for every participant
# a random intercept and a random effect of the number of stimuli. The part in
# parentheses is what tells the model that trials belong to participants.
# Mixed models are the topic of a separate methods course; here the model is
# a tool for getting honest intervals.

# The number of stimuli as a factor: reaction time rises and then drops.
trials <- trials |>
  mutate(number = factor(nFingers))

# How much of the variance in reaction time lies between participants?
mod_empty <- lmerTest::lmer(rt ~ 1 + (1 | sID), data = trials)
performance::icc(mod_empty)

# The model (takes about a minute). The bobyqa optimizer is used because the
# default one stops with a convergence warning on these data; both give the
# same estimates.
mod_rt <- lmerTest::lmer(
  rt ~ Group * number + (1 + number | sID),
  data    = trials,
  control = lme4::lmerControl(optimizer = "bobyqa")
)
performance::check_convergence(mod_rt)
performance::check_singularity(mod_rt)
parameters::model_parameters(mod_rt, ci_method = "satterthwaite")

# Estimated means and contrasts come from modelbased, with emmeans doing the
# computation. With more than 3,000 rows emmeans skips the small-sample
# (Satterthwaite) degrees of freedom unless the limit is raised, and with 31
# participants they matter.
options(modelbased_backend = "emmeans")
emmeans::emm_options(lmer.df = "satterthwaite", lmerTest.limit = 60000)

# Estimated mean reaction time for each group and number of stimuli,
# and for each number of stimuli averaged over the two groups.
means_group_number <- modelbased::estimate_means(mod_rt, by = c("Group", "number"))
means_group_number

means_number <- modelbased::estimate_means(mod_rt, by = "number")
means_number

# 1.1 One mean, four error bars ----------------------------------------------------

# The 31 participant means at four stimuli.
four <- cells |>
  filter(nFingers == 4)

# describe_distribution() (datawizard) returns the mean, SD, range and n.
four_description <- datawizard::describe_distribution(four, select = "mean_rt")
four_description

# mean_sd() (datawizard) returns mean - SD, mean, mean + SD.
datawizard::mean_sd(four$mean_rt)

# standard_error() (parameters) returns the standard error of the mean.
four_se <- parameters::standard_error(four$mean_rt)
four_se

# The 95% confidence interval at four stimuli, from the model.
four_ci <- means_number |>
  filter(number == 4)
four_ci

# One row per kind of error bar.
four_mean <- four_description$Mean

error_bars <- tibble(
  type  = c("Range", "Mean ± 1 SD", "95% CI", "Mean ± 1 SE"),
  avg   = four_mean,
  lower = c(four_description$Min, four_mean - four_description$SD,
            four_ci$CI_low, four_mean - four_se),
  upper = c(four_description$Max, four_mean + four_description$SD,
            four_ci$CI_high, four_mean + four_se)
) |>
  mutate(type = fct_inorder(type))
error_bars

fig_1_1 <- ggplot(error_bars, aes(x = type, y = avg, ymin = lower, ymax = upper)) +
  geom_pointrange(linewidth = 1, size = 0.8) +
  labs(
    title = "The same 31 participants, four error bars",
    x     = NULL,
    y     = "Mean reaction time at four stimuli (ms)"
  )
fig_1_1

# 1.2 A bar with an error bar, and the data with an interval --------------------------

# The two groups at five stimuli.
five <- cells |>
  filter(nFingers == 5)

# mean_se() is a ggplot2 function that returns the mean and mean ± 1 SE.
fig_bar <- ggplot(five, aes(x = Group, y = mean_rt)) +
  stat_summary(fun = mean, geom = "bar", fill = "grey70") +
  stat_summary(fun.data = mean_se, geom = "errorbar", width = 0.2) +
  labs(title = "Mean ± 1 SE", x = NULL, y = "Mean reaction time (ms)")

# The estimated means and 95% CIs at five stimuli, from the model,
# go to a layer of their own.
five_estimates <- means_group_number |>
  filter(number == 5)
five_estimates

fig_data <- ggplot(five, aes(x = Group, y = mean_rt)) +
  geom_jitter(width = 0.08, height = 0, alpha = 0.4) +
  geom_pointrange(
    data = five_estimates,
    aes(y = Mean, ymin = CI_low, ymax = CI_high),
    colour = "red", position = position_nudge(x = 0.25)
  ) +
  labs(title = "Participants and estimated mean", x = NULL,
       y = "Mean reaction time (ms)")

# patchwork: + puts two plots side by side.
fig_1_2 <- fig_bar + fig_data
fig_1_2

# 1.3 What counts as an observation? ------------------------------------------------

# The same fixed effects in a model that treats every trial as an independent
# observation, as if the 50,690 trials came from 50,690 people.
# This is pseudoreplication (Hurlbert, 1984): repeated measurements analysed as
# if they were independent observations. Trials of one participant resemble each
# other, so the data hold less information than the number of rows suggests.
mod_ignore <- lm(rt ~ Group * number, data = trials)

means_ignore <- modelbased::estimate_means(mod_ignore, by = c("Group", "number"))
means_ignore

estimates_both <- bind_rows(
  as_tibble(means_ignore) |> mutate(model = "Trials treated as independent"),
  as_tibble(means_group_number) |> mutate(model = "Trials within participants")
) |>
  mutate(model = fct_inorder(model))

# Error bars with caps and small points, so that even a very short interval
# stays visible.
fig_1_3 <- ggplot(estimates_both, aes(x = number, y = Mean, colour = Group)) +
  geom_errorbar(aes(ymin = CI_low, ymax = CI_high), width = 0.35,
                position = position_dodge(width = 0.5)) +
  geom_point(size = 1, position = position_dodge(width = 0.5)) +
  facet_wrap(~ model) +
  labs(x = "Number of stimuli", y = "Estimated mean reaction time (ms), 95% CI",
       colour = NULL)
fig_1_3

# 1.4 A comparison within participants -----------------------------------------------

# Four against five stimuli. Every participant did both.
four_five_estimates <- means_number |>
  filter(number %in% c(4, 5))
four_five_estimates

fig_between <- ggplot(four_five_estimates, aes(x = number, y = Mean)) +
  geom_pointrange(aes(ymin = CI_low, ymax = CI_high)) +
  labs(title = "Two means, each with a 95% CI",
       x = "Number of stimuli", y = "Estimated mean reaction time (ms)")

# The comparison itself is a contrast: the estimated difference between two
# numbers of stimuli, with its own interval. estimate_contrasts() returns all
# pairs; the row needed here is five against four.
contrasts_number <- modelbased::estimate_contrasts(mod_rt, contrast = "number")
contrasts_number

five_minus_four <- contrasts_number |>
  filter(Level1 == "number5", Level2 == "number4")
five_minus_four

# One difference per participant, for the points.
differences <- cells |>
  filter(nFingers %in% c(4, 5)) |>
  select(sID, Group, nFingers, mean_rt) |>
  pivot_wider(names_from = nFingers, values_from = mean_rt, names_prefix = "n") |>
  mutate(difference = n5 - n4)

# How many participants are faster at five?
count(differences, faster_at_five = difference < 0)

fig_within <- ggplot(differences, aes(x = "Five minus four", y = difference)) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  geom_jitter(width = 0.08, height = 0, alpha = 0.4) +
  geom_pointrange(
    data = five_minus_four,
    aes(y = Difference, ymin = CI_low, ymax = CI_high),
    colour = "red", position = position_nudge(x = 0.25)
  ) +
  labs(title = "The difference, with a 95% CI",
       x = NULL, y = "Difference in mean reaction time (ms)")

fig_1_4 <- fig_between + fig_within
fig_1_4

# 1.5 Uncertainty around a line ------------------------------------------------------

# geom_ribbon() draws a band between ymin and ymax. number is a factor, so the
# group aesthetic tells ggplot which points to connect.
fig_1_5 <- ggplot(means_group_number,
                  aes(x = number, y = Mean, colour = Group, fill = Group,
                      group = Group)) +
  geom_ribbon(aes(ymin = CI_low, ymax = CI_high), alpha = 0.2, colour = NA) +
  geom_line() +
  geom_point() +
  labs(x = "Number of stimuli", y = "Estimated mean reaction time (ms), 95% CI",
       colour = NULL, fill = NULL)
fig_1_5


# ==============================================================================
# PART 2. Colour
# ==============================================================================

# The Okabe-Ito palette ships with R. Its colours stay distinguishable
# for people with the common forms of colour-vision deficiency.
okabe_ito <- palette.colors(palette = "Okabe-Ito")
okabe_ito

# 2.1 Colour to distinguish: a qualitative scale ---------------------------------------

fig_2_1 <- ggplot(group_means, aes(x = nFingers, y = mean_rt, colour = Group)) +
  geom_line(linewidth = 1) +
  geom_point(size = 3) +
  scale_colour_manual(values = c(Hearing = "#0072B2", Deaf = "#D55E00")) +
  labs(x = "Number of stimuli", y = "Mean reaction time (ms)", colour = NULL)
fig_2_1

# 2.2 Colour to represent values: a sequential scale -----------------------------------

# One tile per participant and number of stimuli; participants ordered by speed.
fig_2_2 <- ggplot(cells, aes(x = factor(nFingers),
                             y = fct_reorder(factor(sID), mean_rt),
                             fill = mean_rt)) +
  geom_tile() +
  scale_fill_viridis_c() +
  labs(x = "Number of stimuli", y = "Participant, ordered by speed",
       fill = "Mean RT (ms)") +
  theme(axis.text.y = element_blank(), axis.ticks.y = element_blank())
fig_2_2

# 2.3 Values with a meaningful midpoint: a diverging scale ------------------------------

# Each participant's reaction time relative to their own average.
# demean() (datawizard) splits a variable into each participant's own mean
# (mean_rt_between) and the deviation from it (mean_rt_within).
deviations <- datawizard::demean(cells, select = "mean_rt", by = "sID")
glimpse(deviations)

fig_2_3 <- ggplot(deviations, aes(x = factor(nFingers),
                                  y = fct_reorder(factor(sID), mean_rt),
                                  fill = mean_rt_within)) +
  geom_tile() +
  scale_fill_gradient2(low = "#2166AC", mid = "white", high = "#B2182B",
                       midpoint = 0) +
  labs(x = "Number of stimuli", y = "Participant, ordered by speed",
       fill = "Relative to\nown mean (ms)") +
  theme(axis.text.y = element_blank(), axis.ticks.y = element_blank())
fig_2_3

# 2.4 Colour to highlight ---------------------------------------------------------------

# Everything in grey, and a second layer for the two participants of interest.
fig_2_4 <- ggplot(cells, aes(x = nFingers, y = accuracy, group = sID)) +
  geom_line(colour = "grey75") +
  geom_line(data = filter(cells, sID %in% c(1, 8)),
            aes(colour = factor(sID)), linewidth = 1.2) +
  scale_colour_manual(values = c("1" = "#D55E00", "8" = "#0072B2")) +
  labs(x = "Number of stimuli", y = "Proportion of correct trials",
       colour = "Participant")
fig_2_4

# The three uses side by side (slide "Three uses of colour").
fig_2_0 <- (fig_2_1 + labs(title = "Distinguish")) +
  (fig_2_2 + labs(title = "Represent values")) +
  (fig_2_4 + labs(title = "Highlight"))
fig_2_0

# 2.5 Too many colours ------------------------------------------------------------------

fig_2_5 <- ggplot(cells, aes(x = nFingers, y = mean_rt, colour = factor(sID))) +
  geom_line() +
  labs(x = "Number of stimuli", y = "Mean reaction time (ms)", colour = "Participant")
fig_2_5

# 2.6 The rainbow scale -----------------------------------------------------------------

fig_rainbow <- fig_2_2 +
  scale_fill_gradientn(colours = rainbow(7)) +
  labs(title = "Rainbow")

fig_2_6 <- fig_rainbow + (fig_2_2 + labs(title = "Viridis"))
fig_2_6

# 2.7 Colour-vision deficiency ----------------------------------------------------------

# Five colours from the ggplot2 default and five from Okabe-Ito, as they are
# and as colorspace::deutan() simulates them for deuteranopia.
swatches <- tibble(
  palette  = rep(c("ggplot2 default", "Okabe-Ito"), each = 5),
  position = rep(1:5, times = 2),
  typical  = c(scales::hue_pal()(5), unname(okabe_ito[2:6]))
) |>
  mutate(simulated = colorspace::deutan(typical)) |>
  pivot_longer(c(typical, simulated), names_to = "vision", values_to = "colour") |>
  mutate(vision = fct_recode(fct_inorder(vision),
                             "Typical colour vision" = "typical",
                             "Simulated deuteranopia" = "simulated"))

fig_2_7 <- ggplot(swatches, aes(x = position, y = palette, fill = colour)) +
  geom_tile(colour = "white", linewidth = 3) +
  scale_fill_identity() +
  facet_wrap(~ vision) +
  labs(x = NULL, y = NULL) +
  theme(axis.text.x = element_blank(), axis.ticks = element_blank(),
        panel.grid = element_blank())
fig_2_7

# 2.8 Scales built for colour-vision deficiency ------------------------------------------

# Five ready-made scales, eight colours each, shown as they are, as
# colorspace::deutan() simulates them for deuteranopia, and in greyscale
# (colorspace::desaturate()).
cvd_scales <- bind_rows(
  tibble(scale  = "Okabe-Ito (qualitative)",
         colour = unname(palette.colors(8, palette = "Okabe-Ito"))),
  tibble(scale  = "ColorBrewer Dark2 (qualitative)",
         colour = RColorBrewer::brewer.pal(8, "Dark2")),
  tibble(scale  = "viridis (sequential)",
         colour = viridisLite::viridis(8)),
  tibble(scale  = "cividis (sequential)",
         colour = viridisLite::cividis(8)),
  tibble(scale  = "ColorBrewer RdBu (diverging)",
         colour = RColorBrewer::brewer.pal(8, "RdBu"))
) |>
  group_by(scale) |>
  mutate(position = row_number()) |>
  ungroup() |>
  mutate(
    scale       = fct_rev(fct_inorder(scale)),
    typical     = colour,
    deuteranopia = colorspace::deutan(colour),
    greyscale   = colorspace::desaturate(colour)
  ) |>
  pivot_longer(c(typical, deuteranopia, greyscale),
               names_to = "view", values_to = "shown") |>
  mutate(view = fct_recode(fct_inorder(view),
                           "Typical colour vision"  = "typical",
                           "Simulated deuteranopia" = "deuteranopia",
                           "Greyscale"              = "greyscale"))

fig_2_cvd <- ggplot(cvd_scales, aes(x = position, y = scale, fill = shown)) +
  geom_tile(colour = "white", linewidth = 1.5) +
  scale_fill_identity() +
  facet_wrap(~ view) +
  labs(x = NULL, y = NULL) +
  theme(axis.text.x = element_blank(), axis.ticks = element_blank(),
        panel.grid = element_blank())
fig_2_cvd

# How to use them in a plot:
#   scale_colour_manual(values = unname(palette.colors(palette = "Okabe-Ito")))
#   scale_colour_brewer(palette = "Dark2")
#   scale_fill_viridis_c()                       # option = "cividis", "magma", ...
#   scale_fill_distiller(palette = "RdBu")
# The ColorBrewer palettes that are flagged as colourblind-friendly:
RColorBrewer::brewer.pal.info |>
  filter(colorblind)

# 2.9 Redundant coding and direct labels -------------------------------------------------

# Group is shown by colour, by point shape and by line type, and the labels
# sit next to the lines, so no legend is needed.
fig_2_8 <- ggplot(group_means, aes(x = nFingers, y = mean_rt, colour = Group,
                                   shape = Group, linetype = Group)) +
  geom_line(linewidth = 1) +
  geom_point(size = 3) +
  geom_text(data = filter(group_means, nFingers == 5),
            aes(label = Group), hjust = 0, nudge_x = 0.15) +
  scale_colour_manual(values = c(Hearing = "#0072B2", Deaf = "#D55E00")) +
  scale_x_continuous(breaks = 1:5, limits = c(1, 5.8)) +
  labs(x = "Number of stimuli", y = "Mean reaction time (ms)") +
  theme(legend.position = "none")
fig_2_8


# ==============================================================================
# PART 3. Axes
# ==============================================================================

# 3.1 Bars start at zero; points may zoom (Thursday, section 4.3) -----------------------

fig_cut <- ggplot(five, aes(x = Group, y = mean_rt)) +
  stat_summary(fun = mean, geom = "bar") +
  coord_cartesian(ylim = c(1200, 1450)) +
  labs(title = "Bars cut at 1,200 ms", x = NULL, y = "Mean reaction time (ms)")

fig_zero <- ggplot(five, aes(x = Group, y = mean_rt)) +
  stat_summary(fun = mean, geom = "bar") +
  labs(title = "Bars from zero", x = NULL, y = "Mean reaction time (ms)")

fig_3_1 <- fig_cut + fig_zero
fig_3_1

# 3.2 The same y axis in every panel, or a free one ---------------------------------------

# Three participants: a fast one, a typical one and a slow one.
speed <- cells |>
  group_by(sID) |>
  summarise(mean_rt = mean(mean_rt)) |>
  arrange(mean_rt)
speed

three <- cells |>
  filter(sID %in% c(speed$sID[1], speed$sID[16], speed$sID[31])) |>
  mutate(participant = fct_reorder(str_c("Participant ", sID), mean_rt))

p_three <- ggplot(three, aes(x = nFingers, y = mean_rt)) +
  geom_line() +
  geom_point() +
  labs(x = "Number of stimuli", y = "Mean reaction time (ms)")

# / puts one plot above the other.
fig_3_2 <- (p_three + facet_wrap(~ participant) + labs(title = "Shared y axis")) /
  (p_three + facet_wrap(~ participant, scales = "free_y") + labs(title = "Free y axis"))
fig_3_2


# ==============================================================================
# PART 4. From the default figure to a publication figure
# ==============================================================================

# The target is a figure in APA style (7th edition). Its parts: a figure number
# in bold; under it a brief, descriptive title in italic title case; the image,
# with text in a sans serif font of 8 to 14 points; a legend inside the borders
# of the figure, its words in title case; and a note under the figure for what
# the title, image and legend do not say. Labels are short.
# https://apastyle.apa.org/style-grammar-guidelines/tables-figures/figures

# Step 0. The default ---------------------------------------------------------------------

# theme_grey() is what ggplot2 uses when no theme is set.
step_0 <- ggplot(cells, aes(x = nFingers, y = mean_rt, colour = Group)) +
  geom_line(aes(group = sID), alpha = 0.25) +
  stat_summary(fun = mean, geom = "line", linewidth = 1.2) +
  stat_summary(fun = mean, geom = "point", size = 3) +
  theme_grey()
step_0

# Step 1. Words: number, title, axis labels with units, note --------------------------------

# In a manuscript the number, title and note are usually typed in the document,
# above and below the image. Here they are part of the plot, so that the whole
# figure can be seen.
step_1 <- step_0 +
  labs(
    title    = "Figure 1",
    subtitle = "Mean Reaction Time by Number of Stimuli and Group",
    x        = "Number of Stimuli",
    y        = "Mean Reaction Time (ms)",
    colour   = "Group",
    caption  = "Note. Thin lines show participants; thick lines show group means. N = 31."
  )
step_1

# Step 2. Scales: colours that survive colour-vision deficiency, readable breaks ------------

step_2 <- step_1 +
  scale_colour_manual(values = c(Hearing = "#0072B2", Deaf = "#D55E00")) +
  scale_y_continuous(breaks = seq(800, 2000, by = 200),
                     labels = scales::label_comma())
step_2

# Step 3. Theme: a plain background and the APA text styles -----------------------------------

# theme_classic() uses a sans serif font; base_size sets the size of all text.
step_3 <- step_2 +
  theme_classic(base_size = 11) +
  theme(
    plot.title            = element_text(face = "bold"),
    plot.subtitle         = element_text(face = "italic"),
    plot.title.position   = "plot",
    plot.caption          = element_text(hjust = 0),
    plot.caption.position = "plot"
  )
step_3

# Step 4. Legend: inside the borders of the figure ---------------------------------------------

# The position is given as a share of the panel: 0 is left or bottom, 1 is
# right or top.
step_4 <- step_3 +
  theme(
    legend.position        = "inside",
    legend.position.inside = c(0.12, 0.86)
  )
step_4

# Step 5. Compose: a second panel and panel tags ------------------------------------------------

# The number, title and note now belong to the whole figure, so the panels
# lose theirs.
panel_rt <- step_4 +
  labs(title = NULL, subtitle = NULL, caption = NULL)

panel_accuracy <- ggplot(cells, aes(x = nFingers, y = accuracy, colour = Group)) +
  geom_line(aes(group = sID), alpha = 0.25) +
  stat_summary(fun = mean, geom = "line", linewidth = 1.2) +
  stat_summary(fun = mean, geom = "point", size = 3) +
  scale_colour_manual(values = c(Hearing = "#0072B2", Deaf = "#D55E00")) +
  labs(x = "Number of Stimuli", y = "Proportion Correct") +
  theme_classic(base_size = 11) +
  theme(legend.position = "none")

step_5 <- panel_rt + panel_accuracy +
  patchwork::plot_annotation(
    tag_levels = "A",
    title      = "Figure 1",
    subtitle   = "Mean Reaction Time and Accuracy by Number of Stimuli and Group",
    caption    = "Note. Thin lines show participants; thick lines show group means. N = 31.",
    theme      = theme(
      plot.title    = element_text(face = "bold"),
      plot.subtitle = element_text(face = "italic"),
      plot.caption  = element_text(hjust = 0)
    )
  )
step_5

# Step 6. Export at the size of the page -----------------------------------------------------------

# Decide the printed size first; text is drawn in points, so it keeps its size
# and the panel grows or shrinks around it.
# PDF is a vector format (sharp at any zoom); PNG is a bitmap and needs dpi.
ggsave("figure_1.pdf", step_5, width = 18, height = 9, units = "cm")
ggsave("figure_1.png", step_5, width = 18, height = 9, units = "cm", dpi = 300)

# The same plot saved at two sizes (slide "Decide the size before the text"):
ggsave("figures/size_small.png", step_4, width = 10, height = 7.5, units = "cm", dpi = 300)
ggsave("figures/size_large.png", step_4, width = 30, height = 22.5, units = "cm", dpi = 100)


# ==============================================================================
# Write the figures used in the slides
# ==============================================================================

ggsave("figures/fig_1_1.png", fig_1_1, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_1_2.png", fig_1_2, width = 20, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_1_3.png", fig_1_3, width = 20, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_1_4.png", fig_1_4, width = 20, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_1_5.png", fig_1_5, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_2_0.png", fig_2_0, width = 30, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_2_1.png", fig_2_1, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_2_2.png", fig_2_2, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_2_3.png", fig_2_3, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_2_4.png", fig_2_4, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_2_5.png", fig_2_5, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_2_6.png", fig_2_6, width = 24, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_2_7.png", fig_2_7, width = 20, height = 7, units = "cm", dpi = 200)
ggsave("figures/fig_2_cvd.png", fig_2_cvd, width = 26, height = 8, units = "cm", dpi = 200)
ggsave("figures/fig_2_8.png", fig_2_8, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_3_1.png", fig_3_1, width = 20, height = 9, units = "cm", dpi = 200)
ggsave("figures/fig_3_2.png", fig_3_2, width = 20, height = 12, units = "cm", dpi = 200)
ggsave("figures/step_0.png", step_0, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/step_1.png", step_1, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/step_2.png", step_2, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/step_3.png", step_3, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/step_4.png", step_4, width = 14, height = 9, units = "cm", dpi = 200)
ggsave("figures/step_5.png", step_5, width = 24, height = 10, units = "cm", dpi = 200)
