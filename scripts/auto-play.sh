#!/bin/bash
# Auto-play sync — launch dev server with audio-driven auto-advance
# Usage: bash scripts/auto-play.sh [project_dir]
#   Opens browser at localhost:5174/?auto=1 — each step advances when audio ends

set -e

PROJECT="${1:-presentation}"
PORT="${PORT:-5174}"

cd "$(dirname "$0")/../$PROJECT" 2>/dev/null || {
  echo "Usage: $0 [project_dir]"
  echo "  Launches auto-play mode for web video presentation"
  echo "  Open http://localhost:$PORT/?auto=1 in browser"
  exit 1
}

# Kill existing dev server on this port
lsof -ti:$PORT | xargs kill 2>/dev/null || true
sleep 1

echo "🚀 Starting dev server..."
npm run dev -- --port $PORT &
DEV_PID=$!
sleep 3

# Verify
if curl -s http://localhost:$PORT/ > /dev/null 2>&1; then
  echo ""
  echo "✅ Server ready"
  echo ""
  echo "   👉 Open: http://localhost:$PORT/?auto=1"
  echo "   👉 Press SPACE to start auto-play"
  echo "   👉 Each step auto-advances when audio finishes"
  echo ""
  echo "   Recording: ffmpeg -video_size 2560x1440 -f x11grab -i :1.0 ..."
  echo "   Stop dev:  kill $DEV_PID"
else
  echo "❌ Server failed to start"
  kill $DEV_PID 2>/dev/null
  exit 1
fi
