#### Web APIs

# An API (Application Programming Interface) is a website for programs: we
# send a request to a URL, and get back data (usually JSON) instead of a page.
#
# Our example: Bluesky. Reading public posts is free and needs no account or key.
# Goal: a table of an account's last 300 posts.

import json
import time
from datetime import datetime
from pathlib import Path

import requests
import polars as pl

# Read the docs first ----------------------------------------------------

# https://docs.bsky.app/docs/api/app-bsky-feed-get-author-feed
#
# - Host and endpoint:   GET https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed
# - Required parameters: actor (a handle or DID)
# - Optional parameters: limit (max 100), filter (e.g. "posts_no_replies"), cursor
# - Authentication:      none on this host
# - Where the data sits: the "feed" array; each item's "post" holds
#                        record.text, record.createdAt, likeCount
# - Pagination:          send back the response's "cursor" to get the next
#                        page; no cursor = last page
# - Limits and terms:    read limits unpublished ("generous"); Bluesky's terms apply

# Look at the raw JSON ---------------------------------------------------

# Paste this into the browser first:
# https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed?actor=psychscience.bsky.social&limit=5

# One request ------------------------------------------------------------

# Make the same request in code. params= builds the ?actor=...&limit=...
resp = requests.get(
    "https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed",
    params={"actor": "psychscience.bsky.social", "limit": 5},
    timeout=30,
)
resp.url # the URL that was actually sent
resp.status_code # 200 = OK

# The body is JSON. .json() turns it into nested dicts and lists:
feed_json = resp.json()
feed_json.keys() # "feed" and "cursor"
feed_json["feed"][0]["post"].keys()
feed_json["feed"][0]["post"]["record"]["text"]

# Turn the feed into a table: one row (a dict) per item.
# (.get() returns None for missing fields, e.g. a post with no text)
def item_to_row(item):
    return {
        "uri": item["post"]["uri"],
        "author": item["post"]["author"]["handle"],
        "created_at": item["post"]["record"]["createdAt"],
        "text": item["post"]["record"].get("text"),
        "likes": item["post"].get("likeCount"),
    }

pl.DataFrame([item_to_row(item) for item in feed_json["feed"]])

# Pagination -------------------------------------------------------------

# We want 300 posts, but limit stops at 100:
resp = requests.get(
    "https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed",
    params={"actor": "psychscience.bsky.social", "limit": 300},
    timeout=30,
)
resp.status_code # 400 Bad Request
resp.json() # the error message says why
# resp.raise_for_status() would turn this into a Python error

# The docs' answer: "cursor". Each response includes a cursor; send it back
# to get the next page.
feed_json["cursor"]

def get_author_posts(actor, max_pages=3):
    rows, cursor = [], None
    for _ in range(max_pages):
        resp = requests.get(
            "https://public.api.bsky.app/xrpc/app.bsky.feed.getAuthorFeed",
            params={
                "actor": actor, "limit": 100,
                "filter": "posts_no_replies",
                "cursor": cursor, # None (on the first page) is dropped
            },
            headers={"User-Agent": "PsychDataCourse (you@university.ac.il)"}, # who's asking
            timeout=30,
        )
        resp.raise_for_status()
        data = resp.json()
        rows += [item_to_row(item) for item in data["feed"]]
        cursor = data.get("cursor")
        if cursor is None: # last page
            break
        time.sleep(1) # be polite: one request per second
    return pl.DataFrame(rows)

posts = get_author_posts("psychscience.bsky.social")
posts

# Look at the author column - the feed includes reposts of OTHER accounts'
# posts! Always check that the data is what you think it is.
posts["author"].value_counts(sort=True)
own_posts = posts.filter(pl.col("author") == "psychscience.bsky.social")

# createdAt is text in UTC ("Z" = UTC). Make it a real date-time:
own_posts = own_posts.with_columns(
    pl.col("created_at").str.to_datetime(time_zone="UTC")
)
own_posts["created_at"].min(), own_posts["created_at"].max()
own_posts.sort("likes", descending=True).select("created_at", "likes", "text")

# Provenance card --------------------------------------------------------

card_posts = {
    "source": "Bluesky API, app.bsky.feed.getAuthorFeed on public.api.bsky.app",
    "version": "None - live data; changes every time you run it!",
    "licence": "Bluesky terms of service; posts belong to their authors",
    "accessed": str(datetime.now()),
    "codebook": "https://docs.bsky.app/docs/api/app-bsky-feed-get-author-feed",
    "script": "web_apis.py",
}
# Because live data changes, save the raw result alongside the card:
Path("data/raw").mkdir(parents=True, exist_ok=True)
posts.write_parquet("data/raw/bluesky_posts.parquet")
Path("data/raw/bluesky_posts_provenance.json").write_text(
    json.dumps(card_posts, indent=2)
)

# Docs vs reality --------------------------------------------------------

# The docs say searchPosts works without logging in. But on this host:
resp = requests.get(
    "https://public.api.bsky.app/xrpc/app.bsky.feed.searchPosts",
    params={"q": "psychology", "limit": 5},
    timeout=30,
)
resp.status_code # 403 Forbidden
# This is a known problem (github.com/bluesky-social/bsky-docs/issues/332).
# The response is the truth. Check the issue tracker before blaming your code.
# (Search works with a free "app password"; see the atproto package.)
