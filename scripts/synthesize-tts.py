#!/usr/bin/env python3
"""Simple batch TTS: submit → wait for output file → convert to MP3."""

import json, urllib.request, time, os, sys, re, subprocess, glob

COMFY = "http://127.0.0.1:8188"
OUTPUT_DIR = "/home/nvidia/dgx-spark-llm-stack/workspace/ComfyUI/output"
AUDIO_DIR = os.path.join(os.path.dirname(__file__), "..", "public", "audio")
INSTRUCT = "A warm, natural Chinese female podcast host. Conversational and intimate tone, like talking to a friend over coffee. Uses occasional natural filler words. Explains technical concepts in plain, relatable language. Relaxed natural pacing. Knowledgeable but approachable. Natural speech rhythm, not stiff or robotic."

CHAPTERS = [
    ("coldopen", "01-coldopen"),
    ("structure", "02-structure"),
    ("internals", "03-internals"),
    ("economics", "04-economics"),
    ("walkthrough", "05-walkthrough"),
    ("trap", "06-trap"),
    ("build", "07-build"),
    ("close", "08-close"),
]


def load_narrations(chapter_dir):
    path = os.path.join(os.path.dirname(__file__), "..", "src", "chapters", chapter_dir, "narrations.ts")
    with open(path) as f:
        content = f.read()
    return re.findall(r'"([^"]*)"', content)


def submit(text, prefix):
    wf = {
        "1": {"inputs": {"repo_id": "Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign", "source": "HuggingFace", "precision": "bf16", "attention": "auto"}, "class_type": "Qwen3Loader"},
        "2": {"inputs": {"model": ["1", 0], "text": text, "instruct": INSTRUCT, "language": "Chinese", "seed": 42}, "class_type": "Qwen3VoiceDesign"},
        "3": {"inputs": {"filename_prefix": prefix, "audio": ["2", 0]}, "class_type": "SaveAudio"},
    }
    req = urllib.request.Request(f"{COMFY}/prompt", data=json.dumps({"prompt": wf}).encode(),
                                headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req).read()).get("prompt_id")


def wait_for_file(prefix, timeout=120):
    """Wait for FLAC file with given prefix to appear."""
    deadline = time.time() + timeout
    while time.time() < deadline:
        files = sorted(glob.glob(os.path.join(OUTPUT_DIR, f"{prefix}_*.flac")),
                      key=os.path.getmtime, reverse=True)
        if files:
            return files[0]
        time.sleep(2)
    return None


total = 0
for ch_id, ch_dir in CHAPTERS:
    narrations = load_narrations(ch_dir)
    print(f"\n📖 {ch_id} ({len(narrations)} steps)")

    for i, text in enumerate(narrations):
        step = i + 1
        dest = os.path.join(AUDIO_DIR, ch_id, f"{step}.mp3")

        if os.path.exists(dest):
            print(f"  [{step}/{len(narrations)}] ⏭ exists")
            total += 1
            continue

        prefix = f"{ch_id}_{step:02d}"
        print(f"  [{step}/{len(narrations)}] 🎤 {text[:50]}...")

        # Clean any old file with same prefix
        for old in glob.glob(os.path.join(OUTPUT_DIR, f"{prefix}_*.flac")):
            os.remove(old)

        pid = submit(text, prefix)
        flac = wait_for_file(prefix)

        if flac:
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            subprocess.run(["ffmpeg", "-y", "-i", flac, "-codec:a", "libmp3lame", "-b:a", "128k", dest],
                          capture_output=True)
            os.remove(flac)
            total += 1
            print(f"    ✅ → audio/{ch_id}/{step}.mp3")
        else:
            print(f"    ❌ timeout")
            # Try next

print(f"\n✨ {total} audio segments ready")
print(f"   cd presentation && npm run dev")
print(f"   open http://localhost:5174/?auto=1")
