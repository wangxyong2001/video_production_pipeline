# Video Production Pipeline — Article to Video End-to-End

从一篇文章到一部成品视频的完整工作流。涵盖内容编写、网页视频开发、
TTS 音频合成、录屏与后期。

## 适用场景

- 把技术文章/推文/博客做成视频讲解
- 需要真实数据驱动的技术深度内容
- 需要 AI 配音 + 视觉演示的录屏视频

## 工作流总览

```
Phase 1  内容编写
  1.1  提取原文 → article.md
  1.2  一次产出 script.md + outline.md（B站口播稿 + 开发计划）
  1.3  Checkpoint Plan：用户确认稿子/大纲/主题/素材/模式
   ▼
Phase 2  网页开发（web-video-presentation skill）
  2.1  脚手架：Vite + React + TS + 主题 tokens
  2.2  第 1 章 = 主线程完整版（强制 anchor）
  2.3  第 2~N 章（逐章确认 / 顺序 / 并行）
  2.4  每章完工自检（CHAPTER-CRAFT.md）
   ▼
Phase 3  音频合成
  3.1  播客风格口播稿优化（自然口语、去 AI 味）
  3.2  TTS 音色选择与测试（ComfyUI Qwen3-TTS VoiceDesign）
  3.3  批量合成 → public/audio/<chapter-id>/<step>.mp3
   ▼
Phase 4  录屏 + 后期
  4.1  ?auto=1 音画同步自动播放
  4.2  ffmpeg 全屏录屏
  4.3  裁剪去边 + 去头尾
```

## Phase 1 —— 内容编写

### 1.1 提取原文

```bash
# 从 HTML 提取推文正文
python3 -c "
from bs4 import BeautifulSoup
soup = BeautifulSoup(open('tweet.html'), 'html.parser')
print(soup.find('article').get_text(separator='\n', strip=True))
"
```

### 1.2 口播稿规则（SCRIPT-STYLE.md）

**必须遵守**：
- 信息保留度 ≥ 60%（`len(script) / len(article) ≥ 0.6`）
- B 站风格：短句 ≤ 20 字，第二人称（你/我们），3 秒钩子
- 去 AI 味五类：假共情、假深刻、自我标榜、万能模板、排比堆砌
- 每段用 `---` 分隔 = 一个 step 边界

### 1.3 outline.md 格式

```markdown
# Video Outline
> **主题**：`<theme-id>`
> **总时长**：约 X 分 X 秒
> **章节数**：N 章 / M 步

## 1. <chapter-id> — <标题>（S steps · ~Ts）
**信息池**（从 article 抽的数字/引用/案例，供 chapter agent 挂画面）：
- 数字：XXX — 来源 article §1
- 术语：XXX — 来源 article §2

**开发计划**：
- step 1 (~Ts) — 屏幕内容
```

## Phase 2 —— 网页视频开发

### 2.1 脚手架

```bash
cd /path/to/skill/web-video-presentation
bash scripts/scaffold.sh ./presentation --theme=vintage-editorial
```

内置 20+ 主题，存放在 `themes/*/theme.json` + `tokens.css`。
换主题只覆盖一个文件：`src/styles/tokens.css`。

### 2.2 主题选择流程

推荐先试 3-5 个对比，不同底色/气质：
- `blueprint`：深蓝+青色，工程图纸风
- `midnight-press`：暗咖啡+热橙，电影感
- `indigo-porcelain`：瓷白+靛蓝墨，学术期刊
- `creative-voltage`：电光蓝+霓虹黄，朋克工作室
- `vintage-editorial`：奶油纸+陶土赤，杂志专栏

### 2.3 章节开发关键规则

**每章必须**：
- `narrations.ts` 数组长度 = 代码中最大 step + 1
- CSS 前缀隔离（`.co-`, `.st-`, `.in-` 等）
- 颜色字体全走 `var(--token)`
- `step === N` 独占渲染，不累积显示
- 每章至少 1-2 处 CSS/SVG/JS 视觉演示
- `npx tsc --noEmit` 零错误

**避免**：
- 紫粉渐变、圆角彩色边框、emoji、假数据
- 浅色主题下内容累积叠加（深色底看不出来，浅色底全暴露）

### 2.4 注册章节

```typescript
// src/registry/chapters.ts
export const CHAPTERS: ChapterDef[] = [
  { id: "coldopen", narrations: coldopenNarrations, Component: Coldopen },
  { id: "structure", narrations: structureNarrations, Component: Structure },
  // ...
];
```

每次增删章节后 bump `STORAGE_KEY`（`useStepper.ts`）。

## Phase 3 —— 播客脚本 + TTS 音频

### 3.1 播客风格转换

从 B 站画面驱动脚本 → 纯音频播客脚本的关键差异：

| 画面脚本 | 播客脚本 |
|---------|---------|
| 短句 ≤ 20 字 | 自然段落，可以长句 |
| 画面依赖（"看这个"） | 描述性语言（"我跟你说"） |
| 47 段碎片化 | 10 段完整叙事 |
| 视觉冲击驱动 | 声音节奏驱动 |

**自然口语配方**：
- 语气词：啊、对、其实、那、哦
- 口语连接：咱们、说白了、就是说
- 避免模板："首先其次最后"→ 融进自然过渡

### 3.2 Qwen3-TTS VoiceDesign 音色

