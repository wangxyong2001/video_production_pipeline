# Video Production Pipeline

> Article → Script → Web Video → TTS Audio → Record → Final Video

End-to-end workflow for turning any technical article into a produced video with AI voiceover.

## What This Is

A Claude Code skill that orchestrates the complete video production pipeline:

| Phase | What It Does |
|-------|-------------|
| **Content** | Extract article → Bilibili-style script → Chapter outline → Podcast script |
| **Web Dev** | Vite + React + TS scaffold → 20+ themes → Chapter-by-chapter iteration |
| **Voice** | ComfyUI Qwen3-TTS → VoiceDesign tuning → Batch 49 segments |
| **Record** | ffmpeg fullscreen capture → Crop → Trim → Subtitle burn |
| **Export** | H.264 universal / HEVC HD / WeChat compatible / WebM web |

## Quick Start

```
/video-production-pipeline
```

Then follow the checkpoint flow — the skill guides you through each phase.

## Key Data Sources

- **DeepSeek billing CSV** — 16-day real cost data
- **Claude Code Trace API** (`localhost:19527`) — live session metrics
- **ComfyUI API** (`localhost:8188`) — TTS/ASR workflow submission

## Prerequisites

- Node.js + npm (for Vite presentation)
- ffmpeg + ffprobe (for recording and post-production)
- ComfyUI with Qwen3-TTS custom nodes (for AI voiceover)
- Python 3 + BeautifulSoup4 (for article extraction)

## Skill Structure

```
video-production-pipeline/
├── SKILL.md              # Full workflow reference
├── README.md
└── scripts/
    ├── synthesize-tts.py           # Simple batch TTS (file-based detection)
    └── synthesize-tts-advanced.py  # Advanced batch TTS (history polling)
```

## Output Example

From a single tweet thread → 8-chapter 49-step video:
- 8 minutes 29 seconds
- 1920×1080 16:9
- Podcast-style Chinese female voiceover
- Real production data (16-day DeepSeek billing)
- Vintage editorial theme
