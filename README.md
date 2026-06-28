# Video Production Pipeline

> 从一篇推文到一部 8 分 28 秒成品视频的端到端流水线。
>
> 真实案例：Prompt Caching 深度解析

## 成品速览

| 维度 | 数据 |
|------|------|
| 输入 | Akshay Pachaar 的 Prompt Caching 推文 |
| 时长 | 8 分 28 秒 |
| 分辨率 | 1920×1080 16:9 |
| 章节 | 8 章 49 步 |
| 配音 | Qwen3-TTS VoiceDesign 知性播客女声 × 49 段 |
| 风格 | vintage-editorial 奶油纸 + 陶土赤 |
| 数据来源 | 16 天 DeepSeek 真实账单 + 本会话实时 trace |
| 体积 | 14MB (H.264) / 22MB (字幕版) / 10MB (HEVC) |

## 工作流

```
URL/文章 → 口播脚本 → 章节大纲 → 网页视频 → TTS配音 → 录屏 → 后期 → 出片
```

---

## 脚本手册

所有脚本在 `scripts/` 目录，按工作流阶段排列。

### 1. 内容提取 — `extract-article.sh`

从 URL / HTML / 截图提取文章正文。

```bash
# 从 URL
bash scripts/extract-article.sh https://example.com/article article.md

# 从 X.com 保存的 HTML（本案例实际用法）
bash scripts/extract-article.sh tweet.html article.md

# 从截图 OCR（需 tesseract）
bash scripts/extract-article.sh screenshot.png article.md
```

**本案例**：从推文 HTML 提取 2,705 字符全文。

---

### 2. MUJI 风格网页 — `generate-muji-article.sh`

Markdown → 离线 HTML 网页文章，暖白纸底 + 陶土赤，可分享。

```bash
bash scripts/generate-muji-article.sh article.md article.html
```

**效果**：`#F4F2EC` 底色，Noto Serif SC，大量留白，自动暗色模式。

---

### 3. 网页视频开发

由 `/web-video-presentation` 技能驱动（详见 `SKILL.md`）。核心步骤：

1. `bash scaffold.sh ./presentation --theme=vintage-editorial`
2. 逐章开发：每章独立文件夹 + CSS 前缀隔离
3. 注册章节 → bump `STORAGE_KEY`
4. 20+ 内置主题，换主题只覆盖 `tokens.css`

---

### 4. TTS 批量合成 — `synthesize-tts.py`

调用 ComfyUI Qwen3-TTS API，逐段合成口播音频。

```bash
cd presentation
python3 scripts/synthesize-tts.py
```

**前提**：ComfyUI 运行在 `localhost:8188`。

**输出结构**：
```
public/audio/
├── coldopen/      1.mp3 ... 5.mp3     (5 段)
├── structure/     1.mp3 ... 5.mp3     (5 段)
├── internals/     1.mp3 ... 10.mp3   (10 段)
├── economics/     1.mp3 ... 5.mp3     (5 段)
├── walkthrough/   1.mp3 ... 6.mp3     (6 段)
├── trap/          1.mp3 ... 7.mp3     (7 段)
├── build/         1.mp3 ... 7.mp3     (7 段)
└── close/         1.mp3 ... 4.mp3     (4 段)
```

**本案例**：49 段总计 483 秒，VoiceDesign 音色描述：
> *"Warm, natural Chinese female podcast host. Conversational tone, moderate pace, broadcast quality."*

**音色调优经验**："young energetic ~20" 太年轻 → "podcast host 28-35 warm" 刚好，迭代了 3-4 轮。

#### `synthesize-tts-advanced.py`

高级版：断点续传、自定义音色、更多容错。

```bash
python3 scripts/synthesize-tts-advanced.py --start coldopen
```

#### `audio-record.sh`

不用 TTS，手动麦克风分段录音。

```bash
bash scripts/audio-record.sh coldopen public/audio
# ENTER 开始 → ENTER 停止 → 确认/重录
```

---

### 5. 自动播放 — `auto-play.sh`

