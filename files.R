#### Files and the Operating System

# Objects live in memory (RAM) and disappear when the session ends.
# Files live on disk and stay there. 
#
# The {fs} package is the tidyverse way to work with files.
# All its functions start with path_ (paths), file_ (files), or dir_ (folders).
# (base R has equivalents for all of these, noted along the way)

library(tidyverse)
library(fs)


# Paths and the working directory ------------------------------------------

path_wd() # the working directory: where relative paths start from (base: getwd())
# setwd("somewhere/else") # don't do this - open the project folder instead
# if you must run code from a subfolder, use here::here() to get the project folder

# A relative path starts from the working directory:
"data/info.json"
# An absolute path starts from the root of the file system:
path_abs("data/info.json")
# Never hard-code absolute paths like "C:/Users/me/..." - they break on other computers!

path("data", "info.json") # build paths from pieces (base: file.path())
# "/" works on Windows too, so always use it (never "\")
path_home() # your home folder ("~" on Mac or Linux, "C:/Users/you" on Windows)

p <- path("data", "deaf_numer_sinfo.csv")
path_file(p) # file name (base: basename())
path_dir(p) # folder (base: dirname())
path_ext(p) # extension
path_ext_remove(path_file(p)) # file name without extension

# Looking around -----------------------------------------------------------

dir_ls("data") # what's in this folder? (base: list.files())
dir_ls("data", glob = "*.csv") # only CSV files
dir_ls("data", recurse = 1) # one level into sub-folders (recurse = TRUE for all)
dir_tree("data", recurse = 1) # the same, drawn as a tree

file_exists("data/info.json")
dir_exists("data")
is_dir("data/info.json")

# file_info() returns a tibble, so we can use our usual tools:
file_info(dir_ls("data")) |>
  select(path, type, size, modification_time) |>
  arrange(desc(size))
# (the size of a directory is NOT the size of what's inside it)

# Creating, copying, moving, deleting ---------------------------------------

# We'll work in a temporary folder, so we don't mess up the project:
scratch <- dir_create(path_temp("lesson7")) # (base: dir.create())
scratch

file_copy("data/info.json", path(scratch, "info.json"))
file_move(path(scratch, "info.json"), path(scratch, "info_copy.json")) # move = rename
dir_ls(scratch)
file_delete(path(scratch, "info_copy.json"))
dir_ls(scratch)
# WARNING: deleted files do not go to the trash. They are gone.

# Common Text File Types ------------------------------------------------------

# A text file is just characters. The extension is only a hint for humans
# (and for programs like Positron) about what's inside.

# plain text (.txt)
# markdown (.md)
# R (.R)
read_lines("files.R", n_max = 5) # this script is a text file!

f <- path(scratch, "notes.txt")
write_lines(c("first line", "second line"), f) # (base: writeLines())
read_lines(f) # one string per line (base: readLines())
read_file(f) # the whole file as one string (notice the "\n" = new line)
write_lines("third line", f, append = TRUE) # add to the end instead of overwriting
read_lines(f)

# Encoding: how characters are turned into bytes.
# Always use UTF-8 (readr writes UTF-8 by default):
write_lines("זה כתוב בעברית", path(scratch, "hebrew.txt"))
read_lines(path(scratch, "hebrew.txt"))
# Old files might use another encoding: read_lines(..., locale = locale(encoding = "windows-1255"))
# (line endings also differ: "\n" on Mac/Linux, "\r\n" on Windows - readr handles both)

# comma-separated values / tab-separated values (.csv / .tsv)
sinfo <- read_csv("data/deaf_numer_sinfo.csv")
write_csv(sinfo, path(scratch, "sinfo.csv"))
write_tsv(sinfo, path(scratch, "sinfo.tsv"))
read_lines(path(scratch, "sinfo.tsv"), n_max = 3) # it's still just text

# JSON (.json)
jsonlite::write_json(list(name = "Ada", langs = c("R", "Python")), path(scratch, "me.json"))
read_file(path(scratch, "me.json"))

# Common Compressed File Types -------------------------------------------

# Compressed and binary files are not human-readable; you need a program to decode them.

# gzip (.gz)
# readr compresses automatically based on the extension:
write_csv(sinfo, path(scratch, "sinfo.csv.gz"))
file_size(path(scratch, c("sinfo.csv", "sinfo.csv.gz"))) # smaller!
read_csv(path(scratch, "sinfo.csv.gz")) # and decompresses when reading

# rds (.rds)
# Saves ONE R object exactly as it is (column types, factor levels, ...)
write_rds(sinfo, path(scratch, "sinfo.rds"), compress = "gz") # (base: saveRDS())
read_rds(path(scratch, "sinfo.rds")) # (base: readRDS())
# Only R can read .rds files! To share with others, prefer CSV or Parquet.

# RData (.RData)
# Saves SEVERAL objects with their names (base R only)
x <- 1:10
save(x, sinfo, file = path(scratch, "stuff.RData"))
rm(x, sinfo)
load(path(scratch, "stuff.RData")) # x and sinfo are back...
# ...but load() silently overwrites anything with the same name. Prefer .rds.

# zip (.zip)
# A zip is a compressed folder: many files in one (base R, using the system's zip)
zip(path(scratch, "csvs.zip"), dir_ls(scratch, glob = "*.csv"), flags = "-j") # -j: no folders inside
unzip(path(scratch, "csvs.zip"), list = TRUE) # what's inside?
unzip(path(scratch, "csvs.zip"), exdir = path(scratch, "unzipped"))
dir_ls(path(scratch, "unzipped"))

# Talking to the operating system ---------------------------------------------

# Environment variables are settings that live outside your code
Sys.getenv("HOME")
Sys.setenv(MY_SETTING = "hello") # only for this session
Sys.getenv("MY_SETTING")

# Secrets (like API keys) go in a .Renviron file, never in your code!
# usethis::edit_r_environ() opens it. Never commit it to git. (more in the web APIs lesson)

Sys.info()[["sysname"]] # which OS? ("Darwin" = Mac)

# Run a terminal command and get its output:
system2("ls", "data", stdout = TRUE)

# Scripts and running code from the terminal ---------------------------------

# Until now we've run code line by line. A whole script can also run from the terminal:
#   Rscript files.R
# Extra words after the file name are passed to the script:
#   Rscript files.R hello world
# You can access them with commandArgs():
commandArgs(trailingOnly = TRUE) # c("hello", "world") (empty when running interactively)

# source() runs another script inside THIS session (all its objects appear here):
# source("functions.R")

# R scripts don't usually use a main() function like Python, though it is possible.

# Clean up ------------------------------------------------------------------

dir_delete(scratch)
file_exists(scratch)
