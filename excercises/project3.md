# Project 3: Visualization

A mini-project to practice telling a story with graphs in Python and R. In Parts 1 and 2, you will import a dataset from the internet and make two graphs. You already have the headlines. Your job is to make graphs that tell the same story. In Part 3, you will take one of your graphs further and try new ways of showing uncertainty.

- **Deadline:** Monday, 4 January 2027, on Moodle.
- **Work and submit individually.**
- **Both languages:** do one of Parts 1 and 2 in R and the other in Python. You choose which.

For every graph:

- Use the headline as the title. A reader should be able to see that it is true (or how true it is) without reading anything else. These are presentation graphs, made for a slide or a talk; in Part 3 you will turn one of them into a manuscript figure.
- Add confidence intervals where they are needed. For every interval you draw, say in a comment above the plotting code what it is (for example, a 95% CI of a mean) and what counts as one observation.
- Label the axes in plain language (no variable names), and use colorblind-friendly colors.
- Save the graph to a file from your script.

## Part 1: Who is the norm?

[Bloy & Malovicki-Yaffe (2026)](https://doi.org/10.1093/pnasnexus/pgag355) asked Haredi Israelis two kinds of questions: what they themselves think, and what they think people in Haredi society think. Participants were divided into four subgroups, from Modern to Conservative.

### Instructions

1. Open the paper and find the link to the open data. Import the data for Study 1 with a script, `haredi_norms.R` or `haredi_norms.py`.

2. Get to know the data. Variables ending in `_p` are private attitudes, and variables ending in `_n` are perceived norms, both on a scale from 1 to 6. In which of the four domains does a *higher* score mean *more conservative*? In which does it mean *less*?

3. Make a graph with the headline **"Even the most conservative subgroup sees the norm as more conservative than itself"**.

4. Make a graph with the headline **"The most modern Haredim see the norm as most conservative"** (warning: this claim is slightly weaker than the first one given the data).

## Part 2: Who decides how much you tip?

When you pay for a New York taxi by card, the screen offers three tip buttons. In 2012, there were two companies making these screens: CMT and Verifone (`VTS` in the data). CMT's buttons were 20%, 25%, and 30%. Verifone's buttons were the same for fares of $15 or more, but for fares under $15 they were $2, $3, and $4. Then, [in January 2012](https://gothamist.com/news/fare-gouging-taxi-tip-default-settings-die-this-week), Verifone switched to percentages for all fares. Did the passengers change their tips too?

(For more on this, see [Haggag & Paci, 2014](https://doi.org/10.1257/app.6.3.1).)

### Instructions

1. Use the New York City taxi data from the Big Data lesson. You only need January and February 2012 (about 1.6 GB). The download commands are at the top of `bigdata.R` and `bigdata.py`.

2. Make a new script, `taxi_tips.R` or `taxi_tips.py`. Keep only rides with a fare under $15 and a tip above 0. (Cash tips are not recorded, so a tip of 0 does not tell us that the passenger didn't tip.) Do as much as possible *before* collecting the data into memory.

3. Make a graph with the headline **"Most tippers just press a button"**, using the rides from February. (Hint: the two companies calculate percentages differently. Verifone uses `fare_amount + extra`. CMT uses the whole bill before the tip: `total_amount - tip_amount`.)

4. Make a graph with the headline **"When the buttons changed, so did the tips"**. (Hint: Verifone's buttons changed, but CMT's didn't. How can you use this to make the story more convincing?)

5. In a comment, answer: How wide are the confidence intervals here, compared to Part 1? What kinds of uncertainty do they *not* tell you about?

6. **Bonus**: Did the new buttons make passengers tip more, or less? Write your own headline, and make a graph to go with it.

## Part 3: Showing what you do not know

An error bar is one way to show uncertainty, and you have seen that readers often misread it. In this part you try others.

### Instructions

1. Make a new script, `uncertainty.R` or `uncertainty.py`. Choose one of your four graphs from Parts 1 and 2. In a comment, write one sentence that names the quantity that is uncertain and the unit of observation.

2. Make two versions of that figure. Both show the same estimate and the same uncertainty.
   - **Version A** uses a form from class: an error bar, a band, or the data under a summary.
   - **Version B** uses a form that was not taught in class. All of these can be built from the data and from t-test intervals:
     - **Several intervals in one mark.** Draw the 50%, 80% and 95% intervals on top of each other, as lines of different thickness or as bars of different transparency, so that the interval has no single hard edge.
     - **The data and the estimate together.** A half-violin or a histogram of the observations next to the mean and its interval, so that the reader sees the spread of people and the uncertainty of the mean as two different things.
     - **Counts in place of percentages.** For a proportion, draw 100 small squares and color as many as the percentage says ("63 of 100 riders"), with a second panel for the lower and upper ends of the interval.
     - **Every participant's difference.** For a comparison within participants, one dot or one thin line per person, ordered by size, with the mean difference and its interval on top.
     - **An idea of your own**, as long as you can say what each mark stands for.

   Wilke's chapter 16, "Visualizing uncertainty", shows several of these. They are drawn with layers you already know: more than one `geom_` (R), or more than one call on the same `ax` (Python). You are expected to read documentation that was not covered in class.

   **Bonus.** Resample your participants with replacement, 100 times, compute the mean each time, and draw the 100 means as faint lines or dots. This is a bootstrap; it needs a loop and nothing else.

3. Show both versions to another student, without the title. Ask two questions: which group is higher, and how sure are you? In a comment, write three sentences: what the student answered for each version, which version led to the more accurate reading, and which one you would publish.

4. Redraw Version A in the other language. In a comment, name one thing that was easier in each language.

5. Turn one of your figures into a manuscript figure with the six steps from the lecture: figure number, a brief title in title case, short axis labels with units, a legend inside the figure, a note, and a file saved at a size you set.

## Getting an interval in code

The intervals in this project come from tests you already know. The functions below return them.

- **R:** `t.test()` computes the interval, and `parameters::model_parameters()` turns the result into a one-row table with `CI_low` and `CI_high`.
- **Python:** the t-test functions in `scipy.stats` (`ttest_1samp()`, `ttest_rel()`, `ttest_ind()`) return a result with a `.confidence_interval()` method. scipy is installed together with seaborn.
- **Other confidence levels:** `conf.level = 0.8` in `t.test()`, and `confidence_level=0.8` in `.confidence_interval()`. In R, the table from `model_parameters()` still labels the interval as 95%, so keep track of the level yourself.

## What to submit

Submit on Moodle, as one zip file named `project3_<your name>.zip`, with:

- your scripts: `haredi_norms`, `taxi_tips` and `uncertainty`, each as `.R` or `.py`;
- a `figures/` folder with every figure, written there by the scripts;
- no data files.

Each script has to run from top to bottom on another computer: it gets or reads the data, and it writes its figures. For the taxi data, the script may assume the files are already in the folder that `bigdata.R` and `bigdata.py` use.

## How it is judged

By the checklist from the figure design lecture (`03_figure_design.R`):

- **Truthful.** Bars start at zero, intervals are named and computed at the right unit, the data are visible when the sample is small.
- **The comparison that matters.** What is compared sits side by side or on one axis.
- **Purpose and audience.** A reader sees that the headline is true, or how true, from the figure alone. Labels are in plain language with units.
- **Appearance.** Readable in grayscale and with color-vision deficiency, text readable at the saved size.

For Part 3, the written answers count as much as the figures. A Version B that turned out harder to read than Version A, with a clear account of why, is a good submission.
