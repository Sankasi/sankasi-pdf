#!/bin/sh
# BL10469: weekly rebase of main onto upstream storytold/pdfcraft.
# Run from the repo root: sh tools/weekly-rebase.sh
set -eu
git fetch upstream main
git checkout main
git rebase upstream/main
git push origin main
