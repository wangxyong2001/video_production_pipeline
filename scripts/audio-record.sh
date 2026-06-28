#!/bin/bash
# Interactive audio segment recording — one MP3 per step
# Usage: bash scripts/audio-record.sh <chapter_id>
#   Records audio for each step, saves to public/audio/<chapter_id>/<step>.mp3
#   Press ENTER to start recording each step, ENTER again to stop and review
set -e

CHAPTER="$1"
AUDIO_DIR="${2:-public/audio}"

if [ -z "$CHAPTER" ]; then
  echo "Usage: $0 <chapter_id> [audio_dir]"
  echo "  Records audio segments interactively for a chapter"
  echo "  Example: $0 coldopen"
  exit 1
fi

# Find audio source (microphone)
MIC=$(pactl list short sources 2>/dev/null | grep -v monitor | head -1 | awk '{print $2}')
if [ -z "$MIC" ]; then
  echo "No microphone found. Available sources:"
  pactl list short sources 2>/dev/null
  exit 1
fi

OUT_DIR="$AUDIO_DIR/$CHAPTER"
mkdir -p "$OUT_DIR"

echo "🎤 Recording chapter: $CHAPTER"
echo "   Source: $MIC"
echo "   Output: $OUT_DIR/"
echo ""
echo "Controls: ENTER = start recording, ENTER again = stop & save, 'r' = redo last, 'q' = quit"
echo ""

step=1
while true; do
  read -p "Step $step — press ENTER to record (r=redo q=quit): " cmd

  case "$cmd" in
    q) echo "Done. $((step-1)) segments recorded."; break ;;
    r)
      if [ $step -gt 1 ]; then
        step=$((step - 1))
        echo "  ↩ Redoing step $step"
      else
        echo "  Nothing to redo"
      fi
      continue
      ;;
  esac

  TMP="/tmp/rec_step_${step}.wav"
  OUT="$OUT_DIR/${step}.mp3"

  echo "  🔴 Recording step $step... (Press ENTER to stop)"
  ffmpeg -y -f pulse -i "$MIC" -ac 1 -ar 24000 "$TMP" 2>/dev/null &
  PID=$!
  read
  kill $PID 2>/dev/null
  wait $PID 2>/dev/null

  # Convert to MP3
  ffmpeg -y -i "$TMP" -codec:a libmp3lame -b:a 128k "$OUT" 2>/dev/null
  rm -f "$TMP"

  DUR=$(ffprobe -v quiet -show_entries format=duration -of csv=p=0 "$OUT")
  echo "  ✅ Step $step: ${OUT} (${DUR}s)"

  read -p "  Keep? (ENTER=yes, r=redo): " keep
  if [ "$keep" = "r" ]; then continue; fi
  step=$((step + 1))
done
