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

library(rvest)
library(dplyr)

url <- "https://louisteitelbaum.com/blog.html"

# Check permission -------------------------------------------------------

# robots.txt is a file at the root of every site saying which paths bots may
# visit. Look at it in the browser: https://louisteitelbaum.com/robots.txt
robotstxt::paths_allowed(url) # TRUE = allowed

# Find the elements ------------------------------------------------------

# In the browser: right-click a post title > Inspect. The title is an
#   <h3 class="no-anchor listing-title">
# and the date is a
#   <div class="listing-date">
# In CSS selectors, "." means class: h3.no-anchor.listing-title

# Read and select --------------------------------------------------------

page <- read_html(url) # download the HTML once
page

page |> html_elements("h3.no-anchor.listing-title") # the elements...
page |> html_elements("h3.no-anchor.listing-title") |> html_text2() # ...their text

posts <- tibble(
  title = page |> html_elements("h3.no-anchor.listing-title") |> html_text2(),
  date  = page |> html_elements("div.listing-date") |> html_text2()
)
posts

# The dates are text - make them dates:
posts <- posts |> mutate(date = readr::parse_date(date, "%b %d, %Y")) # English month names, whatever your computer's language
posts

# Links live in attributes, not text. Inside each title is an <a href=...>:
page |> html_elements("h3.listing-title a") |> html_attr("href")
# (a space in a selector means "inside": an <a> inside an h3.listing-title)

# Caution: two separate html_elements() calls only line up if every post has
# both a title and a date. Safer: select each post's container, then look
# inside it (see the practice exercise).

# Provenance card --------------------------------------------------------

card_blog <- list(
  source   = url,
  version  = "None - live page; the HTML can change at any time",
  licence  = "My own site; robots.txt allows all",
  accessed = as.character(Sys.Date()),
  codebook = "None - the selectors in this script are the codebook",
  script   = "scraping.R"
)

# When the HTML comes back empty ------------------------------------------

# Many sites build the page in the browser with JavaScript, so the HTML we
# download is nearly empty. Then we need a real (headless) browser:
# page <- read_html_live(url) # needs the {chromote} package and Chrome
# In Python: Playwright.
