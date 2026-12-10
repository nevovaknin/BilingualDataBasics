#### Online Data Sources: Repositories and Hosting Sites

# Four ways to get data from the internet, from least to most effort:
#   1. Academic repositories (OSF, Zenodo, Dataverse, ...) - this script
#   2. Hosting sites (Hugging Face, Kaggle, ...)            - this script
#   3. Web APIs                                             - web_apis.py
#   4. Scraping                                             - scraping.py
#
# Whatever the source, always keep record of each dataset's provenance:
#   source and link | version or DOI | licence | date accessed |
#   codebook or docs | the script that fetches it
# The last item is the most important: the data folder can always be deleted and
# rebuilt by running the script.

import json
from datetime import date
from pathlib import Path

import requests
import pandas as pd
import polars as pl

Path("data/raw").mkdir(parents=True, exist_ok=True)

# 1. Academic repositories -----------------------------------------------

# Our example: Schindler, Querengässer et al. (2021). Bayes factors show
# evidence against systematic relationships between the anchoring effect and
# the Big Five personality traits. Scientific Reports.
# https://doi.org/10.1038/s41598-021-86429-2
#
# In the browser, open the OSF project: https://osf.io/r48wq/
# - Licence: bottom right of the project page (CC-BY 4.0)
# - Codebook: "!!README.rtf"
# - Click the .sav file. Its URL is https://osf.io/3b67j/ - those five
#   characters are the FILE's ID. (r48wq is the PROJECT's ID - a common mix-up!)

## Download --------------------------------------------

# Add /download to the file's URL, and save the result to disk:
guid = "3b67j"
resp = requests.get(f"https://osf.io/{guid}/download", timeout=60)
resp.raise_for_status() # turn HTTP errors (404, 403, ...) into Python errors
Path("data/raw/anchoring.sav").write_bytes(resp.content)

## Read ------------------------------------------------

# Polars can't read SPSS files, so we use pandas (with pyreadstat) and convert:
anchoring = pl.from_pandas(pd.read_spss("data/raw/anchoring.sav"))
anchoring.glimpse()
# What do the columns mean? We need the README. 

## Provenance card -------------------------------------

card_anchoring = {
    "source": "OSF project r48wq, file 3b67j: https://osf.io/3b67j/",
    "version": "Paper: doi.org/10.1038/s41598-021-86429-2",
    "licence": "CC-BY 4.0",
    "accessed": str(date.today()),
    "codebook": "!!README.rtf in the same OSF project",
    "script": "online_data_sources.py",
}
Path("data/raw/anchoring_provenance.json").write_text(
    json.dumps(card_anchoring, indent=2)
)

# 2. Hosting sites -------------------------------------------------------

# Our example: GoEmotions, Reddit comments labelled for 27 emotions.
# https://huggingface.co/datasets/google-research-datasets/go_emotions
# Reddit no longer lets most of us collect comments ourselves (see
# web_apis.py) - this data exists because researchers released it.
#
# On the dataset page, open "Files and versions" and copy the path of a
# Parquet file.

## Read without downloading ----------------------------

# Polars can scan a Parquet file on Hugging Face with an hf:// path.
emotions_lazy = pl.scan_parquet(
    "hf://datasets/google-research-datasets/go_emotions/simplified/train-00000-of-00001.parquet"
)
emotions_lazy.collect_schema() # text, labels, id

query = emotions_lazy.select("text", "labels")
print(query.explain()) # PROJECT 2/3 COLUMNS: the id column is never fetched
emotions = query.collect()

emotions
emotions["labels"].head() # each comment can have several labels (a list column)
# Which number is which emotion? The answer is in the dataset card.

## Provenance card -------------------------------------

# Read the dataset card on the page: who made it, from what, under what licence?
card_emotions = {
    "source": "https://huggingface.co/datasets/google-research-datasets/go_emotions",
    "version": "'simplified' config, train split; paper: Demszky et al. (2020), ACL",
    "licence": "Apache 2.0 (per the dataset card)",
    "accessed": str(date.today()),
    "codebook": "Dataset card (README.md); original Reddit comments, crowd-labelled",
    "script": "online_data_sources.py",
}
card_emotions

# Other hosting sites (not covered today):
# - Kaggle: needs a free account and an API token (the kagglehub package)
# - TidyTuesday: https://github.com/rfordatascience/tidytuesday
# - Government open data portals (e.g. data.gov.il)
