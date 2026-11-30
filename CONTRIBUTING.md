# 参与贡献

这是一个为 **GitHub Game Off 2026** 制作的参赛作品，目前由个人维护。

## 报告问题

开 [Issue](https://github.com/lzitong01-wq/danzhu-game/issues) 时请带上：

- 平台（Windows / Android / 浏览器 + 浏览器名与版本）
- 复现步骤（哪一关、点了什么、期望什么、实际什么）
- 截图或录屏（涉及画面问题必备）
- 如果是 Web 版，按 `F12` 把 Console 报错一并贴出来

## 提交改动

1. Fork 并从 `main` 开分支
2. 一个 PR 只做一件事，改动尽量集中
3. 提交前请自测：

```bash
# 脚本能否全部加载
godot --headless --path . --script scripts/gameplay/_syntax_check.gd

# 字体有没有缺字（改过文案必跑）
godot --headless --path . --script tools/check_glyphs.gd
```

4. PR 描述里说明：改了什么、为什么改、怎么验证的

## 代码风格

- GDScript 用 **Tab** 缩进（Godot 默认）
- 数值、文案、坐标尽量放进 `scripts/core/fate_config.gd`，不要散落在逻辑里
- 中文注释，说明「为什么」而不是「做了什么」
- 新增 UI 文字后务必跑一次 `check_glyphs.gd`——字体不含 emoji 与部分符号，缺字会渲染成空白方框

## 不接受的改动

- 引入第三方素材包（本项目的像素美术与音效全部自行生成）
- 改变核心数值平衡但没有实测数据支撑
- 大范围重构（除非先开 Issue 讨论）

## 许可

提交的代码默认按本项目 [MIT License](LICENSE) 授权。
