#!/bin/bash
# Trim video head/tail + crop to content area
# Usage: bash scripts/trim.sh <input.mp4> [head_sec] [tail_sec]
set -e

INPUT="$1"
HEAD="${2:-4}"
TAIL="${3:-8}"
SCREEN_W="${SCREEN_W:-2560}"
SCREEN_H="${SCREEN_H:-1440}"
CONTENT_W="${CONTENT_W:-1920}"
CONTENT_H="${CONTENT_H:-1080}"

if [ -z "$INPUT" ] || [ ! -f "$INPUT" ]; then
  echo "Usage: $0 <input.mp4> [head_cut_sec] [tail_cut_sec]"
  echo "  Cuts from fullscreen recording to centered content area"
  echo "  Default: head=4s tail=8s, crop ${SCREEN_W}x${SCREEN_H} → ${CONTENT_W}x${CONTENT_H}"
  exit 1
fi

DUR=$(ffprobe -v quiet -show_entries format=duration -of csv=p=0 "$INPUT")
END=$(echo "$DUR - $TAIL" | bc 2>/dev/null || python3 -c "print($DUR - $TAIL)")
CROP_X=$(( (SCREEN_W - CONTENT_W) / 2 ))
CROP_Y=$(( (SCREEN_H - CONTENT_H) / 2 ))
OUTPUT="${INPUT%.*}-trimmed.mp4"

echo "Input:  $INPUT (${DUR}s)"
echo "Trim:   head ${HEAD}s, tail ${TAIL}s → ${END}s"
echo "Crop:   ${CONTENT_W}x${CONTENT_H}+${CROP_X}+${CROP_Y}"
echo "Output: $OUTPUT"

ffmpeg -y -i "$INPUT" \
  -ss "$HEAD" -to "$END" \
  -vf "crop=${CONTENT_W}:${CONTENT_H}:${CROP_X}:${CROP_Y}" \
  -c:v libx264 -preset fast -crf 23 -c:a aac -b:a 128k \
  "$OUTPUT" 2>/dev/null

ls -lh "$OUTPUT"
ffprobe -v quiet -show_entries format=duration -of csv=p=0 "$OUTPUT" | xargs -I{} echo "  {}s"
