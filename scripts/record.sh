#!/bin/bash
# Screen recording + post-production pipeline
# Usage:
#   bash scripts/record.sh start    # Start fullscreen recording
#   bash scripts/record.sh stop       # Stop recording
#   bash scripts/record.sh trim <in> <out> <file>  # Trim + crop
#   bash scripts/record.sh subtitle <video> <srt>  # Burn subtitles
#   bash scripts/record.sh wechat <video>           # Convert for WeChat

set -e

DISPLAY="${DISPLAY:-:1}"
MONITOR_SOURCE="${MONITOR_SOURCE:-alsa_output.platform-NVDA2014_00.hdmi-stereo.3.monitor}"
SCREEN_W="${SCREEN_W:-2560}"
SCREEN_H="${SCREEN_H:-1440}"
OUTPUT_W="${OUTPUT_W:-1920}"
OUTPUT_H="${OUTPUT_H:-1080}"
OUTPUT_DIR="${OUTPUT_DIR:-$HOME/Videos}"

crop_x=$(( (SCREEN_W - OUTPUT_W) / 2 ))
crop_y=$(( (SCREEN_H - OUTPUT_H) / 2 ))

case "$1" in
  start)
    OUTPUT="${2:-$OUTPUT_DIR/recording-full.mp4}"
    echo "🔴 Recording: ${SCREEN_W}x${SCREEN_H} → $OUTPUT"
    ffmpeg -y \
      -video_size ${SCREEN_W}x${SCREEN_H} -framerate 30 -f x11grab -i ${DISPLAY}.0 \
      -f pulse -i "$MONITOR_SOURCE" \
      -c:v libx264 -preset fast -crf 23 -c:a aac -b:a 128k \
      -shortest \
      "$OUTPUT"
    ;;

  stop)
    pkill -INT ffmpeg 2>/dev/null && echo "✅ Stopped" || echo "No recording running"
    ;;

  trim)
    INPUT="$2"
    HEAD_CUT="${3:-4}"
    TAIL_CUT="${4:-8}"
    OUTPUT="${5:-${INPUT%.*}-trimmed.mp4}"

    DUR=$(ffprobe -v quiet -show_entries format=duration -of csv=p=0 "$INPUT")
    END=$(echo "$DUR - $TAIL_CUT" | bc)

    echo "Trimming: head ${HEAD_CUT}s, tail ${TAIL_CUT}s (${DUR}s → ${END}s)"
    echo "Crop: ${OUTPUT_W}x${OUTPUT_H} at (${crop_x},${crop_y})"

    ffmpeg -y -i "$INPUT" \
      -ss "$HEAD_CUT" -to "$END" \
      -vf "crop=${OUTPUT_W}:${OUTPUT_H}:${crop_x}:${crop_y}" \
      -c:v libx264 -preset fast -crf 23 -c:a aac -b:a 128k \
      "$OUTPUT"
    ls -lh "$OUTPUT"
    ;;

  subtitle)
    VIDEO="$2"
    SRT="$3"
    OUTPUT="${4:-${VIDEO%.*}-subtitled.mp4}"

    ffmpeg -y -i "$VIDEO" \
      -vf "subtitles=${SRT}:force_style='FontName=Noto Sans SC,FontSize=24,PrimaryColour=&H00E8D5C1,OutlineColour=&H002A2A28,Outline=1.5,Alignment=2,MarginV=36'" \
      -c:v libx264 -preset fast -crf 23 -c:a copy \
      "$OUTPUT"
    ls -lh "$OUTPUT"
    ;;

  wechat)
    VIDEO="$2"
    OUTPUT="${3:-${VIDEO%.*}-wechat.mp4}"

    ffmpeg -y -i "$VIDEO" \
      -vf "format=yuv420p" \
      -c:v libx264 -profile:v main -preset fast -crf 23 \
      -movflags +faststart \
      -c:a aac -b:a 128k \
      "$OUTPUT"
    ls -lh "$OUTPUT"
    ;;

  hevc)
    VIDEO="$2"
    OUTPUT="${3:-${VIDEO%.*}-hevc.mp4}"

    ffmpeg -y -i "$VIDEO" \
      -vf "format=yuv420p" \
      -c:v libx265 -preset medium -crf 26 -tag:v hvc1 \
      -c:a aac -b:a 128k \
      "$OUTPUT"
    ls -lh "$OUTPUT"
    ;;

  *)
    echo "Usage: $0 {start|stop|trim|subtitle|wechat|hevc} [args...]"
    echo ""
    echo "  start [output]       Start fullscreen recording"
    echo "  stop                 Stop recording"
    echo "  trim <in> <cut_head> <cut_tail> [output]  Trim + crop to 1920x1080"
    echo "  subtitle <video> <srt> [output]           Burn subtitles"
    echo "  wechat <video> [output]                   Convert for WeChat"
    echo "  hevc <video> [output]                     Convert to HEVC/H.265"
    exit 1
    ;;
esac