启动开发服务器，`?auto=1` 模式：每步音频播完自动推进。

```bash
bash scripts/auto-play.sh presentation
# 浏览器打开 http://localhost:5174/?auto=1 → 空格开始
```

---

### 6. 录屏 — `record.sh`

ffmpeg 全屏录制 + 后期一体化。

```bash
# 开始
bash scripts/record.sh start ~/Videos/recording-full.mp4

# 结束
bash scripts/record.sh stop
```

**本案例**：2560×1440 全屏，30fps，H.264+AAC，524 秒原片。

可配置分辨率：
```bash
SCREEN_W=2560 SCREEN_H=1440 bash scripts/record.sh start
```

找音频源：`pactl list short sources | grep monitor`

---

### 7. 裁剪 — `trim.sh`

去头尾 + 裁掉全屏黑边，保留内容区。

```bash
bash scripts/trim.sh ~/Videos/recording-full.mp4 4 8
#                           输入文件           去头4s 去尾8s
```

**本案例**：524s → 去头 6s 去尾 9s → 1920×1080 居中裁剪 → 509s 净画面。

自动计算裁剪偏移：`x = (2560-1920)/2, y = (1440-1080)/2`

---

### 8. 字幕 — `subtitle.sh`

从音频目录生成 SRT + 烧录到视频。

```bash
# 生成字幕（基于每段 MP3 实际时长）
bash scripts/subtitle.sh generate public/audio subtitles.srt

# 烧录
bash scripts/subtitle.sh burn video.mp4 subtitles.srt video-subtitled.mp4
```

**本案例**：49 条字幕，Noto Sans SC 24px 底部居中。音画字幕三同步。

字幕样式在 `force_style` 调：
- `FontSize=24` / `Alignment=2`（底部居中）/ `MarginV=36`

---

### 9. 导出 — `export.sh`

一键出所有格式。

```bash
bash scripts/export.sh video-final.mp4
# → video-final-wechat.mp4  video-final-hevc.mp4  video-final.webm
```

| 格式 | 体积 | 兼容性 | 适用 |
|------|------|--------|------|
| H.264 MP4 | 14MB | ★★★★★ | 通用 |
| WeChat MP4 | 14MB | 微信 | 朋友圈/视频号 |
| HEVC MP4 | ~10MB | iPhone | 手机高清 |
| WebM | ~8MB | 浏览器 | 网站嵌入 |

**微信要点**：`yuv420p` + `main` profile + `faststart`。

---

### 10. 同步校验 — `sync-check.sh`

检查音频完整性 + 与视频对齐。

```bash
bash scripts/sync-check.sh public/audio ~/Videos/final.mp4
```

输出示例：
```
  coldopen:      5 mp3    76.3s
  structure:     5 mp3    43.7s
  ...
  TOTAL:        49 mp3   483.0s = 8.1min

  Audio total:  483.0s
  Video length: 509.0s
  Difference:   26.0s  ⚠️ Minor drift
```

差值 < 10s = 正常（auto-play 步间 200ms 延迟 + 结尾渐黑留白）。

---

## 依赖

| 工具 | 用途 | 安装 |
|------|------|------|
| ffmpeg + ffprobe | 录屏/裁剪/转码 | `sudo apt install ffmpeg` |
| Python 3 + BeautifulSoup4 | 脚本 | `pip install beautifulsoup4` |
| ComfyUI + Qwen3-TTS | TTS | Docker 或本地 |
| Node.js + npm | Vite | `sudo apt install nodejs` |
| tesseract (可选) | OCR | `sudo apt install tesseract-ocr tesseract-ocr-chi-sim` |

## 常见问题

**微信不能播放？** 检查 `ffprobe` 输出必须 `h264,Main,yuv420p`。不是则用 `export.sh` 重出。

**字幕不同步？** `sync-check.sh` 查差值，通常 auto-play 200ms 步间延迟累积导致。

**TTS 卡住？** ComfyUI 模型切换会卸载旧模型。全程只用一种模型。

**换主题画面重叠？** 确保 `step === N` 独占渲染，不用 `step >= N`。
