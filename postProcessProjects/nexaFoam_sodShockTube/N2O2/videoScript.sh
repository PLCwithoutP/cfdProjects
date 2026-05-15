#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   ./animate.sh [fps] [output] [pattern] [start_number]
#
# Examples:
#   ./animate.sh 30 out.mp4
#   ./animate.sh 60 sim.mp4 A.%04d.png 0
#   ./animate.sh 24 movie.mp4 A.%04d.png 120

FPS="${1:-30}"
OUT="${2:-out.mp4}"
PATTERN="${3:-A.%04d.png}"
START="${4:-0}"

ffmpeg -hide_banner -y \
  -framerate "$FPS" \
  -start_number "$START" \
  -i "$PATTERN" \
  -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2,format=yuv420p" \
  -c:v libx264 -crf 18 -preset medium \
  -movflags +faststart \
  "$OUT"

