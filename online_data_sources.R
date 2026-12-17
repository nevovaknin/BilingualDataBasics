#### Online Data Sources: Repositories and Hosting Sites

# Four ways to get data from the internet, from least to most effort:
#   1. Academic repositories (OSF, Zenodo, Dataverse, ...) - this script
#   2. Hosting sites (Hugging Face, Kaggle, ...)            - this script
#   3. Web APIs                                             - web_apis.R
#   4. Scraping                                             - scraping.R
#
# Whatever the source, always keep record of each dataset's provenance:
#   source and link | version or DOI | licence | date accessed |
#   codebook or docs | the script that fetches it
# The last item is the most important: the data folder can always be deleted and
# rebuilt by running the script.

library(httr2)
library(dplyr)

dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)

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
guid <- "aur2t"
request(paste0("https://osf.io/", guid, "/download")) |>
  req_perform(path = "data/raw/anchoring.sav")

## Read ------------------------------------------------

anchoring <- haven::read_sav("data/raw/anchoring.sav")
glimpse(anchoring)
# What do the columns mean? We need the README. 

## Provenance card -------------------------------------

card_anchoring <- list(
  source   = "OSF project r48wq, file 3b67j: https://osf.io/3b67j/",
  version  = "Paper: doi.org/10.1038/s41598-021-86429-2",
  licence  = "CC-BY 4.0",
  accessed = as.character(Sys.Date()),
  codebook = "!!README.rtf in the same OSF project",
  script   = "online_data_sources.R"
)
jsonlite::write_json(
  card_anchoring, "data/raw/anchoring_provenance.json",
  auto_unbox = TRUE, pretty = TRUE
)

# 2. Hosting sites -------------------------------------------------------

# Our example: GoEmotions, Reddit comments labelled for 27 emotions.
# https://huggingface.co/datasets/google-research-datasets/go_emotions
# Reddit no longer lets most of us collect comments ourselves (see
# web_apis.R) - this data exists because researchers released it.
#
# On the dataset page, open "Files and versions" and copy the path of a
# Parquet file.

## Read without downloading ----------------------------

# {duckplyr} can scan a Parquet file from Hugging Face with an hf:// path.
library(duckplyr)
db_exec("INSTALL httpfs") # the DuckDB extension for web files
db_exec("LOAD httpfs")

eemotions_lazy <- read_parquet_duckdb(
  "hf://datasets/google-research-datasets/go_emotions/simplified/train-00000-of-00001.parquet"
)
emotions_lazy # text, labels, id

query <- emotions_lazy |> select(text, labels)
emotions <- collect(query)

# Parquet is stored by column, so only the text and labels columns were
# fetched - not the id column.
glimpse(emotions)
emotions$labels[1:5] # each comment can have several labels (a list-column)
# Which number is which emotion? The answer is in the dataset card.

## Provenance card -------------------------------------

# Read the dataset card on the page: who made it, from what, under what licence?
card_emotions <- list(
  source   = "https://huggingface.co/datasets/google-research-datasets/go_emotions",
  version  = "'simplified' config, train split; paper: Demszky et al. (2020), ACL",
  licence  = "Apache 2.0 (per the dataset card)",
  accessed = as.character(Sys.Date()),
  codebook = "Dataset card (README.md); original Reddit comments, crowd-labelled",
  script   = "online_data_sources.R"
)
card_emotions

# Other hosting sites (not covered today):
# - Kaggle: needs a free account and an API token
# - TidyTuesday: https://github.com/rfordatascience/tidytuesday
# - Government open data portals (e.g. data.gov.il)
