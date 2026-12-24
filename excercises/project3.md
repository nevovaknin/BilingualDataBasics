# Project 3: Visualization

A mini-project to practice telling a story with graphs in Python or R. In each part, you will import a dataset from the internet and make two graphs. You already have the headlines. Your job is to make graphs that tell the same story.

For every graph:

- Use the headline as the title. A reader should be able to see that it is true (or how true it is) without reading anything else.
- Add confidence intervals where they are needed. 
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
