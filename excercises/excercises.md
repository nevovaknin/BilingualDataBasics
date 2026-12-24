# Exercises in R and/or Python

## 1. Object Types and Data Structures

```
responses = "agree, neutral, agree, strongly agree, disagree, agree"
```

1. Split the string into a sequence (a list in Python, a vector in R) of separate responses.
2. Count how many responses are `"agree"`.
3. Make a named lookup (a dict in Python, a named vector or list in R) that maps each of the five Likert labels (`"strongly disagree"` to `"strongly agree"`) to a score from 1 to 5. Use it to find the score for `"neutral"`.

## 2. Functions, Methods, and Testing

Write a function `likert_score(label, reverse = FALSE/False)` that returns the score (1 to 5) for a Likert label, using your lookup from Exercise 1. If `reverse` is true, it should return the reversed score (`"strongly agree"` → 1). Give the function a docstring or comment explaining what it does. Then write at least three tests (with `assert` in Python or `expect_equal()` in R) and run them.

## 3. Control Flow

Use a loop and your `likert_score()` function to score every response from Exercise 1. Then:

1. Add `"no opinion"` to the responses. Change your function so that an unknown label raises an error, and use `try`/`except` (Python) or `tryCatch()` (R) in the loop to record a missing value instead of crashing.
2. Do the same scoring again without writing a loop: use a comprehension, `map()`, or `sapply()`/`vapply()`.

## 7. Files and the Operating System

Make a data frame of every file in `data/` (including sub-folders) with its extension and its size in MB, sorted from largest to smallest, and save it as a CSV in a temporary folder. (Hint: `fs::dir_info()` in R, `Path.rglob()` in Python.)

**Bonus:** Turn it into a script that takes the folder name from the terminal.

## 9–11. Sourcing Data

Choose **one** option and work in R or Python. You're done when you have (1) a script that runs from a clean folder (delete `data/raw/` and run it again!) and (2) a filled provenance card: source and link, version or DOI, licence, date accessed, codebook or docs, and the name of the script. Finished early? Try a second option.

**A. Repository.** Find an OSF dataset from your own research area. Script its download into `data/raw/` and read it. Your card must name the licence and the codebook.
*Stretch:* Do the same for a Zenodo record through its API: `https://zenodo.org/api/records/<id>`. Where in the JSON are the file links?

**B. Hosting site.** Choose one of these Hugging Face datasets and read two of its columns directly over `hf://`:

- `dair-ai/emotion` (`split/train-00000-of-00001.parquet`)
- `cardiffnlp/tweet_eval` (`emotion/train-00000-of-00001.parquet`)
- `solomonk/reddit_mental_health_posts` (`depression.csv`, a CSV, not Parquet)

Your card must say who made the data, from what source, and under what licence. Can you find all three? Would you be comfortable publishing a paper using this data?
*Stretch:* Find a copy of the same data on Kaggle and compare the two cards.

**C. API (non-text).** Using only the [Open-Meteo historical weather docs](https://open-meteo.com/en/docs/historical-weather-api), get the daily maximum temperature and total precipitation in Be'er Sheva for every day of 2025. Before writing any code, answer the docs-reading checklist from class: host and endpoint, required parameters, useful optional parameters, authentication, where the data sits, pagination, limits and terms. Done when you have a 365-row table with a proper date column.
*Stretch:* Join the weather to the Bluesky posts from class by local date. You'll need weather for the dates the posts cover, not 2025. Do APS post more on rainy days? Watch out: `createdAt` is in UTC, and APS isn't in Be'er Sheva (try Washington, DC).

**D. Scraping.** Scrape the title and price of every book on page 1 of [books.toscrape.com](https://books.toscrape.com), a site built for scraping practice. Done when you have a 20-row table with a numeric price column. Hint: look for the element that contains each book, and check whether the visible title is the full title.
*Stretch:* Follow the "next" link to get three pages (60 books), pausing between requests.
