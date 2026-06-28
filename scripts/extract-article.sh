#!/bin/bash
# Article extraction — URL / HTML / screenshot → clean markdown article
# Usage: bash scripts/extract-article.sh <source> [output.md]
#   Supports: URL, .html file, .png screenshot
set -e

SOURCE="$1"
OUTPUT="${2:-article.md}"

if [ -z "$SOURCE" ]; then
  echo "Usage: $0 <url|file.html|screenshot.png> [output.md]"
  echo "  Extracts article text from various sources into clean markdown"
  exit 1
fi

case "$SOURCE" in
  http*)
    echo "🌐 Fetching URL: $SOURCE"
    # Download + extract
    TMP_HTML="/tmp/article_dl.html"
    curl -sL "$SOURCE" -o "$TMP_HTML"
    python3 << PYEOF
from bs4 import BeautifulSoup
import re, sys

with open("$TMP_HTML") as f:
    soup = BeautifulSoup(f.read(), 'html.parser')

# Try article tag, then body
article = soup.find('article') or soup.find('body')
if not article:
    print("❌ No content found")
    sys.exit(1)

text = article.get_text(separator='\n', strip=True)
# Clean: collapse whitespace
text = re.sub(r'\n{3,}', '\n\n', text)
# Remove excessive short lines (CSS/JS fragments)
lines = [l for l in text.split('\n') if len(l) > 3 or l.strip() == '---']

with open("$OUTPUT", 'w') as f:
    f.write('\n'.join(lines))
print(f"✅ {len(lines)} lines → $OUTPUT")
PYEOF
    rm -f "$TMP_HTML"
    ;;

  *.html|*.htm)
    echo "📄 Extracting HTML: $SOURCE"
    python3 << PYEOF
from bs4 import BeautifulSoup
import re

with open("$SOURCE") as f:
    soup = BeautifulSoup(f.read(), 'html.parser')

article = soup.find('article') or soup.find('body')
text = article.get_text(separator='\n', strip=True)
text = re.sub(r'\n{3,}', '\n\n', text)
lines = [l for l in text.split('\n') if len(l) > 3]

with open("$OUTPUT", 'w') as f:
    f.write('\n'.join(lines))
print(f"✅ {len(lines)} lines → $OUTPUT")
PYEOF
    ;;

  *.png|*.jpg|*.jpeg|*.webp)
    echo "🖼️  Screenshot: $SOURCE"
    echo "   Note: OCR requires tesseract. Install: sudo apt install tesseract-ocr tesseract-ocr-chi-sim"
    if command -v tesseract &>/dev/null; then
      tesseract "$SOURCE" "$OUTPUT" -l chi_sim+eng 2>/dev/null
      echo "✅ OCR → $OUTPUT"
    else
      echo "❌ tesseract not installed. Copy text manually or install tesseract."
    fi
    ;;

  *)
    echo "❌ Unsupported source type: $SOURCE"
    echo "   Supported: http(s)://, .html, .png/.jpg"
    exit 1
    ;;
esac

wc -c "$OUTPUT" | awk '{print "   " $1 " bytes"}'
