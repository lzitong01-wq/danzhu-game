# ！？珠珠？！ · 命运回廊 · 弹珠试炼

[![Play on itch.io](https://img.shields.io/badge/Play%20on-itch.io-fa5c5c?logo=itch.io&logoColor=white)](https://lzitong01-wq.itch.io/zhuzhu-fate)
[![Game Off 2026](https://img.shields.io/badge/Game%20Off-2026%20%C2%B7%20SHIFT-6f42c1)](https://itch.io/jam/game-off-2026)
[![Godot](https://img.shields.io/badge/Godot-4.6.3-478cbf?logo=godot-engine&logoColor=white)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Android%20%7C%20Web-3ddc84)](#)
[![Version](https://img.shields.io/badge/version-1.13.0-orange)](CHANGELOG.md)

> **GitHub Game Off 2026 参赛作品**，主题 **SHIFT**。
>
> **横屏像素风弹珠肉鸽**（Pachinko × Roguelike）。Windows / Android / 网页三端可玩。
> 把命运琉璃珠射进弹珠台，看它撞在哪里、落进哪个洞——那就是你的命。
> 而这一次，你可以**按 SHIFT 反转重力**，让同一颗弹珠改从上方的槽位离开。

![游戏截图](docs/screenshots_v113/v113_02_board_shift_button.png)

> **版本说明**：源码、Windows 版、APK、Web 包**均为 v1.13.0**，四者一致。下载见下方「安装试玩」。

---

## 这是什么

每个人出生时都有一颗**命运琉璃珠**，代表一生的命运。当琉璃珠出现裂痕，持有者会被拉入**命运回廊**——一座超脱现世、无限堆叠的巨型弹珠神殿。

回廊里，巨大的弹珠台就是命运本身：**立柱是相遇与磨砺，槽位是结果，虚空大坑是彻底的失败**。守命者会在台上巡游，撞偏你的弹珠，不让你改变命运。

你要做的，是在有限的弹珠里打出足够的分，一关一关走完回廊。

---

## 为什么是 SHIFT

这次主题给了很多方向（换挡、换视角、换维度、换班……），我们选了最直接的一种：
**让玩家亲手改写重力的方向**。

### 机制层面

弹珠台是**上下贯通**的——顶部和底部各有一排 6 个槽位，**同列的上下两格共用同一份倍率**。

- 重力向下时，弹珠落进底槽
- 按一下 SHIFT，重力翻过来，**同一颗正在飞的弹珠立刻改为上浮**，最后落进顶槽

所以 SHIFT 不是「换个方向重来」，而是**同一颗球、同一次飞行里，你可以中途改主意**。
球飞到一半按下去，它会当场掉头。

### 设计层面：只改方向，不改数值

这是我们在整个 v1.13 里守得最死的一条线：

> **所有得分规则、槽位倍率、立柱效果、道具与合成概率，一个数字都没动。**

SHIFT 改变的是**路线**，不是**收益**。它逼你做的判断是：

- 这颗球现在撞到了哪些柱子？上面的路径会不会更好？
- 顶槽和底槽同倍率，但**通往它们的立柱阵完全不同**——哪边能吃到更多黄柱加成？
- 球速快的时候按，还是快落槽的时候按？

换句话说，SHIFT 把「一次发射」变成了**一次需要实时决策的过程**，而不是「按力度 → 看结果」。

### 操作层面

`Shift` 键就是游戏里那个键。键盘玩家按 Shift，手机玩家点台面右侧的 SHIFT 按钮。
两个入口，同一个动作。

---

## 玩法

```
主菜单「开始试炼」
  → 2D 像素走廊：左右移动，走到门边进房间（PC 用 A/D + F，手机用摇杆 + 交互键）
  → 【准备阶段】上半屏购物、下半屏看牌组
      点「开始试炼」→ 弹出「命运双倍注？」（双倍押注 / 稳妥开局）
  → 【正式游玩】按住左侧弹簧蓄力（力度来回摆动 + 虚线轨迹预判）→ 松手向右发射
      → 弹珠水平飞入 8×7 立柱阵 → 随时按 SHIFT 反转重力改变去向上/下槽
      → 落入槽位结算（倍率 × 立柱加成 × 双倍注）
  → 达标立即过关（+7 金币，剩余弹珠入库）→ 回走廊，下一扇门解锁
  → 10 间回廊全通：胜利结算；5 颗弹珠用完未达标：失败结算
  → 一局结束：部分弹珠/卡牌进入「行囊」（跨局公共变量），可勾选带入下一局
```

### 核心机制

| 机制 | 说明 |
| --- | --- |
| **重力反转（SHIFT）** | 台面左侧中央发射，纯水平向右弹出；按 SHIFT 反转重力，弹珠改为上浮。**只改方向，不改任何得分规则** |
| **上下对称槽位** | 顶部与底部各 6 格，同列共用一份随机倍率；从上进还是从下进，撞到的立柱完全不同 |
| **错落立柱** | **8 列 × 7 行 = 56 根**，每行按确定性种子横向错开，最右列 7 行严格不竖直对齐 |
| **五种立柱** | 普通（仅反弹）/ 黄色（每撞一次本球基础分 +1）/ 绿色（相邻绿柱间有真实碰撞连线，撞线再反弹）/ 黑色（每撞一次最终得分 −1）/ 白色（每撞按概率产出命核碎片） |
| **随机槽位** | 每局从权重池抽 6 个倍率（0 / 1 / 1.5 / 2 / 3 / 5）与奖励（无 / 命核 +2 / 再射一球） |
| **装备（6 种）** | 命运偏转器 / 命链粘性勾 / 歧路回廊帖 / 归命拾珠囊 / 命运纺锤钉 / 穿命透障凿 —— 拖到立柱生效，价格 5~12 金 |
| **卡牌（4 种）** | 破名蓄力卡（力度 +30%）/ 万象分裂卡（撞首柱分裂 3 颗）/ 因果质量卡（低反弹 + 免疫粘性）/ 微尘缩小卡（体积 ×0.8、速度 ×1.2）—— 拖到弹珠灯生效 |
| **即时道具（2 种）** | 命运的赠与（+1 命运琉璃珠）/ 命运的奖赏（+1 命核琉璃珠）—— 购买即生效 |
| **弹珠（3 阶）** | 命运珠 5 分 / 命核珠 10 分 / 命源珠 20 分；3 颗同阶合成高一阶（成功率 90% / 60%，每关最多 2 次） |
| **双倍注** | 买完道具点「开始试炼」时选择：得分 ×2、金币 ×2、黑柱惩罚 ×2、失败碎片减半 |
| **局外行囊** | 一局结束时**全部**弹珠与卡牌进行囊；每关开始前最多勾选 **5 珠 + 2 卡** 带入 |

### 十间回廊

| # | 名称 | 目标分 | 关卡 buff |
| --- | --- | --- | --- |
| 1 | 微光之径 | 70 | 弹珠基础分 +1 |
| 2 | 回风之廊 | 78 | 弹珠弹射速度 +10% |
| 3 | 因果回响 | 86 | 撞柱后 30% 概率随机改向 |
| 4 | 命核共鸣 | 94 | 撞白柱额外 +1 命核碎片 |
| 5 | 裂隙侵蚀 | 102 | 弹珠撞绿柱/连线 3 次后自毁，绿柱权重 +20 |
| 6 | 守命低语 | 110 | 价格 ≥7 的道具刷新权重 +130 |
| 7 | 命运重压 | 120 | 弹珠重力 +15% |
| 8 | 万流归宗 | 130 | 命核 ≥50 触发 10 秒破命：弹珠不灭、得分翻倍 |
| 9 | 倒戈止逆 | 142 | 最终得分 −30% |
| 10 | 命源再现 | 160 | 删除所有普通与负面立柱（需命源琉璃珠解锁） |

初始金币 9，每关发 5 枚弹珠（含槽位奖励的「再射一球」，单关最多发射 7 次），过关奖励 7 金币。每关开始随机抽一张**命运事件**，会改变本关规则（+球 / +金币 / 黄柱加成 / 目标分变化 / 额外碎片）。

存档（最高分、累计命运碎片、游玩局数、局外行囊）写入 `user://fate_save.json`。

### 设计亮点

- **SHIFT 是决策而非作弊**：上下槽位共用倍率，但立柱阵不同，所以「往上还是往下」是一次真实的路线权衡
- **物理不确定性被保留**：实测得分与力度**非单调**（0.2 力度 40 分，0.5 力度 30 分），没有为了「手感顺滑」去掰直它——弹珠台的乐趣本来就在「看它撞哪」
- **一局之内有两层随机**：槽位每局重抽 + 每关抽命运事件，保证重复游玩不重复
- **跨局成长**：行囊把上一局的弹珠和卡牌带进下一局，失败也不是白费

---

## 技术栈

| 项 | 值 |
| --- | --- |
| 引擎 | Godot **4.6.3** stable（Mobile 渲染器，Windows 端走 Vulkan） |
| 分辨率 | 1280×720，`canvas_items / keep` 自适应全面屏，锁定横屏 |
| 美术 | 像素风：低分辨率逐像素绘制 → NEAREST 放大；UI 面板方角硬边框、无阴影 |
| 音频 | 1 首主 BGM（`demo.mp3`，菜单/走廊/关卡共用）+ 2 首胜负短曲（OGG）+ 16 个音效（WAV） |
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

Web 导出需要 Godot 4.6.3 的导出模板。产物解压后约 64 MB（9 个文件，其中 `index.wasm` 37 MB、`index.pck` 26 MB），压缩成 ZIP 约 25 MB，远低于 itch.io 的 500 MB / 1000 文件限制。

> **itch.io 注意**：上传 ZIP 后，在 Embed options 里勾选 **SharedArrayBuffer support**，否则 Godot 4 的 Web 版无法启动。

### 构建 Windows

```bash
godot --headless --path . --export-release "Windows" build/windows/zhuzhu-fate.exe
```

产物是单文件 exe（pck 已内嵌），双击即玩。详细环境要求见 [`build/RELEASE_EXPORT.md`](build/RELEASE_EXPORT.md) 第 6 章。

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

**在线试玩**：[itch.io 项目页](https://lzitong01-wq.itch.io/zhuzhu-fate)（浏览器直接玩，无需下载）

**下载地址**：[最新 Release](https://github.com/lzitong01-wq/danzhu-game/releases/latest)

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

三个平台的包（Windows ZIP / APK / Web ZIP）都作为 Release 附件发布，不在仓库内——构建产物入库会让仓库永久膨胀，且每次重新导出都会产生新的二进制差异。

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
| 长按 ⑦ 装备拖到立柱 | 该装备效果生效（偏转器 / 粘性勾 / 传送帖 / 拾珠囊 / 纺锤钉 / 透障凿） |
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
- **Android 只打包了 arm64-v8a**，32 位设备与 x86 模拟器装不上。
- **Windows 只打包了 x86_64**，ARM 版 Windows 需要单独导出。
- APK 用**自签 release keystore** 签名（v2 + v3 通过），不是 Google Play 认可的正式分发密钥。
- Web 版是 Godot 4 多线程构建，**必须**有 COOP/COEP 响应头（itch.io 的 Embed options 里勾 SharedArrayBuffer）。

---

## 许可

本项目以 **MIT License** 开源，详见 [LICENSE](LICENSE)。

作为 GitHub Game Off 2026 参赛作品，欢迎 fork、学习、二次创作；
如果用了本项目的代码或美术，保留版权声明即可。

---

## 制作团队

李子桐 · 陈思涵 · 子期 · 金思源 · 白休思 · 凝屿

> 这是一个六人团队作品。完整的协作记录见 Git 提交历史与 `docs/CONTRACT*.md`（每版需求 → 实现的对应关系）。
