# CONTRACT v1.9（v1.9 迭代：存档回退 / 行囊选择 / 绿线稳定 / 7 发上限 / 弧线发射 / 道具修复）

> 本轮用户 9 条：
> 1) 存读档只回退关卡，未回退弹珠/道具/货币；2) 关卡剩余弹珠与未用道具应进背包由玩家选择带入下一关，而不是弹珠全进弹药库、道具被清空；
> 3) 绿色立柱连线不稳定；4) 每关最多发射 7 次未落实，归命拾珠囊几乎无限增加；5) 商店点「携带弹珠」未跳转背包界面；
> 6) 发射区上方应为圆弧而不是斜线（平抛，让初始撞击点更多可能）；7) 第九关失败时若行囊有命源琉璃珠则进入第十关，否则失败结算；
> 8) 胜利货币应固定 5 枚，不是随机/关卡加成；9) 命链粘性勾要完全黏住（无法动弹，进入下一轮发射）；归命拾珠囊应回收进弹珠库而不是继续可发射。

## 1. Lead 已完成（GameState / FateConfig v1.9）

```gdscript
# 行囊选择模型（每关进入准备阶段时消费玩家选择）
GameState.selected_balls_normal/advanced/high   # 最多 3 颗
GameState.selected_cards                        # 最多 2 个
GameState.prepare_level(lv)                     # 从行囊消费选择→library/pending；③存档恢复购买
GameState.finish_level(true)                    # 固定 +5 命核碎片；剩余弹珠+未用道具+弹药库全部进行囊
# 7 发硬上限
GameState.level_shots_fired:int
GameState.take_next_ball()                      # >=7 次返回空
FateConfig.MAX_SHOTS_PER_LEVEL=7
# 存档快照（含道具/货币/弹珠库/已购）
checkpoint_pending / checkpoint_bought / checkpoint_coins / checkpoint_lib_*
load_save()                                     # ②/③ 读档恢复完整快照
# 第九关失败→第十关
GameState.fail_room() 返回 {"advance_to_hidden": true, "level":10}（拥有命源时）
# 归命拾珠囊：新增 API（由 gameplay 使用）
GameState.recover_ball_to_library(type:int, extra_chance:bool) -> bool
```
> 注意：`finish_level` 已把球/道具放进**局外行囊**（meta_balls_* / meta_cards），不再自动进下一关弹药库；下一关由玩家在个人信息面板选 3 珠/2 道具，`prepare_level` 消费。

## 2. gameplay-dev（task-24）

1. **发射区圆弧 + 平抛**（用户点名）：把 `board.gd` 顶部 45° 斜导流板换成**圆弧导流**（用多段 SegmentShape2D 或圆柱/弧形碰撞近似，半径覆盖右上角），并修改 `game.gd` 发射初速度：不再是纯竖直向上，而是**接近水平（向左）+ 轻微上抛**，靠重力形成平抛弧线进入立柱区；调整后首撞点应分散（不再总是右上角第一颗柱）。
2. **绿线稳定实现**：绿色连线必须每关稳定出现且能碰撞。生成时先保证 2~3 组（2~4 颗横/竖成行/列），若绿柱不足则把相邻普通柱改为绿柱补齐；碰撞体不要用 0 厚度 SegmentShape2D（球会穿透），改为**沿连线的矩形/胶囊碰撞（厚度≥8px）**；绘制与碰撞一致；每柱≤2 条。
3. **7 发上限**：`take_next_ball` 已有硬上限；game 在发射后、结算前确保 `level_shots_fired` 只由 GameState 增加；HUD 显示 `已发射 X/7`；`level_shots_fired>=7` 时 launcher 锁定不再允许发射；槽位再射一球+2 与归命拾珠囊均不得突破。
4. **命链粘性勾**（用户点名）：撞击后弹珠**完全静止**（freeze、速度 0、不再自动释放），该球视为本轮结束，**立刻/短暂后允许下一颗发射**；不要把球弹开；如保留视觉，可让球冻结在柱上 0.6s 后从场上移除。
5. **归命拾珠囊**（用户点名）：撞击后球**收回弹珠库**（`GameState.recover_ball_to_library(type, true)`，60% 额外同型），不要 `grant_extra_ball` 加回发射序列；本球立即结束、不再可发射；每关发射次数仍受 7 次限制。
6. **第九关失败逻辑**：`_show_result` 失败前先看 `GameState.fail_room()` 返回；若 `advance_to_hidden==true` → 不显示失败结算，直接 `GameState.prepare_level(10)` + 进入第 10 关商店/关卡（`level` 已变 10）；否则正常失败结算。
7. **胜利货币固定 5**：GameState 已固定；game 不要再额外加币/随机奖励；白柱/随机框币除外。
8. **存档回退**：进入关卡准备完成后 `mark_checkpoint(LEVEL, GameState.get_pending_items())`；中途切后台/退出保存但读档会恢复③快照（货币/弹珠库/待用道具/已购）；不要清空 `checkpoint_purchases`。确保失败重试/关卡中途退出后，球、道具、货币都回到关卡开始状态。
9. 保留 v1.7/v1.8 的触屏交互、P1 对话、隐藏第10关未解锁不外显逻辑。

## 3. ui-dev（task-25）

1. **商店「携带弹珠」点击跳转**（用户点名）：检查 `prep.gd` 的 `_on_open_balls_pressed` → `character_panel.open_to_tab(1)` 为什么在真机上无反应（可能面板被父 Control 裁剪/z 顺序/`visible`；或 Button 被覆盖）。修复为必然打开个人信息面板并定位弹珠页；「携带道具」同样验证。
2. **行囊选择 UI**：新模型下关卡结束剩余弹珠/道具已进 `meta` 行囊；个人信息面板要能选最多 3 颗弹珠（三种）与 2 个道具带入下一关；PREP 显示「携带弹珠/携带道具」当前选择数量与图标（已选/上限），并在进入关卡后清空选择（GameState 消费）。
3. **结算显示**：胜利固定「命核碎片 +5」；失败/胜利/角色面板进度沿用 `level_display()`；若失败是第九关且拥有命源会直接进入第10关（不显示失败结算），UI 不需特殊处理。
4. **HUD**：显示本关已发射次数 `X / 7`（可与「可用弹珠」并排），`level_shots_fired>=7` 时提示本关发射次数用尽。
5. 保留 P2 三行布局、限购、详情弹窗、隐藏关文案。

## 4. 验收

- `_syntax_check` failed=0；flow/v14/v16 回归。
- 窗口截图：弧线发射首撞分散、绿线稳定且碰撞、7/7 上限、粘性勾完全停住并轮到下一球、回收囊进库、商店携带弹珠打开面板、第九关有命源→第10关/无命源→失败、结算 +5。
- 存档回退：商店购买后退出→货币/道具回滚；关卡中途退出→球/道具/货币回到关卡开始。
- APK 重建。
