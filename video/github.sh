#!/usr/bin/env bash
# The copy of the film for the README: under 10 MB, which is GitHub's limit, and with the poster
# as its first frame, because the player shows that one until someone presses play.
# Usage: github.sh OUT.mp4
set -euo pipefail
out=$(realpath "$1")
cd "$(dirname "$0")"
ffmpeg -v error -y -i work-os.mp4 -i poster.png -filter_complex "[0][1]overlay=enable='eq(n,0)',format=yuv420p" \
  -c:v libx264 -preset slow -crf 20 -threads 4 -movflags +faststart "$out"
