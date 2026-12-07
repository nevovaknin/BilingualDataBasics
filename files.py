#### Files and the Operating System

# Objects live in memory (RAM) and disappear when the session ends.
# Files live on disk and stay there. 
#
# Python's standard library has everything we need:
# pathlib (paths), os (the operating system), shutil (copying, archives).
# A Path is an object with methods, so most things are Path(...).something

from pathlib import Path
import os, shutil
import polars as pl

# Paths and the working directory ------------------------------------------

Path.cwd() # the working directory: where relative paths start from
# os.chdir("somewhere/else") # don't do this - open the project folder instead
# (in a script, Path(__file__).parent is the folder the script is in)

# A relative path starts from the working directory:
Path("data/info.json")
# An absolute path starts from the root of the file system:
Path("data/info.json").resolve()
# Never hard-code absolute paths like "C:/Users/me/..." - they break on other computers!

Path("data") / "info.json" # build paths from pieces with /
# "/" works on Windows too, so always use it (never "\")
Path.home() # your home folder ("~" on Mac or Linux, "C:/Users/you" on Windows)

p = Path("data") / "deaf_numer_sinfo.csv"
p.name # file name
p.parent # folder
p.suffix # extension (with the dot)
p.stem # file name without extension

# Looking around -----------------------------------------------------------

sorted(Path("data").iterdir()) # what's in this folder?
sorted(Path("data").glob("*.csv")) # only CSV files
sorted(Path("data").glob("*/*")) # one level into sub-folders (rglob("*") for all)
# (no built-in tree drawing - in the terminal: tree -L 2 data)

Path("data/info.json").exists()
Path("data").is_dir()
Path("data/info.json").is_dir()

# .stat() gives file information; we can collect it into a DataFrame:
pl.DataFrame([
    {"path": str(f), "is_dir": f.is_dir(), "size": f.stat().st_size, "modified": f.stat().st_mtime}
    for f in Path("data").iterdir()
]).sort("size", descending=True)
# (the size of a directory is NOT the size of what's inside it)

# Creating, copying, moving, deleting ---------------------------------------

# We'll work in a temporary folder, so we don't mess up the project:
import tempfile
scratch = Path(tempfile.mkdtemp()) # (Path(...).mkdir() makes a folder anywhere)
scratch

shutil.copy("data/info.json", scratch / "info.json")
(scratch / "info.json").rename(scratch / "info_copy.json") # move = rename
list(scratch.iterdir())
(scratch / "info_copy.json").unlink() # delete
list(scratch.iterdir())
# WARNING: deleted files do not go to the trash. They are gone.

# Common Text File Types ------------------------------------------------------

# A text file is just characters. The extension is only a hint for humans
# (and for programs like Positron) about what's inside.

# plain text (.txt)
# markdown (.md)
# Python (.py)
Path("files.py").read_text().splitlines()[:5] # this script is a text file!

f = scratch / "notes.txt"
f.write_text("first line\nsecond line\n")
f.read_text().splitlines() # one string per line
f.read_text() # the whole file as one string (notice the "\n" = new line)
with open(f, "a") as con: # "a" = append to the end ("w" = overwrite, "r" = read)
    con.write("third line\n")
# (the with block closes the file when it's done, even if there's an error)
f.read_text().splitlines()

# Encoding: how characters are turned into bytes.
# Always use UTF-8 (Windows doesn't always default to it, so be explicit):
(scratch / "hebrew.txt").write_text("זה כתוב בעברית\n", encoding="utf-8")
(scratch / "hebrew.txt").read_text(encoding="utf-8")
# Old files might use another encoding: read_text(encoding="windows-1255")
# (line endings also differ: "\n" on Mac/Linux, "\r\n" on Windows - Python handles both)

# comma-separated values / tab-separated values (.csv / .tsv)
sinfo = pl.read_csv("data/deaf_numer_sinfo.csv")
sinfo.write_csv(scratch / "sinfo.csv")
sinfo.write_csv(scratch / "sinfo.tsv", separator="\t")
(scratch / "sinfo.tsv").read_text().splitlines()[:3] # it's still just text

# JSON (.json)
import json
with open(scratch / "me.json", "w") as con:
    json.dump({"name": "Ada", "langs": ["R", "Python"]}, con)
(scratch / "me.json").read_text()

# Common Compressed File Types -------------------------------------------

# Compressed and binary files are not human-readable; you need a program to decode them.

# gzip (.gz)
import gzip
with gzip.open(scratch / "sinfo.csv.gz", "wb") as con:
    sinfo.write_csv(con)
[(scratch / x).stat().st_size for x in ["sinfo.csv", "sinfo.csv.gz"]] # smaller!
pl.read_csv(scratch / "sinfo.csv.gz") # Polars decompresses when reading

# pickle (.pkl) - Python's equivalent of .rds
# Saves ONE Python object exactly as it is
import pickle
with open(scratch / "sinfo.pkl", "wb") as con: # "wb" = write bytes (not text)
    pickle.dump(sinfo, con)
with open(scratch / "sinfo.pkl", "rb") as con:
    pickle.load(con)
# Only Python can read pickles! To share with others, prefer CSV or Parquet.
# WARNING: loading a pickle can run code - don't open pickles from strangers.

# Python has not RData equivalent, but you can pickle a dict of objects

# zip (.zip)
# A zip is a compressed folder: many files in one
import zipfile
with zipfile.ZipFile(scratch / "csvs.zip", "w", zipfile.ZIP_DEFLATED) as z:
    for csv in scratch.glob("*.csv"):
        z.write(csv, arcname=csv.name) # arcname: no folders inside
zipfile.ZipFile(scratch / "csvs.zip").namelist() # what's inside?
zipfile.ZipFile(scratch / "csvs.zip").extractall(scratch / "unzipped")
list((scratch / "unzipped").iterdir())
# (to zip a whole folder: shutil.make_archive())

# Talking to the operating system ---------------------------------------------

# Environment variables are settings that live outside your code
os.environ["HOME"]
os.environ["MY_SETTING"] = "hello" # only for this session
os.environ.get("MY_SETTING") # .get() returns None instead of an error if missing

# Secrets (like API keys) go in a .env file, never in your code!
# (read it with the python-dotenv package). Never commit it to git. (more in the web APIs lesson)

import platform
platform.system() # which OS? ("Darwin" = Mac)

# Run a terminal command and get its output:
import subprocess
subprocess.run(["ls", "data"], capture_output=True, text=True).stdout

# Scripts and running code from the terminal ---------------------------------

# Until now we've run code line by line. A whole script can also run from the terminal:
#   uv run python files.py
# Extra words after the file name are passed to the script:
#   uv run python files.py hello world
# You can access them with sys.argv:
import sys
sys.argv[1:] # ["hello", "world"] (sys.argv[0] is the script's name)

# import runs another file and puts its objects behind its name:
# import functions  (then functions.whatever)

# So scripts usually wrap their code in a main() function, and only call it
# when the file is run directly (not when imported):
def main():
    print("Running as a script!")

if __name__ == "__main__": # __name__ is "__main__" when run directly, "files" when imported
    main()

# Python packages can turn main() into a terminal command. See this project's
# src/bilingualdatabasics/__init__.py and [project.scripts] in pyproject.toml:
#   uv run bilingualdatabasics

# Clean up ------------------------------------------------------------------

shutil.rmtree(scratch)
scratch.exists()