```python
# ComfyUI API 提交 TTS 工作流
instruct = "A warm, natural Chinese female podcast host. Conversational and intimate tone..."
workflow = {
    "1": {"inputs": {...}, "class_type": "Qwen3Loader"},
    "2": {"inputs": {"model": ["1", 0], "text": text, "instruct": instruct, ...}, "class_type": "Qwen3VoiceDesign"},
    "3": {"inputs": {"filename_prefix": prefix, "audio": ["2", 0]}, "class_type": "SaveAudio"},
}
```

**音色调优经验**：
- "young energetic ~20" → 太年轻，像小朋友
- "podcast host 28-35 warm articulate" → 刚好
- 关键词：professional, warm, moderate pace, broadcast quality
- 中文女声预设：Vivian（成熟）/ Serena（成熟）/ VoiceDesign（自定义）

### 3.3 批量合成

```python
# synthesize-simple.py 核心逻辑
for chapter_id, chapter_dir in CHAPTERS:
    narrations = load_narrations(chapter_dir)
    for i, text in enumerate(narrations):
        prefix = f"{chapter_id}_{i+1:02d}"
        pid = submit(text, prefix)           # POST /prompt
        flac = wait_for_file(prefix, 120)    # 等 FLAC 落地
        ffmpeg(flac → mp3)                   # 转 MP3
        os.remove(flac)                      # 清理
```

**坑**：history API 轮询不可靠 → 改用文件落地检测。

### 3.4 音频输出结构

```
presentation/public/audio/
├── coldopen/      1.mp3 ... 5.mp3
├── structure/     1.mp3 ... 5.mp3
├── internals/     1.mp3 ... 10.mp3
├── economics/     1.mp3 ... 5.mp3
├── walkthrough/   1.mp3 ... 6.mp3
├── trap/          1.mp3 ... 7.mp3
├── build/         1.mp3 ... 7.mp3
└── close/         1.mp3 ... 4.mp3
```

## Phase 4 —— 录屏 + 后期

### 4.1 Auto 模式

```
http://localhost:5174/?auto=1
```

按空格启动，音频自动推进 step，音画天然同步。

### 4.2 ffmpeg 全屏录屏

```bash
# 全屏录制（2560×1440）
ffmpeg -y \
  -video_size 2560x1440 -framerate 30 -f x11grab -i :1.0 \
  -f pulse -i <audio_monitor_source> \
  -c:v libx264 -preset fast -crf 23 -c:a aac -b:a 128k \
  -shortest \
  ~/Videos/output.mp4
```

找音频源：
```bash
pactl list short sources | grep monitor
```

### 4.3 后期：裁剪 + 去黑边

```bash
# 一步到位：去头尾 + 裁到 1920×1080 中心
ffmpeg -y -i input.mp4 \
  -ss 6 -to 515 \
  -vf "crop=1920:1080:320:180" \
  -c:v libx264 -preset fast -crf 23 -c:a aac -b:a 128k \
  final.mp4
```

裁剪偏移计算：`x = (screen_w - 1920) / 2`, `y = (screen_h - 1080) / 2`

### 4.4 微调头尾

```bash
# 再裁 1 秒（无损，-c copy）
ffmpeg -y -i final.mp4 -ss 1 -c copy final2.mp4
```

## 数据驱动

关键：用真实数据替代虚构示例，说服力大幅提升。

```python
# 从 DeepSeek 账单 CSV 提取
# amount-2026-6.csv: input_cache_hit/miss_tokens, output_tokens, request_count
# cost-2026-6.csv: per-day per-model cost

# 从 Claude Code trace API 提取
curl http://127.0.0.1:19527/api/sessions | jq
curl http://127.0.0.1:19527/api/sessions/{id}/records
# 返回: input/output/cache_read_tokens, turn_count, duration_ms, model
```

## 常用工具清单

| 工具 | 用途 |
|------|------|
| `jq` | JSON 处理 |
| `ffmpeg` | 录屏、裁剪、格式转换 |
| `ffprobe` | 查看视频时长/分辨率 |
| `pactl` | PipeWire/PulseAudio 音频源管理 |
| `xdpyinfo` | 查显示器分辨率 |
| `npx tsc --noEmit` | TypeScript 类型检查 |
| `npm run build` | Vite 生产构建 |
| BeautifulSoup | HTML 正文提取 |
| ComfyUI API | TTS/ASR 工作流提交 |

## 经验教训

1. **主题先试 3-5 个**：深色底浅色底各试几个，项目气质定型后再写代码
2. **素材用真实数据**：618 账单 CSV + Claude Code trace API → 比编造强 100 倍
3. **浅色主题警惕叠加**：深色底 0.4 透明看不出，浅色底全暴露 → `step === N` 独占
4. **VoiceDesign 音色迭代**：测试 → 描述词调整 → 再测试，3-4 轮找到对的音色
5. **TTS 批量用文件检测**：别用 history API 轮询，直接等 FLAC 落地
6. **播客脚本 ≠ 画面脚本**：纯音频需要更长的自然段落和描述性语言
7. **ComfyUI 模型互斥**：CustomVoice 和 VoiceDesign 切换会卸载对方，一批用一种
8. **STORAGE_KEY bump**：每次改章节结构都要 bump，否则持久化游标跳错步

## 产出文件结构

```
my-video/
├── article.md                   原文
├── script.md                    B站画面脚本（47 段）
├── script-podcast.md            播客脚本（10 段）
├── outline.md                   章节开发计划
├── presentation/                Vite + React + TS 项目
│   ├── src/chapters/            8 章 49 步
│   ├── src/styles/tokens.css    主题
│   ├── public/audio/           49 段 MP3
│   ├── public/img/              配图素材
│   └── scripts/                 TTS 合成脚本
└── output/
    └── prompt-caching-final.mp4  成品视频
```
