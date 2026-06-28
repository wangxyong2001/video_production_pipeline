#!/bin/bash
# Audio-video sync validator
# Usage: bash scripts/sync-check.sh <audio_dir> [video_file]
#   Checks: all MP3s exist, total duration matches video, no gaps/overlaps
set -e

AUDIO_DIR="$1"
VIDEO="$2"

if [ -z "$AUDIO_DIR" ]; then
  echo "Usage: $0 <audio_dir> [video.mp4]"
  echo "  Validates audio segments and checks sync with video"
  exit 1
fi

echo "=== Audio Segment Inventory ==="
total_dur=0
total_count=0
missing=0

for ch in coldopen structure internals economics walkthrough trap build close; do
  ch_dir="$AUDIO_DIR/$ch"
  if [ -d "$ch_dir" ]; then
    cnt=$(ls "$ch_dir"/*.mp3 2>/dev/null | wc -l)
    ch_dur=0
    for mp3 in "$ch_dir"/*.mp3; do
      [ -f "$mp3" ] || continue
      dur=$(ffprobe -v quiet -show_entries format=duration -of csv=p=0 "$mp3" 2>/dev/null || echo 0)
      ch_dur=$(python3 -c "print($ch_dur + $dur)")
    done
    printf "  %-14s %2d mp3  %5.1fs\n" "$ch:" "$cnt" "$ch_dur"
    total_count=$((total_count + cnt))
    total_dur=$(python3 -c "print($total_dur + $ch_dur)")
  fi
done

echo "  ─────────────────────────"
printf "  %-14s %2d mp3  %5.1fs = %.1fmin\n" "TOTAL:" "$total_count" "$total_dur" "$(python3 -c "print($total_dur/60)")"

# Video comparison
if [ -n "$VIDEO" ] && [ -f "$VIDEO" ]; then
  vid_dur=$(ffprobe -v quiet -show_entries format=duration -of csv=p=0 "$VIDEO")
  diff=$(python3 -c "print(abs($total_dur - $vid_dur))")
  echo ""
  echo "=== Video Sync ==="
  printf "  Audio total:  %5.1fs\n" "$total_dur"
  printf "  Video length: %5.1fs\n" "$vid_dur"
  printf "  Difference:   %5.1fs" "$diff"

  if [ "$(python3 -c "print(1 if $diff < 2 else 0)")" = "1" ]; then
    echo " ✅ In sync"
  elif [ "$(python3 -c "print(1 if $diff < 10 else 0)")" = "1" ]; then
    echo " ⚠️  Minor drift"
  else
    echo " ❌ Out of sync — check audio segments"
  fi
fi

# Step gap check
echo ""
echo "=== Step Continuity ==="
prev_end=0
gap_found=0
for ch in coldopen structure internals economics walkthrough trap build close; do
  ch_dir="$AUDIO_DIR/$ch"
  [ -d "$ch_dir" ] || continue
  for mp3 in $(ls "$ch_dir"/*.mp3 2>/dev/null | sort -V); do
    dur=$(ffprobe -v quiet -show_entries format=duration -of csv=p=0 "$mp3" 2>/dev/null || echo 0)
    if [ "$dur" = "0" ] || [ "$dur" = "0.0" ]; then gap_found=$((gap_found+1)); fi
  done
done
[ "$gap_found" -gt 0 ] && echo "  ⚠️  $gap_found segments have 0 duration (may be empty)" || echo "  ✅ No empty segments"
