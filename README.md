# ！？珠珠？！ · 命运回廊 · 弹珠试炼

[![Game Off 2026](https://img.shields.io/badge/Game%20Off-2026%20%C2%B7%20SHIFT-6f42c1)](https://itch.io/jam/game-off-2026)
[![Godot](https://img.shields.io/badge/Godot-4.6.3-478cbf?logo=godot-engine&logoColor=white)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Android%20%7C%20Web-3ddc84)](#)
[![Version](https://img.shields.io/badge/version-1.13.0-orange)](CHANGELOG.md)

> **GitHub Game Off 2026 参赛作品**，主题 **SHIFT**。
>
> 手机端 **横屏像素风** 弹珠肉鸽（Pachinko × Roguelike）游戏。
> 把命运琉璃珠射进弹珠台，看它撞在哪里、落进哪个洞——那就是你的命。
> 而这一次，你可以**按 SHIFT 反转重力**，让弹珠上浮或下落。

![游戏截图](docs/screenshots_v113/v113_02_board_shift_button.png)

> **版本说明**：源码、Windows 版、APK、Web 包**均为 v1.13.0**，四者一致。下载见下方「安装试玩」。

---

## 这是什么

每个人出生时都有一颗**命运琉璃珠**，代表一生的命运。当琉璃珠出现裂痕，持有者会被拉入**命运回廊**——一座超脱现世、无限堆叠的巨型弹珠神殿。

回廊里，巨大的弹珠台就是命运本身：**立柱是相遇与磨砺，槽位是结果，虚空大坑是彻底的失败**。守命者会在台上巡游，撞偏你的弹珠，不让你改变命运。

你要做的，是在有限的弹珠里打出足够的分，一关一关走完回廊。

---

## 玩法

```
主菜单「开始试炼」
  → 2D 像素走廊：虚拟摇杆左右移动，走到门边进房间
  → 【准备阶段】上半屏购物、下半屏看牌组
      点「开始试炼」→ 弹出「命运双倍注？」（双倍押注 / 稳妥开局）
  → 【正式游玩】按住左侧弹簧蓄力（力度来回摆动 + 虚线轨迹预判）→ 松手向右发射
      → 弹珠在错落立柱阵中弹跳 → 随时按 SHIFT 反转重力改变轨迹
      → 落入底部 6 个随机框结算
  → 达标立即过关（+5 金币，剩余弹珠入库）→ 回走廊，下一扇门解锁
  → 3 间全通：胜利结算；5 颗弹珠用完未达标：失败结算
  → 一局结束：部分弹珠/卡牌进入「行囊」（跨局公共变量），可勾选带入下一局
```

### 核心机制

| 机制 | 说明 |
| --- | --- |
| **重力反转（SHIFT）** | 台面左侧中央发射，向右弹出；按 SHIFT 反转重力，弹珠改为上浮。只改下落方向，**不改任何得分规则** |
| **错落立柱** | 6 列 × 7 行 = 42 根，奇数行横移半列距 |
| **五种立柱** | 普通（仅反弹）/ 黄色（每撞一次本球基础分 +1）/ 绿色（相邻绿柱间有真实碰撞连线，撞线再反弹）/ 黑色（每撞一次最终得分 −1）/ 白色（每撞按 20%+10%×已撞次数 概率 +1 金币） |
| **随机落入框** | 每关 6 个框的倍率（0 / 1 / 1.5 / 2 / 3 / 5）与奖励（无 / 金币 +2 / 再射一球）全部随机 |
| **卡牌** | 强力（力度 +30%）、分裂（撞首柱分裂 3 颗）、质量（低反弹 / 免疫粘性）、缩小（体积 ×0.8 / 速度 ×1.2）—— 拖到弹珠灯生效 |
| **装备** | 反射器（反弹增强）、粘性器（黏住约 0.9s）—— 拖到立柱生效 |
| **弹珠** | 普通珠基础分 5，进阶珠 10（3 颗普通珠合成）；双倍注下得分 ×2 |
| **双倍注** | 买完道具点「开始试炼」时选择：得分 ×2、金币 ×2、黑柱惩罚 ×2、失败碎片减半 |
| **局外行囊** | 一局结束最多带出 3 珠 + 2 卡，下局开局可勾选带入（弹珠 ≤3、卡牌 ≤2） |

### 关卡

| 关卡 | 名称 | 目标分 | 关卡 buff |
| --- | --- | --- | --- |
| 1 | 裂纹初现 | 25 | 最终得分 ×0.8 |
| 2 | 因果倒错 | 38 | 弹珠基础分 ×1.2 |
| 3 | 无柱之渊 | 45 | 普通立柱全部消失（只剩黄 / 绿） |

初始金币 9，每关发 5 枚弹珠，过关奖励 5 金币。每关开始随机抽一张**命运事件**，会改变本关规则（+球 / +金币 / 黄柱加成 / 目标分变化 / 额外碎片）。

存档（最高分、累计命运碎片、游玩局数）写入 `user://fate_save.json`。

---

## 技术栈

| 项 | 值 |
| --- | --- |
| 引擎 | Godot **4.6.3** stable（Mobile 渲染器） |
| 分辨率 | 1280×720，`canvas_items / keep` 自适应全面屏，锁定横屏 |
| 美术 | 像素风：低分辨率逐像素绘制 → NEAREST 放大；UI 面板方角硬边框、无阴影 |
| 音频 | 8bit / chiptune：方波 + 三角波贝斯 + 噪声鼓 + 快速琶音（5 首 BGM + 13 个音效） |
| 目标平台 | Windows x86_64 · Android arm64-v8a（minSdk 24 / targetSdk 36）· Web（Godot 4 多线程） |
| 语言 | GDScript |

---

## 快速开始

### 编辑器运行

1. 安装 [Godot 4.6.3](https://godotengine.org/download)（标准版即可，不需要 .NET）
2. 打开 Godot →「导入」→ 选择本目录的 `project.godot`
3. 按 F5 运行，主场景为 `scenes/main_menu.tscn`

```bash
# 或者命令行启动
godot --path . --resolution 1280x720
```

> 首次打开时 Godot 会重新导入资源（生成 `.godot/` 缓存目录），耗时约 1–2 分钟。该目录已被 `.gitignore` 排除。

### 构建 Web（itch.io 用）

```bash
godot --headless --path . --export-release "Web" build/web/index.html
# 打包成 itch.io 可上传的 ZIP（index.html 必须在根目录）
```

Web 导出需要 Godot 4.6.3 的导出模板。产物约 54 MB（9 个文件），符合 itch.io 的 500 MB / 1000 文件限制。

> **itch.io 注意**：上传 ZIP 后，在 Embed options 里勾选 **SharedArrayBuffer support**，否则 Godot 4 的 Web 版无法启动。

### 构建 APK

需要先配置 Android 导出模板（Godot 编辑器 → 编辑器 → 管理导出模板）。

```powershell
powershell -ExecutionPolicy Bypass -File tools/build_apk.ps1
```

导出配置见 `export_presets.cfg`，详细说明见 [`build/RELEASE_EXPORT.md`](build/RELEASE_EXPORT.md)。

### 安装试玩

| 方式 | 文件 | 说明 |
| --- | --- | --- |
| **Windows** | `zhuzhu-fate-windows.zip` | 约 50 MB，解压后双击 `zhuzhu-fate.exe`，免安装 |
| **Android** | `zhuzhu-fate-v1.13.0.apk` | arm64-v8a · minSdk 24 · targetSdk 36 · v2+v3 签名 |
| **网页版** | `zhuzhu-fate-web.zip` | 约 25 MB，解压后起 HTTP 服务打开 |

下载地址：[最新 Release](https://github.com/lzitong01-wq/danzhu-game/releases/latest)

**网页版必须通过 HTTP 打开**（`file://` 不行，SharedArrayBuffer 需要）：

```bash
unzip zhuzhu-fate-web.zip -d web
cd web && python -m http.server 8080
# 浏览器访问 http://localhost:8080/index.html
```

> 上传到 itch.io 时，在 Embed options 里勾选 **SharedArrayBuffer support**，否则 Godot 4 的 Web 版起不来。

**Android 安装**：允许「未知来源」→ 安装 → 启动（自动横屏）。
应用名 **！？珠珠？！**，包名 `com.fatezhuzhu.game`，仅 arm64-v8a。

**Windows 运行**：解压 `zhuzhu-fate-windows.zip` → 双击 `zhuzhu-fate.exe`。
单文件，pck 已内嵌，不需要安装运行库（Windows 10/11 x86_64）。

APK 与 Web 包都作为 Release 附件发布，不在仓库内——构建产物入库会让仓库永久膨胀，且每次重新导出都会产生新的二进制差异。

---

## 操作

游戏会自动识别输入方式：**首次用鼠标/键盘就按 PC 操作，首次用触摸就按手机操作**（手机才显示虚拟摇杆）。

### PC / Web

| 操作 | 说明 |
| --- | --- |
| `A`·`D` 或 `←`·`→` | 走廊移动 |
| `F` | 交互：靠近 NPC / 门时进房，对话中推进打字机 |
| 鼠标左键 | 点按钮、拖动装备与弹珠 |
| **按住左侧弹簧** | 蓄力（力度条摆动 + 虚线轨迹预判），松手向右发射 |
| `Shift` 键 / 右侧 SHIFT 按钮 | **反转重力**：弹珠改为上浮，再按恢复下落 |
| `II`（左上角） | 暂停：继续 / 本局重新开始 / 退出到主菜单 / 放弃本局 |

### 手机

| 操作 | 说明 |
| --- | --- |
| 左下虚拟摇杆 | 走廊移动 |
| 「交互」按钮 | 靠近 NPC / 门时进房 |
| 按住左侧弹簧 | 蓄力发射 |
| 右侧 SHIFT 按钮 | 反转重力 |
| 左上 `II` | 暂停 |

### 通用操作

| 操作 | 说明 |
| --- | --- |
| 「购买」 | 准备阶段购买道具 / 卡牌 |
| 「开始试炼」/ 右上 `×` | 弹出双倍注对话框，选择后进入发射 |
| 长按 ⑦ 装备拖到立柱 | 反射器 / 粘性器生效 |
| 长按 ⑦ 卡牌拖到 ③ 弹珠灯 | 该弹珠获得卡牌效果（灯变红 + 卡名） |
| 短按 ⑦ 待使用道具 | 查看卡牌详情 |
| 长按 ⑧ 弹珠拖到 ③ 灯 / 选 3 颗合成 | 替换弹珠 / 合成进阶弹珠 |
| 结算 / 返回 / ESC / 安卓返回键 | 重试本关、回标题 |

---

## 项目结构

```
project.godot               # Godot 工程配置（主场景、Autoload、分辨率、输入）
export_presets.cfg          # 导出预设：Android / Windows / Web（多线程）/ WebPreview（单线程）
icon.png / icon.svg         # 应用图标

scripts/
  autoload/
    game_state.gd           # 全局状态：弹珠槽 / 卡牌 / 随机框 / 行囊 / 双倍注 / 引导 / 存档
    audio.gd                # BGM 与音效管理器
  core/
    fate_config.gd          # 布局常量、5 种立柱、随机框池、卡牌、目标分、文案
  gameplay/                 # 弹珠、台面、立柱、发射器、守命者、结算、像素绘制(px.gd)
  corridor/                 # 像素走廊、虚拟摇杆、玩家、行囊入口
  ui/                       # 像素主题、主菜单、HUD、准备阶段、行囊面板、引导、结算

scenes/
  main_menu.tscn  corridor.tscn  game.tscn  tutorial_hall.tscn  splash.tscn
  ui/  hud / prep / meta_panel / character_panel / tutorial / result

assets/
  art/                      # 像素美术（立柱、弹珠、道具、角色、引导小手）
  audio/
    bgm/demo.mp3            # 主 BGM（菜单 / 走廊 / 关卡共用）
    sfx/                    # 16 个音效（WAV）
  fonts/                    # 中文标题体（楷体）与正文体（黑体），已预加载 CJK 字形
  ui/                       # UI 贴图

tools/
  check_glyphs.gd           # 字体缺字检查：扫描源码字符，报出字体没有的字形
  extract_android_templates.py  # 只下载 Godot 导出模板的 Android 部分（省 780MB）
  gen_art.py                # 像素美术生成脚本
  gen_audio.py              # chiptune 音频生成脚本
  gen_icon.py               # 图标生成脚本
  gen_itch_cover.gd         # 从游戏截图裁切 itch 封面
  build_apk.ps1             # 一键构建 APK（release / debug）

docs/
  DESIGN.md                 # 设计文档（世界观、玩法、数值、v1.13 SHIFT 机制）
  CONTRACT*.md              # 各版本开发契约（需求 → 实现的对应关系）
  ITCH_PAGE.md              # itch.io 页面文案、标签、上传清单、提交前检查
  screenshots_v113/         # 当前版本实机截图（4 张）
  itch_cover_630.png        # itch.io 封面（630×500）
  itch_cover_final.png      # 同一封面 @2x（1260×1000）

build/                      # 构建产物（已 gitignore，不入库）
  RELEASE_EXPORT.md         # Android 导出环境与踩坑记录
```

---

## 文档

| 文件 | 内容 |
| --- | --- |
| [`docs/DESIGN.md`](docs/DESIGN.md) | 世界观、核心玩法、关卡数值、肉鸽元素设计 |
| [`docs/CONTRACT.md`](docs/CONTRACT.md) ~ [`CONTRACT_V9.md`](docs/CONTRACT_V9.md) | 各版本开发契约（需求 → 实现的对应关系） |
| [`docs/ITCH_PAGE.md`](docs/ITCH_PAGE.md) | itch.io 页面文案、封面与截图清单、提交前检查 |
| [`build/RELEASE_EXPORT.md`](build/RELEASE_EXPORT.md) | Android 导出与签名流程 |
| [`docs/screenshots_v113/`](docs/screenshots_v113/) | v1.13 实机截图（主菜单 / 台面 / 发射 / 重力反转） |
| [`docs/itch_cover_630.png`](docs/itch_cover_630.png) | itch.io 封面图（630×500） |
| [`tools/check_glyphs.gd`](tools/check_glyphs.gd) | 字体缺字检查脚本（改文案后必跑） |

> 仓库只保留当前版本（v1.13）的截图与封面。历史版本（v1.0 ~ v1.12）的截图与验收记录已在 2026-11-30 清理，需要时可在 GitHub 提交历史里找回。

---

## 已知简化

- 像素风使用现有中文字体（暂无合适的像素 CJK 字体），仅贴图与面板做了像素化。
- 轨迹预判是近似抛物线，不含立柱与守命者的碰撞，仅作瞄准参考。
- 绿柱连线用线段碰撞实现反弹；走廊没有战斗与跳跃，只做移动与进门。
- APK 为 **debug 签名**（试玩分发用），正式上架需要自己的 keystore。

---

## 许可

本项目暂未声明开源许可。如需转载或复用，请先联系作者。
