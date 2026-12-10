#### Web APIs

# An API (Application Programming Interface) is a website for programs: we
# send a request to a URL, and get back data (usually JSON) instead of a page.
#
# Our example: Bluesky. Reading public posts is free and needs no account or key.
# Goal: a table of an account's last 300 posts.

library(httr2)
library(purrr)
library(dplyr)

# Read the docs first ----------------------------------------------------

# https://docs.bsky.app/docs/api/app-bsky-feed-get-author-feed
#
# - Host and endpoint:   GET https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed
# - Required parameters: actor (a handle or DID)
# - Optional parameters: limit (max 100), filter (e.g. "posts_no_replies"), cursor
# - Authentication:      none on this host
# - Where the data sits: the "feed" array; each item's "post" holds
#                        record$text, record$createdAt, likeCount
# - Pagination:          send back the response's "cursor" to get the next
#                        page; no cursor = last page
# - Limits and terms:    read limits unpublished ("generous"); Bluesky's terms apply

# Look at the raw JSON ---------------------------------------------------

# Paste this into the browser first:
# https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed?actor=psychscience.bsky.social&limit=5

# One request ------------------------------------------------------------

# Build the same URL in code. req_url_query() adds the ?actor=...&limit=...
req <- request("https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed") |>
  req_url_query(actor = "psychscience.bsky.social", limit = 5)
req # nothing has been sent yet
req_dry_run(req) # what WOULD be sent

resp <- req_perform(req)
resp # status 200 = OK

# The body is JSON. resp_body_json() turns it into nested R lists:
feed_json <- resp_body_json(resp)
names(feed_json) # "feed" and "cursor"
str(feed_json$feed[[1]], max.level = 2)
feed_json$feed[[1]]$post$record$text

# Turn the feed into a table: one row per item.
# (%||% NA fills in missing fields, e.g. a post with no text)
item_to_row <- function(item) {
  tibble(
    uri        = item$post$uri,
    author     = item$post$author$handle,
    created_at = item$post$record$createdAt,
    text       = item$post$record$text %||% NA,
    likes      = item$post$likeCount %||% NA
  )
}
map(feed_json$feed, item_to_row) |> list_rbind()

# Pagination -------------------------------------------------------------

# We want 300 posts, but limit stops at 100:
try(
  request("https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed") |>
    req_url_query(actor = "psychscience.bsky.social", limit = 300) |>
    req_perform()
) # HTTP 400 Bad Request

# The docs' answer: "cursor". Each response includes a cursor; send it back
# to get the next page.
feed_json$cursor

get_author_posts <- function(actor, max_pages = 3) {
  pages <- list()
  cursor <- NULL
  for (i in seq_len(max_pages)) {
    resp <- request("https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed") |>
      req_url_query(
        actor = actor, limit = 100,
        filter = "posts_no_replies",
        cursor = cursor # NULL (on the first page) is dropped
      ) |>
      req_user_agent("PsychDataCourse (you@university.ac.il)") |> # who's asking
      req_perform() |>
      resp_body_json()
    pages[[i]] <- map(resp$feed, item_to_row) |> list_rbind()
    cursor <- resp$cursor
    if (is.null(cursor)) break # last page
    Sys.sleep(1) # be polite: one request per second
  }
  list_rbind(pages)
}

posts <- get_author_posts("psychscience.bsky.social")
posts

# Look at the author column - the feed includes reposts of OTHER accounts'
# posts! Always check that the data is what you think it is.
count(posts, author, sort = TRUE)
own_posts <- filter(posts, author == "psychscience.bsky.social")

# createdAt is text in UTC ("Z" = UTC). Make it a real date-time:
own_posts <- own_posts |>
  mutate(created_at = as.POSIXct(created_at, format = "%Y-%m-%dT%H:%M:%OS", tz = "UTC"))
range(own_posts$created_at)
own_posts |> arrange(desc(likes)) |> select(created_at, likes, text)

# Provenance card --------------------------------------------------------

card_posts <- list(
  source   = "Bluesky API, app.bsky.feed.getAuthorFeed on public.api.bsky.app",
  version  = "None - live data; changes every time you run it!",
  licence  = "Bluesky terms of service; posts belong to their authors",
  accessed = as.character(Sys.time()),
  codebook = "https://docs.bsky.app/docs/api/app-bsky-feed-get-author-feed",
  script   = "web_apis.R"
)
# Because live data changes, save the raw result alongside the card:
dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)
saveRDS(posts, "data/raw/bluesky_posts.rds")
jsonlite::write_json(
  card_posts, "data/raw/bluesky_posts_provenance.json",
  auto_unbox = TRUE, pretty = TRUE
)

# Docs vs reality --------------------------------------------------------

# The docs say searchPosts works without logging in. But on this host:
try(
  request("https://public.api.bsky.app/xrpc/app.bsky.feed.searchPosts") |>
    req_url_query(q = "psychology", limit = 5) |>
    req_perform()
) # HTTP 403 Forbidden
# This is a known problem (github.com/bluesky-social/bsky-docs/issues/332).
# The response is the truth. Check the issue tracker before blaming your code.
# (Search works with a free "app password"; see the {atrrr} package.)
