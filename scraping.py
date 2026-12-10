#### Scraping

# Scraping = extracting data from web pages built for humans. It's the last
# resort: use it for public pages that have no API or download.
#
# Two rules before scraping anything:
# 1. Check permission: the site's terms and its robots.txt.
# 2. A site that blocks you (e.g. HTTP 403 after closing its API) is
#    refusing, not posing a technical puzzle.
#
# Our example: post titles and dates from my own blog's listing page.
# (Scraping your own site keeps everyone else's terms out of the question.)

from datetime import date
from urllib import robotparser

import requests
from bs4 import BeautifulSoup
import polars as pl

url = "https://louisteitelbaum.com/blog.html"

# Check permission -------------------------------------------------------

# robots.txt is a file at the root of every site saying which paths bots may
# visit. Look at it in the browser: https://louisteitelbaum.com/robots.txt
rp = robotparser.RobotFileParser("https://louisteitelbaum.com/robots.txt")
rp.read()
rp.can_fetch("*", url) # True = allowed

# Find the elements ------------------------------------------------------

# In the browser: right-click a post title > Inspect. The title is an
#   <h3 class="no-anchor listing-title">
# and the date is a
#   <div class="listing-date">
# In CSS selectors, "." means class: h3.no-anchor.listing-title

# Read and select --------------------------------------------------------

resp = requests.get(url, timeout=30) # download the HTML once
resp.raise_for_status()
soup = BeautifulSoup(resp.text, "html.parser") # parse it
soup.title

soup.select("h3.no-anchor.listing-title")[:3] # the elements...
[el.get_text(strip=True) for el in soup.select("h3.no-anchor.listing-title")] # ...their text

posts = pl.DataFrame({
    "title": [el.get_text(strip=True) for el in soup.select("h3.no-anchor.listing-title")],
    "date": [el.get_text(strip=True) for el in soup.select("div.listing-date")],
})
posts

# The dates are text - make them dates:
posts = posts.with_columns(pl.col("date").str.to_date("%b %d, %Y"))
posts

# Links live in attributes, not text. Inside each title is an <a href=...>:
[a["href"] for a in soup.select("h3.listing-title a")]
# (a space in a selector means "inside": an <a> inside an h3.listing-title)

# Caution: two separate .select() calls only line up if every post has
# both a title and a date. Safer: select each post's container, then look
# inside it (see the practice exercise).

# Provenance card --------------------------------------------------------

card_blog = {
    "source": url,
    "version": "None - live page; the HTML can change at any time",
    "licence": "My own site; robots.txt allows all",
    "accessed": str(date.today()),
    "codebook": "None - the selectors in this script are the codebook",
    "script": "scraping.py",
}

# When the HTML comes back empty ------------------------------------------

# Many sites build the page in the browser with JavaScript, so the HTML we
# download is nearly empty. Then we need a real (headless) browser:
# Playwright (https://playwright.dev/python/). In R: rvest::read_html_live().
