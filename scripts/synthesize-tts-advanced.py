#!/usr/bin/env python3
"""
Batch synthesize all video presentation narrations using ComfyUI Qwen3-TTS.
Outputs MP3 files to public/audio/<chapter-id>/<step>.mp3

Usage:
  python3 scripts/synthesize-qwen-tts.py [--speaker Vivian] [--start CHAPTER_ID]
"""

import json, urllib.request, time, os, sys, shutil, subprocess

COMFY_API = "http://127.0.0.1:8188"
OUTPUT_DIR = os.path.join(os.path.dirname(__file__), "..", "public", "audio")
COMFY_OUTPUT = "/home/nvidia/dgx-spark-llm-stack/workspace/ComfyUI/output"

# All chapters in order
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


def load_narrations(chapter_dir: str) -> list[str]:
    """Extract narration strings from a narrations.ts file."""
    path = os.path.join(
        os.path.dirname(__file__), "..", "src", "chapters",
        chapter_dir, "narrations.ts"
    )
    with open(path) as f:
        content = f.read()
    # Extract string literals
    import re
    strings = re.findall(r'"([^"]*)"', content)
    # Filter out empty strings and export-related strings
    return [s for s in strings if s and "export" not in s and "narrations" not in s]


def submit_tts(text: str, chapter_id: str, step_num: int, speaker: str = "Vivian") -> str:
    """Submit a TTS job and return the prompt_id."""
    instruct = "A warm, natural Chinese female podcast host. Conversational and intimate tone, like talking to a friend over coffee. Uses occasional natural filler words. Explains technical concepts in plain, relatable language. Relaxed natural pacing. Knowledgeable but approachable. Natural speech rhythm, not stiff or robotic."

    workflow = {
        "1": {
            "inputs": {
                "repo_id": "Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign",
                "source": "HuggingFace",
                "precision": "bf16",
                "attention": "auto"
            },
            "class_type": "Qwen3Loader",
        },
        "2": {
            "inputs": {
                "model": ["1", 0],
                "text": text,
                "instruct": instruct,
                "language": "Chinese",
                "seed": 42 + step_num
            },
            "class_type": "Qwen3VoiceDesign",
        },
        "3": {
            "inputs": {
                "filename_prefix": f"{chapter_id}_{step_num:02d}",
                "audio": ["2", 0]
            },
            "class_type": "SaveAudio",
        }
    }

    req = urllib.request.Request(
        f"{COMFY_API}/prompt",
        data=json.dumps({"prompt": workflow}).encode(),
        headers={"Content-Type": "application/json"}
    )
    resp = json.loads(urllib.request.urlopen(req).read())
    return resp.get("prompt_id")


def wait_for_completion(prompt_id: str, timeout_s: int = 300) -> list[str]:
    """Wait for prompt to complete, return list of output filenames."""
    deadline = time.time() + timeout_s
    while time.time() < deadline:
        time.sleep(2)
        try:
            hist = json.loads(urllib.request.urlopen(
                f"{COMFY_API}/history/{prompt_id}"
            ).read())
            if prompt_id in hist:
                outputs = hist[prompt_id].get("outputs", {})
                files = []
                for node_out in outputs.values():
                    for item in node_out:
                        fname = item.get("filename", "")
                        subfolder = item.get("subfolder", "")
                        if fname:
                            files.append(os.path.join(subfolder, fname) if subfolder else fname)
                return files
        except Exception as e:
            pass
    return []


def find_and_move(src_prefix: str, dest_path: str) -> bool:
    """Find the generated FLAC file and convert to MP3 at dest."""
    import glob
    pattern = os.path.join(COMFY_OUTPUT, f"{src_prefix}*.flac")
    matches = sorted(glob.glob(pattern), key=os.path.getmtime, reverse=True)
    if not matches:
        print(f"  ⚠️  No FLAC found for {src_prefix}")
        return False

    src = matches[0]
    os.makedirs(os.path.dirname(dest_path), exist_ok=True)

    # Convert FLAC to MP3 using ffmpeg
    try:
        subprocess.run(
            ["ffmpeg", "-y", "-i", src, "-codec:a", "libmp3lame", "-b:a", "128k", dest_path],
            capture_output=True, check=True
        )
        os.remove(src)  # Clean up FLAC
        return True
    except Exception as e:
        print(f"  ⚠️  FFmpeg failed: {e}")
        # Fallback: just copy the FLAC
        shutil.copy(src, dest_path.replace('.mp3', '.flac'))
        return True


def main():
    speaker = "Vivian"
    start_chapter = None

    args = sys.argv[1:]
    i = 0
    while i < len(args):
        if args[i] == "--speaker" and i + 1 < len(args):
            speaker = args[i + 1]
            i += 2
        elif args[i] == "--start":
            start_chapter = args[i + 1]
            i += 2
        else:
            i += 1

    print(f"🎤 Synthesizing with speaker: {speaker}")
    print(f"📂 Output: {OUTPUT_DIR}")
    print()

    total = 0
    skip = start_chapter is not None

    for chapter_id, chapter_dir in CHAPTERS:
        if skip:
            if chapter_id == start_chapter:
                skip = False
            else:
                print(f"  ⏭  Skipping {chapter_id}")
                continue

        narrations = load_narrations(chapter_dir)
        print(f"\n📖 Chapter: {chapter_id} ({len(narrations)} steps)")

        for i, text in enumerate(narrations):
            step_num = i + 1  # 1-indexed
            dest = os.path.join(OUTPUT_DIR, chapter_id, f"{step_num}.mp3")

            # Skip if already exists
            if os.path.exists(dest):
                print(f"  [{step_num}/{len(narrations)}] ⏭  Already exists")
                total += 1
                continue

            prefix = f"{chapter_id}_{step_num:02d}"
            print(f"  [{step_num}/{len(narrations)}] 🎵 {text[:50]}...")

            pid = submit_tts(text, chapter_id, step_num, speaker)
            files = wait_for_completion(pid)

            if files:
                ok = find_and_move(prefix, dest)
                if ok:
                    total += 1
                    print(f"    ✅ → audio/{chapter_id}/{step_num}.mp3")
            else:
                print(f"    ❌ Timeout")

    print(f"\n✨ Done! {total} audio segments generated.")
    print(f"Run: cd presentation && npm run dev")
    print(f"Then open: http://localhost:5174/?auto=1")


if __name__ == "__main__":
    main()
