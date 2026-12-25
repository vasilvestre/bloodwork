#!/bin/sh
# The commit subjects since the last stable release, newest first, one per line.
set -eu
last=$(git describe --tags --abbrev=0 --match 'v[0-9]*' "${1:-HEAD}^" 2>/dev/null) || last=
git log --no-merges --format='- %s' "${last:+$last..}${1:-HEAD}"
