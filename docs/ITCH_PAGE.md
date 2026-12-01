# itch.io 页面文案（Game Off 2026 提交用）

> 直接把下面的内容复制到 itch.io 的对应字段即可。
> 封面图：`docs/itch_cover_630.png`（630×500）
> 截图：`docs/screenshots_v113/` 下 4 张（1280×720）

---

## Title

```
！？珠珠？！ · 命运回廊
```

（如 itch 不支持某些符号，用：`!? 珠珠 ?! · 命运回廊`）

---

## Short description / tagline（一句话，约 120 字符）

```
像素弹珠肉鸽。把命运琉璃珠射进弹珠台，再按 SHIFT 反转重力——让它上浮，或者坠落。
```

---

## Classification

- **Kind of project**: Game
- **Made with**: Godot
- **Genre**: Roguelike / Puzzle
- **Tags**: `pixel-art`, `pachinko`, `roguelike`, `godot`, `gravity`, `shift`, `game-off-2026`, `singleplayer`, `html5`
- **Platforms**: Windows, Android, HTML5 (play in browser)
- **Input**: Keyboard, Mouse, Touchscreen
- **Player count**: Single player
- **Status**: Released
- **Pricing**: No payments（jam 要求免费）
- **Accessibility**: 无（如需要可留空）

---

## Description（正文，支持 Markdown）

```markdown
## 主题 SHIFT 怎么用

**按 SHIFT，重力反转。**

弹珠台是上下贯通的——顶部和底部各有一排槽位。重力向下，弹珠落进底槽；按一下 SHIFT，重力翻过来，同一颗弹珠改往上浮，最后落进顶槽。

上下同列的槽位共用同一份倍率，但**你从哪边进去，决定了它撞到哪些立柱、拿到哪些加成**。所以 SHIFT 不是作弊键，是一个需要判断时机的方向选择。

> 游戏里所有得分规则、槽位倍率、立柱效果都是固定的——SHIFT 只改重力方向，不改任何数值。

---

## 玩法

把**命运琉璃珠**射进弹珠台，看它撞在哪里、落进哪个洞——那就是你的命。

- **10 间回廊**，每间有目标分，达标才能前进
- 每关发 **5 颗弹珠**（含槽位奖励的「再射一球」，单关最多发射 7 次），用完没达标就失败
- 台面上有 **5 种立柱**：普通（仅反弹）、黄色（每撞基础分 +1）、绿色（相邻绿柱间有碰撞连线）、黑色（每撞扣 1 分）、白色（产出命核碎片）
- 每关开始前在**命运商店**买道具（6 种装备 + 4 种卡牌 + 2 种即时道具），或刷新货架换一批
- **双倍注**：得分翻倍，但黑柱扣分也翻倍、失败时碎片减半
- 局外**行囊**：把攒下的弹珠和卡牌带进下一局
- 第 10 间需要**命源琉璃珠**才解锁

---

## 操作

**电脑 / 网页**

| 键 | 作用 |
| --- | --- |
| `A` `D` 或 `←` `→` | 走廊移动 |
| `F` | 交互（进房间 / 推进对话） |
| 鼠标左键 | 点按钮、拖道具 |
| 按住左侧弹簧 | 蓄力，松手发射 |
| `Shift` | **反转重力** |
| 左上 `II` | 暂停菜单 |

**手机**：左下虚拟摇杆移动，点「交互」进房，按住弹簧蓄力，点右侧 SHIFT 按钮反转重力。

游戏会自动识别输入方式——用鼠标键盘就不会显示摇杆。

---

## 关于这次参赛

这是为 **GitHub Game Off 2026**（主题 SHIFT）从零做的项目，整个 11 月都在迭代。

Godot 4.6.3 / GDScript。像素美术、chiptune 音效、UI 全部程序化生成或手绘，没有用第三方素材包。

源码：https://github.com/lzitong01-wq/danzhu-game

---

## 已知限制

- Web 版首次加载约 25MB，需要等十几秒
- 手机端建议横屏
- 存档在浏览器 localStorage，换设备不同步
```

---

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
