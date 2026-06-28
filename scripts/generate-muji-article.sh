#!/bin/bash
# MUJI-style web article generator
# Usage: bash scripts/generate-muji-article.sh <article.md> [output.html]
#   Creates a beautiful single-file HTML article in MUJI / vintage-editorial style
set -e

INPUT="$1"
OUTPUT="${2:-${INPUT%.*}.html}"

if [ -z "$INPUT" ] || [ ! -f "$INPUT" ]; then
  echo "Usage: $0 <article.md> [output.html]"
  echo "  Generates a warm cream + terracotta editorial-style web article"
  exit 1
fi

TITLE=$(head -1 "$INPUT" | sed 's/^# *//')
CONTENT=$(python3 -c "
import html, re
with open('$INPUT') as f:
    text = f.read()
# Skip title line
lines = text.split('\n')[2:]
# Basic markdown → HTML paragraphs
out = []
for line in lines:
    line = line.strip()
    if not line: continue
    if line.startswith('## '):
        out.append(f'<h2>{html.escape(line[3:])}</h2>')
    elif line.startswith('### '):
        out.append(f'<h3>{html.escape(line[4:])}</h3>')
    elif line.startswith('- '):
        out.append(f'<li>{html.escape(line[2:])}</li>')
    elif line == '---':
        out.append('<hr class=\"rule\">')
    else:
        out.append(f'<p>{html.escape(line)}</p>')
print('\n'.join(out))
")

cat > "$OUTPUT" << HTMLEOF
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>${TITLE}</title>
<style>
  :root {
    --ground: #F4F2EC;
    --ink: #2A2A28;
    --secondary: #7C7B76;
    --hairline: #D9D6CD;
    --accent: #C25E3A;
  }
  *,*::before,*::after{margin:0;padding:0;box-sizing:border-box}
  html{font-size:16px;-webkit-font-smoothing:antialiased}
  body{
    background:var(--ground);color:var(--ink);
    font-family:"Noto Serif SC","Source Han Serif SC",Georgia,serif;
    font-weight:400;line-height:1.85;cursor:default;
  }
  .corner-mark{
    position:fixed;top:24px;right:24px;
    width:8px;height:8px;background:var(--accent);z-index:100;
  }
  article{
    max-width:680px;margin:0 auto;padding:160px 32px 240px;
  }
  h1{
    font-size:36px;font-weight:400;line-height:1.35;letter-spacing:0.02em;
    margin-bottom:32px;color:var(--ink);
  }
  h2{
    font-size:22px;font-weight:400;line-height:1.5;letter-spacing:0.02em;
    margin:96px 0 32px;color:var(--ink);
  }
  h3{font-size:18px;font-weight:500;margin:48px 0 16px;color:var(--ink)}
  p{
    font-size:16px;font-weight:300;line-height:1.85;margin-bottom:28px;
    color:var(--ink);
  }
  li{
    font-size:16px;line-height:1.85;padding:14px 0;
    border-bottom:1px solid var(--hairline);color:var(--ink);
    list-style:none;font-weight:300;
  }
  li:first-child{border-top:1px solid var(--hairline)}
  .rule{border:none;border-top:1px solid var(--hairline);margin:48px 0}
  .pull-quote{
    margin:48px 0;padding-left:16px;
    border-left:1px solid var(--hairline);
    font-size:18px;font-weight:300;line-height:1.8;
    color:var(--secondary);font-style:normal;
  }
  .hero-label{
    font-size:11px;letter-spacing:0.12em;text-transform:uppercase;
    color:var(--secondary);margin-bottom:48px;
  }
  .meta{font-size:12px;letter-spacing:0.08em;color:var(--secondary);margin-top:48px}
  .figure{margin:48px 0}
  .figure img{width:100%;height:auto;display:block}
  .figure .caption{font-size:11px;letter-spacing:0.08em;color:var(--secondary);margin-top:16px}
  @media(max-width:720px){article{padding:80px 20px 160px}}
  @media(prefers-color-scheme:dark){
    :root{--ground:#1a1714;--ink:#f5f0e5;--secondary:#7a7972;--hairline:#2f2a25}
  }
</style>
</head>
<body>
<div class="corner-mark" aria-hidden="true"></div>
<article>
  <div class="hero-label">Longform / Technical</div>
  <h1>${TITLE}</h1>
  ${CONTENT}
</article>
</body>
</html>
HTMLEOF

echo "✅ $OUTPUT"
wc -c "$OUTPUT" | awk '{print "   " $1 " bytes"}'
echo "   Theme: vintage-editorial (warm cream + terracotta)"
echo "   Auto dark mode supported"
