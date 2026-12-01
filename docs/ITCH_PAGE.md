# itch.io 页面文案（Game Off 2026 提交用）

> 直接把下面的内容复制到 itch.io 的对应字段即可。
> 封面图：`docs/itch_cover_630.png`（630×500）
> 截图：`docs/screenshots_v113/` 下 4 张（1280×720）

---

## Title

```
！？珠珠？！ · Fate Corridor
```

> 中文标题 + 英文副名，两边社区都能读。
> 如果 itch 对全角符号有兼容问题，退而用：`!? 珠珠 ?! · Fate Corridor`

---

## Short description / tagline（一句话，约 120 字符）

**英文（建议用这个，Game Off 是英文社区）**

```
A pixel pachinko roguelike. Fire your fate marble, then hit SHIFT mid-flight to flip gravity — let it rise, or let it fall.
```

**中文备选**

```
像素弹珠肉鸽。把命运琉璃珠射进弹珠台，再按 SHIFT 反转重力——让它上浮，或者坠落。
```

---

## Classification

- **Kind of project**: Game
- **Made with**: Godot
- **Genre**: `Action`（itch 的 Genre 是单选，没有 Roguelike；Roguelike 放在 Tags 里）
- **Tags**: `pixel-art`, `pachinko`, `roguelike`, `godot`, `gravity`, `shift`, `game-off-2026`, `singleplayer`, `html5`
- **Platforms**: Windows, Android, HTML5 (play in browser)
- **Input**: Keyboard, Mouse, Touchscreen
- **Player count**: Single player
- **Status**: Released
- **Pricing**: No payments（jam 要求免费）
- **Accessibility**: 无（如需要可留空）

---

## Description（正文，支持 Markdown）

> 下面两版都带 itch 的 Markdown 格式。**英文版建议放前面**（Game Off 是英文社区），
> 中文版放后面。横幅图用 GitHub raw 外链，已在仓库里。

### English version（建议放前面）

```markdown
![!? zhuzhu ?!](https://raw.githubusercontent.com/lzitong01-wq/danzhu-game/main/docs/itch_banner.png)

**One marble. Two fates.**

Fire your fate marble into the pachinko board and watch where it lands — that's your destiny.

But this time you can press **SHIFT** mid-flight, flip gravity, and send the same marble out through the top slot instead.

Same multiplier, different path. **Your call.**

---

## What is this

A **pixel-art pachinko roguelike**.

You travel through **10 chambers of the Fate Corridor**. Each has a board, a score target, and a randomly rolled rule.
Clear the target to move on. Run out of marbles and the run ends.

Failure isn't wasted — the marbles and cards you collected go into a carry-over bag for the next run.

## Why SHIFT is interesting

Most "flip gravity" mechanics mean starting over in a new direction. Not here.

The board is **open top and bottom**: two rows of 6 slots, and **the top and bottom slot in the same column share the same multiplier**.

- Gravity down → the marble drops into the bottom row
- Press SHIFT → **the marble currently in flight immediately reverses** and rises into the top row

So SHIFT isn't a cheat button. It's a **timing decision**:
Which pegs has it hit? Would the upward path hit more gold pegs? Press now, or wait until it's about to drop?

> Every scoring rule, slot multiplier, peg effect, and item probability is **untouched**.
> SHIFT changes direction, not payout.

## How to play

- **10 chambers**, targets from 70 to 160
- **5 marbles per chamber** (slot rewards can push you to 7 shots)
- **5 peg types**: normal / gold (+1 base score per hit) / jade (links between adjacent jade pegs) / black (−1 per hit) / white (drops cores)
- **Fate Shop** before each chamber: 6 equipment, 4 cards, 2 instant items
- **Double Down**: double score, but double black-peg penalty and half shards on failure
- **Carry bag**: bring marbles and cards into the next run

## Controls

| | Keyboard / Web | Mobile |
| --- | --- | --- |
| Move | `A` `D` / `←` `→` | left stick |
| Interact | `F` | Interact button |
| Launch | hold the left spring, release | hold the spring |
| **Flip gravity** | `Shift` / right SHIFT button | right SHIFT button |
| Pause | `II` top-left | `II` top-left |

Input mode is detected automatically — no stick shown if you use keyboard/mouse.

## About this jam

Built from scratch for **GitHub Game Off 2026** (theme: SHIFT), iterated throughout November.

Godot 4.6.3 / GDScript. All pixel art, chiptune SFX, and UI are procedurally generated or hand-drawn — no third-party asset packs.

[Source code](https://github.com/lzitong01-wq/danzhu-game)

## Known limitations

- Web build is ~25 MB, first load takes a dozen seconds
- Landscape recommended on mobile
- Save data lives in browser localStorage, not synced across devices
```

### 中文版（放后面）

