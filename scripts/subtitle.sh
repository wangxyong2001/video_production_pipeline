#!/bin/bash
# Generate SRT from audio directory + burn into video
# Usage:
#   bash scripts/subtitle.sh generate <audio_dir>           # Generate SRT
#   bash scripts/subtitle.sh burn <video> <srt> [output]    # Burn into video
set -e

case "$1" in
  generate)
    AUDIO_DIR="$2"
    OUTPUT_SRT="${3:-subtitles.srt}"
    if [ -z "$AUDIO_DIR" ]; then
      echo "Usage: $0 generate <audio_dir> [output.srt]"
      exit 1
    fi

    python3 << PYEOF
import os, re, subprocess

segments = []
for root, dirs, files in os.walk("$AUDIO_DIR"):
    chapter = os.path.basename(root)
    for f in sorted(files):
        if f.endswith('.mp3'):
            step = int(re.match(r'(\d+)', f).group(1))
            mp3 = os.path.join(root, f)
            dur = float(subprocess.check_output(
                ['ffprobe', '-v', 'quiet', '-show_entries', 'format=duration', '-of', 'csv=p=0', mp3]
            ).decode().strip())
            segments.append({'chapter': chapter, 'step': step, 'duration': dur})

# Narrations
from pathlib import Path
base = Path("$AUDIO_DIR").parent.parent / "src" / "chapters"
chap_map = {
    "coldopen": "01-coldopen", "structure": "02-structure",
    "internals": "03-internals", "economics": "04-economics",
    "walkthrough": "05-walkthrough", "trap": "06-trap",
    "build": "07-build", "close": "08-close",
}
for seg in segments:
    ch_dir = chap_map.get(seg['chapter'], '')
    nf = base / ch_dir / "narrations.ts"
    if nf.exists():
        texts = re.findall(r'"([^"]*)"', nf.read_text())
        if seg['step'] <= len(texts):
            seg['text'] = texts[seg['step'] - 1]

# Generate SRT
lines = []
t = 0.0
for i, seg in enumerate(segments):
    start, end = t, t + seg['duration']
    h = lambda s: f"{int(s//3600):02d}:{int(s%3600//60):02d}:{int(s%60):02d},{int(s%1*1000):03d}"
    lines.append(f"{i+1}\n{h(start)} --> {h(end)}\n{seg.get('text','')}\n")
    t = end

with open("$OUTPUT_SRT", 'w') as f:
    f.write('\n'.join(lines))
print(f"✅ {len(segments)} subtitles → $OUTPUT_SRT")
PYEOF
    ;;

  burn)
    VIDEO="$2"
    SRT="$3"
    OUTPUT="${4:-${VIDEO%.*}-subtitled.mp4}"
    if [ -z "$VIDEO" ] || [ -z "$SRT" ]; then
      echo "Usage: $0 burn <video.mp4> <subtitles.srt> [output.mp4]"
      exit 1
    fi

    ffmpeg -y -i "$VIDEO" \
      -vf "subtitles=${SRT}:force_style='FontName=Noto Sans SC,FontSize=24,PrimaryColour=&H00E8D5C1,OutlineColour=&H002A2A28,Outline=1.5,Alignment=2,MarginV=36'" \
      -c:v libx264 -preset fast -crf 23 -c:a copy \
      "$OUTPUT" 2>/dev/null
    ls -lh "$OUTPUT"
    ;;

  *)
    echo "Usage: $0 {generate <audio_dir> | burn <video> <srt> [output]}"
    exit 1
    ;;
esac
