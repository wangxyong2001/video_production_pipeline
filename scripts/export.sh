#!/bin/bash
# Video export — all formats from master file
# Usage: bash scripts/export.sh <input.mp4>
set -e

INPUT="$1"
if [ -z "$INPUT" ] || [ ! -f "$INPUT" ]; then
  echo "Usage: $0 <input.mp4>"
  echo "Exports to all formats: wechat, hevc, webm"
  exit 1
fi

BASE="${INPUT%.*}"
echo "Exporting: $INPUT"

# WeChat compatible (H.264 main + yuv420p + faststart)
echo "  → WeChat..."
ffmpeg -y -i "$INPUT" \
  -vf "format=yuv420p" \
  -c:v libx264 -profile:v main -preset fast -crf 23 \
  -movflags +faststart -c:a aac -b:a 128k \
  "${BASE}-wechat.mp4" 2>/dev/null
echo "    ${BASE}-wechat.mp4"

# HEVC/H.265 (smaller, higher quality)
echo "  → HEVC..."
ffmpeg -y -i "$INPUT" \
  -vf "format=yuv420p" \
  -c:v libx265 -preset medium -crf 26 -tag:v hvc1 \
  -c:a aac -b:a 128k \
  "${BASE}-hevc.mp4" 2>/dev/null
echo "    ${BASE}-hevc.mp4"

# WebM (browser-optimized)
echo "  → WebM..."
ffmpeg -y -i "$INPUT" \
  -vf "format=yuv420p" \
  -c:v libvpx-vp9 -crf 30 -b:v 0 \
  -c:a libopus -b:a 96k \
  "${BASE}.webm" 2>/dev/null || echo "    (libvpx not available, skipping)"

# All done
echo "---"
ls -lhS "${BASE}"* 2>/dev/null | grep -v "^total"