```markdown
![！？珠珠？！](https://raw.githubusercontent.com/lzitong01-wq/danzhu-game/main/docs/itch_banner.png)

**一颗弹珠，两种命运。**

把命运琉璃珠射进弹珠台，看它撞在哪里、落进哪个洞——那就是你的命。

但这一次，你可以在球飞到一半时按下 **SHIFT**，让重力翻过来。
同一颗球，当场掉头，从顶部的槽位离开。

上下同列共用同一份倍率，可通往它们的立柱阵完全不同。
**走哪条路，你自己选。**

---

## 这是什么

一个**像素风弹珠肉鸽**（Pachinko × Roguelike）。

你会走完 **10 间命运回廊**。每一间有一张弹珠台、一个目标分、一条随机生成的命运法则。
达标才能进下一间，5 颗弹珠用完还没达标，这一局就结束了。

失败不是白费——攒下的弹珠和卡牌会进行囊，带进下一局。

## 为什么 SHIFT 有意思

大部分「反转重力」是换一个方向重来。这里不是。

弹珠台**上下贯通**：顶部和底部各有一排 6 个槽位，**同列的上下两格共用同一份倍率**。

- 重力向下 → 弹珠落底槽
- 按一下 SHIFT → **正在飞的那颗球立刻改往上浮**，最后落顶槽

所以 SHIFT 不是作弊键，是一个**需要判断时机的方向选择**：
球现在撞了哪些柱子？往上走会不会吃到更多黄柱加成？快落槽时按，还是刚出发就按？

> 所有得分规则、槽位倍率、立柱效果、道具概率，**一个数字都没改**。
> SHIFT 只改方向，不改收益。

## 玩法

- **10 间回廊**，目标分从 70 递增到 160
- 每关 **5 颗弹珠**（槽位奖励的「再射一球」最多加到 7 次发射）
- **5 种立柱**：普通 / 黄色（撞一次基础分 +1）/ 绿色（相邻绿柱间有碰撞连线）/ 黑色（撞一次扣 1 分）/ 白色（产出命核碎片）
- **命运商店**：每关前买道具，6 种装备 + 4 种卡牌 + 2 种即时道具
- **双倍注**：得分翻倍，但黑柱惩罚也翻倍、失败碎片减半
- **局外行囊**：把弹珠和卡牌带进下一局

## 操作

| | 电脑 / 网页 | 手机 |
| --- | --- | --- |
| 移动 | `A` `D` 或 `←` `→` | 左下摇杆 |
| 交互 | `F` | 「交互」按钮 |
| 发射 | 按住左侧弹簧，松手 | 按住弹簧 |
| **反转重力** | `Shift` 键 / 右侧 SHIFT 按钮 | 右侧 SHIFT 按钮 |
| 暂停 | 左上 `II` | 左上 `II` |

游戏自动识别输入方式，用键鼠就不会显示摇杆。

## 关于这次参赛

为 **GitHub Game Off 2026**（主题 SHIFT）从零制作，整个 11 月都在迭代。

Godot 4.6.3 / GDScript。像素美术、chiptune 音效、UI 全部程序化生成或手绘，没有用第三方素材包。

[源码](https://github.com/lzitong01-wq/danzhu-game)

## 已知限制

- Web 版首次加载约 25 MB，等十几秒
- 手机建议横屏
- 存档在浏览器 localStorage，换设备不同步
```

## Credits

```
制作团队（6 人）
李子桐 · 陈思涵 · 子期 · 金思源 · 白休思 · 凝屿

引擎：Godot 4.6.3
```

> itch 页面的 **Credits** 字段直接粘上面这段。

---

## 上传清单

| 项目 | 文件 | 说明 |
| --- | --- | --- |
| 封面图 | `docs/itch_cover_630.png` | 630×500 |
| 截图 1 | `docs/screenshots_v113/v113_01_main_menu.png` | 主菜单 |
| 截图 2 | `docs/screenshots_v113/v113_02_board_shift_button.png` | 弹珠台 + SHIFT 按钮 |
| 截图 3 | `docs/screenshots_v113/v113_03_ball_in_flight.png` | 弹珠飞行中 |
| 截图 4 | `docs/screenshots_v113/v113_04_gravity_up.png` | 重力反转上浮 |
| 可玩包（网页） | `build/zhuzhu-fate-web.zip` | 上传时勾选 **This file will be played in the browser** |
| 可玩包（安卓） | `build/zhuzhu-fate.apk` | 同一页面的 Downloads 区上传，标为 Android |
| 可玩包（Windows） | `build/zhuzhu-fate-windows.zip` | 标为 Windows，解压后双击 exe |
| Embed 设置 | — | **必须勾选 `SharedArrayBuffer support`**（Godot 4 多线程版依赖） |

---

## 提交前检查

- [x] 仓库已设为 Public
- [x] Release `v1.13.0` 里 APK 与 Web 包都可下载（旧版本 v1.12 / v1.3 已删除）
- [x] `build/zhuzhu-fate-web.zip` 是最新导出（`index.html` 在压缩包根目录，9 个条目）
- [x] APK 已用 release keystore 签名（v2 + v3 通过）
- [ ] itch 页面勾选 **SharedArrayBuffer support**
- [ ] 页面里注明「为 Game Off 2026 制作」
- [ ] 标签含 `game-off-2026`
- [ ] 提交后把 itch 页面链接补回 README 顶部

---

## itch.io 上传步骤（实际操作顺序）

1. 登录 itch.io → **Create new project**
2. **Kind of project** 选 `Game`；**Pricing** 选 `No payments`
3. 填 Title / Short description（见上文）
4. **Uploads** 区：
   - 上传 `build/zhuzhu-fate-web.zip`
   - 勾选 **This file will be played in the browser**
   - 上传 `build/zhuzhu-fate.apk`，平台标为 `Android`
   - 上传 `build/zhuzhu-fate-windows.zip`，平台标为 `Windows`
5. **Embed options** 里勾选 **SharedArrayBuffer support**（不勾 Godot 4 起不来）
6. **Cover image** 上传 `docs/itch_cover_630.png`
7. **Screenshots** 依次上传 4 张（顺序：主菜单 → 台面 → 发射 → 重力反转）
8. **Genre / Tags** 按上文填
9. **Description** 粘贴上文的 Markdown
10. **Visibility** 先设 `Draft` 自查，确认能玩后改为 `Public`
11. 回到 jam 页面点 **Submit your project**，选择这个项目
