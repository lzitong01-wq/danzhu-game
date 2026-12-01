extends Node2D
## 《！？珠珠？！》v1.3 房间玩法主流程（game.tscn 根节点脚本）。
##
## 流程状态机：
##   PREP（准备阶段：上方商店 + 下方牌组，HUD 隐藏，结束时选择是否双倍注）
##   → PLAY（正式游玩，左侧弹簧发射 + SHIFT 反转重力）→ TRANSITION → 回走廊 / RESULT
##
## 台面/弹簧/球/守命者分别在 board.gd / launcher.gd / ball.gd / guardian.gd。
## UI（hud/prep/tutorial/result）由 ui-dev 提供，全部运行时 load() 并做接口校验，
## 缺失/不兼容时用内置兜底。双倍注与新手引导在本文件接入。

const BOARD_SCRIPT := preload("res://scripts/gameplay/board.gd")
const LAUNCHER_SCRIPT := preload("res://scripts/gameplay/launcher.gd")
const BALL_SCRIPT := preload("res://scripts/gameplay/ball.gd")
const FX_SCRIPT := preload("res://scripts/gameplay/fx.gd")
const HUD_FALLBACK := preload("res://scripts/gameplay/hud_fallback.gd")
const RESULT_FALLBACK := preload("res://scripts/gameplay/result_fallback.gd")

const HUD_SCENE_PATH := "res://scenes/ui/hud.tscn"
const PREP_SCENE_PATH := "res://scenes/ui/prep.tscn"
const TUTORIAL_SCENE_PATH := "res://scenes/ui/tutorial.tscn"
const RESULT_SCENE_PATH := "res://scenes/ui/result.tscn"
const CORRIDOR_SCENE_PATH := "res://scenes/corridor.tscn"
const MENU_SCENE_PATH := "res://scenes/main_menu.tscn"
const GAME_SCENE_PATH := "res://scenes/game.tscn"

## 流程阶段（数值与 v1.1 保持一致：0=PREP/旧SHOP，1=PLAY，2=RESULT，3=TRANSITION）
enum Phase { PREP, PLAY, RESULT, TRANSITION }

var phase: int = Phase.PREP
var board = null
var launcher = null
var hud = null
var fx = null
var camera: Camera2D = null

var _active_balls: Array = []
## v1.11：黏在立柱上的弹珠（保留在场，每次新发射触发一次立柱效果）
var _stuck_balls: Array = []
var _break_active := false
var _break_timer := 0.0
var _hud_layer: CanvasLayer = null
var _ui_layer: CanvasLayer = null
var _prep_layer: CanvasLayer = null
var _prep_root = null
var _prep_offers: Array[String] = []
var _prep_buttons: Array = []
var _prep_coins_label: Label = null
var _prep_error_label: Label = null
var _tutorial_layer: CanvasLayer = null
var _tutorial_root = null
var _overlay_root: Node = null
var _level_resolved := false
var _result_victory := false
## v1.13 SHIFT：重力反转按钮
var _shift_btn: Button = null
## v1.13：暂停按钮与暂停面板
var _pause_btn: Button = null
var _pause_panel: Control = null
## v1.13：代码创建的 UI 必须显式带字体，否则 Web 端用默认字体（不含中文）会显示方框
var _ui_font: Font = null
var _refresh_timer := 0.0

# ================= 生命周期 =================

func _ready() -> void:
	randomize()
	_ui_font = _load_ui_font()
	_setup_camera()
	fx = FX_SCRIPT.new()
	add_child(fx)
	fx.setup(camera)
	board = BOARD_SCRIPT.new()
	board.setup(fx)
	add_child(board)
	board.connect("slot_hit", Callable(self, "_on_slot_hit"))
	launcher = LAUNCHER_SCRIPT.new()
	launcher.setup(fx)
	add_child(launcher)
	launcher.connect("launch_requested", Callable(self, "_on_launch_requested"))
	launcher.set_locked(true)
	_setup_shift_button()
	_setup_pause()
	_setup_hud()
	GameState.coins_changed.connect(_on_coins_changed)
	GameState.score_changed.connect(_on_score_changed)
	GameState.balls_changed.connect(_on_balls_changed)
	GameState.items_changed.connect(_on_items_changed)
	GameState.library_changed.connect(_on_library_changed)
	# 兜底：直接启动 game.tscn（调试/重试漏 prepare）时补一次本关准备
	if GameState.ball_slots.is_empty() or GameState.slot_configs.is_empty():
		GameState.prepare_level(GameState.level)
	board.build()
	board.set_gate_closed(false)
	_enter_prep()

func _process(delta: float) -> void:
	_refresh_timer += delta
	if _refresh_timer >= 0.2:
		_refresh_timer = 0.0
		_refresh_hud()
		if phase == Phase.PREP:
			_refresh_prep_ui()
	# v1.10 单向护栏兜底：PLAY 中禁止球在右侧 gate 区域向右运动
	if phase == Phase.PLAY:
		for ball in _active_balls:
			if ball == null or not is_instance_valid(ball):
				continue
			var bpos: Vector2 = ball.global_position
			var bvel: Vector2 = ball.linear_velocity
			if bpos.x > FateConfig.GUARD_X and bpos.y < FateConfig.GUARD_Y and bvel.x > 0.0:
				bvel.x = -absf(bvel.x) * 0.85
				ball.linear_velocity = bvel
	# ⑥ 运动改变区：所有球都完全离开 gate 区（x<RAIL_LEFT-80 且 y>380）才关闸；
	# 球还在 gate 高度/右侧时保持打开，避免关闭瞬间把球弹回。
	if phase == Phase.PLAY and not bool(board.is_gate_closed()):
		var any_ball := false
		var all_clear := true
		for ball in _active_balls:
			if ball == null or not is_instance_valid(ball):
				continue
			any_ball = true
			var bx := float(ball.global_position.x)
			var by := float(ball.global_position.y)
			if bx > FateConfig.RAIL_LEFT - 80.0 or by <= 380.0:
				all_clear = false
		if any_ball and all_clear:
			board.set_gate_closed(true)
	if phase == Phase.PLAY:
		_update_break_state(delta)
		_check_level_end()

func _unhandled_input(event: InputEvent) -> void:
	_on_shift_input(event)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_goto_menu()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		# 手机切后台 / 关闭窗口：保存进行中的一局，便于续关
		GameState.save_game()

# ================= 场景骨架 =================

## 加载 UI 字体（FateBody 优先）
func _load_ui_font() -> Font:
	for p in ["res://assets/fonts/FateBody.ttf", "res://assets/fonts/FateTitle.ttf"]:
		var path := String(p)
		if ResourceLoader.exists(path):
			var f = load(path)
			if f is Font:
				return f
	return ThemeDB.fallback_font

## 生成带字体的 Theme，挂到容器上让子节点自动继承
func _make_ui_theme(size: int = 20) -> Theme:
	var th := Theme.new()
	if _ui_font != null:
		th.default_font = _ui_font
	th.default_font_size = size
	return th

func _setup_camera() -> void:
	camera = Camera2D.new()
	camera.position = FateConfig.VIEW_SIZE * 0.5
	camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	add_child(camera)
	camera.make_current()

func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)
	var instance = _instantiate_scene(HUD_SCENE_PATH)
	var compatible := instance != null \
		and instance.has_method("set_phase") \
		and instance.has_method("refresh") \
		and instance.has_signal("equip_requested")
	if compatible:
		hud = instance
	else:
		if instance != null:
			instance.free()
		hud = HUD_FALLBACK.new()
	_hud_layer.add_child(hud)
	if hud.has_signal("exit_pressed"):
		hud.connect("exit_pressed", Callable(self, "_on_exit_pressed"))
	if hud.has_signal("equip_requested"):
		hud.connect("equip_requested", Callable(self, "_on_equip_requested"))
	if hud.has_method("set_game"):
		hud.call("set_game", self)
	if hud.has_method("set_phase"):
		hud.call("set_phase", 0)

func _instantiate_scene(path: String) -> Node:
	if not ResourceLoader.exists(path):
		return null
	var packed = load(path)
	if packed == null or not (packed is PackedScene):
		return null
	return (packed as PackedScene).instantiate()

func _ensure_ui_layer() -> CanvasLayer:
	if _ui_layer == null:
		_ui_layer = CanvasLayer.new()
		_ui_layer.layer = 20
		add_child(_ui_layer)
	return _ui_layer

func _close_overlay() -> void:
	if _overlay_root != null and is_instance_valid(_overlay_root):
		_overlay_root.queue_free()
	_overlay_root = null

# ================= PREP 准备阶段 =================

func _enter_prep() -> void:
	phase = Phase.PREP
	_level_resolved = false
	_break_active = false
	_break_timer = 0.0
	_cleanup_active_balls()
	if hud != null:
		hud.visible = false
	if launcher != null:
		launcher.set_locked(true)
	if _shift_btn != null and is_instance_valid(_shift_btn):
		_shift_btn.visible = false
	if _pause_btn != null and is_instance_valid(_pause_btn):
		_pause_btn.visible = true
	Audio.play_bgm("menu")
	# v1.4：商店按权重抽取（守命低语 buff 生效）
	_prep_offers = GameState.roll_shop_offers()
	if _prep_offers.is_empty():
		_prep_offers = _roll_offers()
	_open_prep_ui()

## 房间开始时抽取 3 件商店货品
func _roll_offers() -> Array[String]:
	var pool: Array[String] = []
	for id in FateConfig.ITEMS.keys():
		pool.append(String(id))
	var offers: Array[String] = []
	while offers.size() < FateConfig.SHOP_OFFER_COUNT and not pool.is_empty():
		var idx := randi() % pool.size()
		offers.append(pool[idx])
		pool.remove_at(idx)
	return offers

func _open_prep_ui() -> void:
	_prep_layer = CanvasLayer.new()
	_prep_layer.layer = 30
	add_child(_prep_layer)
	var scene = _instantiate_scene(PREP_SCENE_PATH)
	var compatible := scene != null and scene.has_method("open_prep") and scene.has_signal("start_pressed")
	if compatible:
		_prep_root = scene
		_prep_layer.add_child(scene)
		scene.connect("start_pressed", Callable(self, "_on_prep_started"))
		scene.call("open_prep", GameState.level, _prep_offers)
	else:
		if scene != null:
			scene.free()
		_build_prep_fallback()

## prep.tscn 缺失/不兼容时的内置简版：3 件货品购买 + 开始试炼
func _build_prep_fallback() -> void:
	var panel := Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_prep_root = panel
	panel.theme = _make_ui_theme(20)
	_prep_layer.add_child(panel)
	var theme := Theme.new()
	if fx != null and fx.has_method("ui_font"):
		theme.default_font = fx.ui_font()
	theme.default_font_size = 20
	panel.theme = theme
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.06, 0.92)
	bg.size = FateConfig.VIEW_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bg)
	var title := Label.new()
	title.text = "命运回廊 · 准备阶段"
	title.position = Vector2(340.0, 24.0)
	title.size = Vector2(600.0, 44.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", FateConfig.COLOR_GOLD)
	panel.add_child(title)
	var info := Label.new()
	info.text = "%s「%s」｜目标 %d 分｜%s" % [
		GameState.level_display(), GameState.get_level_name(), GameState.get_target(), GameState.get_level_buff_text()]
	info.position = Vector2(240.0, 72.0)
	info.size = Vector2(800.0, 30.0)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 17)
	info.add_theme_color_override("font_color", FateConfig.COLOR_TEXT_DIM)
	panel.add_child(info)
	if not GameState.fate_event.is_empty():
		var fate := Label.new()
		fate.text = "命运事件 · %s：%s" % [String(GameState.fate_event.get("name", "")), String(GameState.fate_event.get("desc", ""))]
		fate.position = Vector2(240.0, 102.0)
		fate.size = Vector2(800.0, 26.0)
		fate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fate.add_theme_font_size_override("font_size", 16)
		fate.add_theme_color_override("font_color", FateConfig.COLOR_VIOLET)
		panel.add_child(fate)
	_prep_coins_label = Label.new()
	_prep_coins_label.position = Vector2(20.0, 136.0)
	_prep_coins_label.size = Vector2(300.0, 30.0)
	_prep_coins_label.add_theme_font_size_override("font_size", 20)
	_prep_coins_label.add_theme_color_override("font_color", FateConfig.COLOR_GOLD)
	panel.add_child(_prep_coins_label)
	var shop_title := Label.new()
	shop_title.text = "命运商店（点击购买，开局后不再出售）"
	shop_title.position = Vector2(340.0, 140.0)
	shop_title.size = Vector2(600.0, 28.0)
	shop_title.add_theme_font_size_override("font_size", 18)
	shop_title.add_theme_color_override("font_color", FateConfig.COLOR_TEXT_DIM)
	panel.add_child(shop_title)
	_prep_buttons.clear()
	for i in _prep_offers.size():
		panel.add_child(_make_prep_row(_prep_offers[i], i))
	_prep_error_label = Label.new()
	_prep_error_label.position = Vector2(340.0, 520.0)
	_prep_error_label.size = Vector2(600.0, 30.0)
	_prep_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prep_error_label.add_theme_font_size_override("font_size", 18)
	_prep_error_label.add_theme_color_override("font_color", FateConfig.COLOR_CRIMSON)
	_prep_error_label.modulate.a = 0.0
	panel.add_child(_prep_error_label)
	var start_safe := Button.new()
	start_safe.text = "稳妥开局"
	start_safe.position = Vector2(440.0, 570.0)
	start_safe.size = Vector2(190.0, 64.0)
	start_safe.add_theme_font_size_override("font_size", 24)
	start_safe.pressed.connect(_on_prep_started.bind(false))
	panel.add_child(start_safe)
	var start_double := Button.new()
	start_double.text = "双倍押注"
	start_double.position = Vector2(650.0, 570.0)
	start_double.size = Vector2(190.0, 64.0)
	start_double.add_theme_font_size_override("font_size", 24)
	start_double.pressed.connect(_on_prep_started.bind(true))
	panel.add_child(start_double)
	_refresh_prep_ui()

func _make_prep_row(item_id: String, index: int) -> Control:
	var data: Dictionary = FateConfig.ITEMS.get(item_id, {})
	var row := HBoxContainer.new()
	row.position = Vector2(340.0, 176.0 + float(index) * 104.0)
	row.size = Vector2(600.0, 88.0)
	row.add_theme_constant_override("separation", 10)
	var name_label := Label.new()
	name_label.text = "%s\n[%s]" % [String(data.get("name", item_id)), String(data.get("tag", ""))]
	name_label.custom_minimum_size = Vector2(120.0, 0.0)
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", FateConfig.COLOR_TEXT)
	row.add_child(name_label)
	var desc_label := Label.new()
	desc_label.text = String(data.get("desc", ""))
	desc_label.custom_minimum_size = Vector2(330.0, 0.0)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_font_size_override("font_size", 15)
	desc_label.add_theme_color_override("font_color", FateConfig.COLOR_TEXT_DIM)
	row.add_child(desc_label)
	var buy := Button.new()
	buy.custom_minimum_size = Vector2(120.0, 60.0)
	buy.add_theme_font_size_override("font_size", 17)
	buy.text = "%d 命核" % int(data.get("cost", 0))
	buy.pressed.connect(_on_prep_buy.bind(item_id))
	row.add_child(buy)
	_prep_buttons.append({"id": item_id, "button": buy})
	return row

func _on_prep_buy(item_id: String) -> void:
	if GameState.is_item_bought(item_id):
		_show_prep_error("本间商店每种道具限购 1 次")
		return
	if GameState.buy_item(item_id):
		Audio.play_sfx("buy")
		_refresh_prep_ui()
	else:
		_show_prep_error("命核碎片不足，命运拒绝了你")

func _refresh_prep_ui() -> void:
	if _prep_coins_label != null and is_instance_valid(_prep_coins_label):
		_prep_coins_label.text = "命核碎片 %d  ｜  行囊带入卡 %d" % [GameState.coins, GameState.run_loadout_cards.size()]
	for entry in _prep_buttons:
		var button = entry.get("button")
		if button == null or not is_instance_valid(button):
			continue
		var item_id := String(entry.get("id", ""))
		if GameState.is_item_bought(item_id):
			button.text = "已购买"
			button.disabled = true
		else:
			button.text = "%d 命核" % int(FateConfig.ITEMS.get(item_id, {}).get("cost", 0))
			button.disabled = not GameState.can_buy_item(item_id)

func _show_prep_error(text: String) -> void:
	if _prep_error_label == null or not is_instance_valid(_prep_error_label):
		return
	_prep_error_label.text = text
	_prep_error_label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(1.2)
	tween.tween_property(_prep_error_label, "modulate:a", 0.0, 0.5)

func _on_prep_started(double_mode: bool = false) -> void:
	if phase != Phase.PREP:
		return
	# 进入关卡前 = 存档点③（记录本关购买，失败重试/续关时恢复）
	GameState.mark_checkpoint(FateConfig.CHECKPOINT_LEVEL, GameState.get_pending_items())
	# 双倍注：先写入 GameState，再进入正式游玩
	GameState.set_double_mode(double_mode)
	phase = Phase.PLAY
	if _prep_root != null and is_instance_valid(_prep_root):
		_prep_root.queue_free()
	_prep_root = null
	_prep_buttons.clear()
	_prep_coins_label = null
	_prep_error_label = null
	if _prep_layer != null:
		_prep_layer.queue_free()
		_prep_layer = null
	if hud != null:
		hud.visible = true
		if hud.has_method("set_phase"):
			hud.call("set_phase", 1)
		if hud.has_method("set_phase_hint"):
			hud.call("set_phase_hint", _play_hint())
		if hud.has_method("refresh"):
			hud.call("refresh")
	if launcher != null:
		launcher.set_locked(false)
	if _shift_btn != null and is_instance_valid(_shift_btn):
		_shift_btn.visible = true
		_update_shift_button()
	board.set_gate_closed(false)
	Audio.play_bgm("battle")
	GameState.save_game()
	_refresh_hud()
	# 新手引导：只在第一次进入 PLAY 时显示
	if GameState.should_show_tutorial():
		_show_tutorial()

# ================= 新手引导 =================

func _show_tutorial() -> void:
	if _tutorial_layer != null:
		return
	# 引导是模态层，会拦截点击；此时暂停按钮可点但无响应，容易让人以为卡住。
	# 引导期间先隐藏，关闭后再恢复。
	if _pause_btn != null and is_instance_valid(_pause_btn):
		_pause_btn.visible = false
	_tutorial_layer = CanvasLayer.new()
	_tutorial_layer.layer = 25
	add_child(_tutorial_layer)
	var scene = _instantiate_scene(TUTORIAL_SCENE_PATH)
	var compatible := scene != null and scene.has_method("show_tutorial") and scene.has_signal("closed")
	if compatible:
		_tutorial_root = scene
		_tutorial_layer.add_child(scene)
		scene.connect("closed", Callable(self, "_on_tutorial_closed"))
		scene.call("show_tutorial")
	else:
		if scene != null:
			scene.free()
		_tutorial_root = _build_tutorial_fallback()
		_tutorial_layer.add_child(_tutorial_root)

func _build_tutorial_fallback() -> Control:
	var panel := Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.theme = _make_ui_theme(20)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.01, 0.04, 0.78)
	bg.size = FateConfig.VIEW_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bg)
	var box := ColorRect.new()
	box.position = Vector2(300.0, 180.0)
	box.size = Vector2(680.0, 360.0)
	box.color = Color(0.11, 0.08, 0.19, 0.98)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_child(box)
	var title := Label.new()
	title.text = "新手引导"
	title.position = Vector2(0.0, 18.0)
	title.size = Vector2(680.0, 40.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", FateConfig.COLOR_GOLD)
	box.add_child(title)
	var lines: Array[String] = [FateConfig.TUTORIAL_TEXT_1, FateConfig.TUTORIAL_TEXT_2, FateConfig.TUTORIAL_TEXT_3]
	for i in lines.size():
		var line := Label.new()
		line.text = "%d. %s" % [i + 1, lines[i]]
		line.position = Vector2(40.0, 90.0 + float(i) * 64.0)
		line.size = Vector2(600.0, 40.0)
		line.add_theme_font_size_override("font_size", 20)
		line.add_theme_color_override("font_color", FateConfig.COLOR_TEXT)
		box.add_child(line)
	var ok := Button.new()
	ok.text = "知道了"
	ok.position = Vector2(240.0, 288.0)
	ok.size = Vector2(200.0, 56.0)
	ok.add_theme_font_size_override("font_size", 22)
	ok.pressed.connect(_on_tutorial_closed)
	box.add_child(ok)
	return panel

func _on_tutorial_closed() -> void:
	if _tutorial_root != null and is_instance_valid(_tutorial_root):
		_tutorial_root.queue_free()
	_tutorial_root = null
	if _tutorial_layer != null:
		_tutorial_layer.queue_free()
		_tutorial_layer = null
	GameState.mark_tutorial_seen()
	# 恢复暂停按钮：只在准备/发射阶段显示，结算与菜单不显示
	if _pause_btn != null and is_instance_valid(_pause_btn):
		_pause_btn.visible = phase == Phase.PREP or phase == Phase.PLAY

# ================= 关卡 buff：万流归宗（破命） =================

## 本关命核碎片达到阈值 → 进入 break_seconds 秒破命：弹珠不灭、得分翻倍
func _update_break_state(delta: float) -> void:
	var threshold := GameState.get_break_threshold()
	if threshold <= 0:
		return
	if not _break_active:
		if GameState.level_coins_gained >= threshold:
			_break_active = true
			_break_timer = GameState.get_break_seconds()
			for ball in _active_balls:
				if ball != null and is_instance_valid(ball):
					ball.immortal = true
			Audio.play_sfx("win")
			if hud != null and hud.has_method("set_phase_hint"):
				hud.call("set_phase_hint", "万流归宗 · 破命！弹珠不灭，得分翻倍")
			if fx != null:
				fx.popup("万流归宗 · 破命", FateConfig.VIEW_SIZE * 0.5, FateConfig.COLOR_GOLD, 40)
				fx.flash(FateConfig.COLOR_GOLD, 0.30, 0.7)
	else:
		_break_timer -= delta
		if _break_timer <= 0.0:
			_break_active = false
			for ball in _active_balls:
				if ball != null and is_instance_valid(ball):
					ball.immortal = false
			if hud != null and hud.has_method("set_phase_hint"):
				hud.call("set_phase_hint", "破命结束 · 命运重归常轨")
			if fx != null:
				fx.popup("破命结束", FateConfig.VIEW_SIZE * 0.5, FateConfig.COLOR_TEXT_DIM, 26)

func is_break_active() -> bool:
	return _break_active

# ================= 装备拖拽落点 =================

func _on_equip_requested(item_id: String, screen_pos: Vector2) -> void:
	if phase != Phase.PLAY or board == null:
		return
	if not _active_balls.is_empty() or GameState.balls_left <= 0:
		_hud_error("弹珠飞行中，无法改造立柱")
		return
	var world_pos := screen_pos
	var vp := get_viewport()
	if vp != null:
		world_pos = vp.get_canvas_transform().affine_inverse() * screen_pos
	if not bool(board.equip_at(world_pos, item_id)):
		_hud_error("需要把装备拖到立柱上（距离 40px 内）")
		return
	if GameState.consume_pending_item(item_id):
		Audio.play_sfx("buy")
		if fx != null:
			fx.burst(world_pos, FateConfig.COLOR_GOLD, 10, 160.0)
		_refresh_hud()
	else:
		_hud_error("该道具已失效")

# ================= v1.13 暂停菜单 =================

## 局内暂停：继续 / 本局重新开始 / 退出到主菜单
func _setup_pause() -> void:
	var layer := CanvasLayer.new()
	# 暂停必须盖住所有界面：准备阶段在 layer 30、教程 25、UI 20、HUD 10，
	# 所以这里用 40（最顶层），否则在准备阶段点暂停会被商店 UI 遮住。
	layer.layer = 40
	# 暂停时整棵树会被冻结，UI 必须设为 ALWAYS 才能继续响应
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)

	_pause_btn = Button.new()
	_pause_btn.text = "II"
	# v1.13：放在屏幕左上角（浮在 HUD 之上，layer 16 > HUD 10）
	_pause_btn.position = Vector2(8.0, 8.0)
	_pause_btn.size = Vector2(44.0, 44.0)
	if _ui_font != null:
		_pause_btn.add_theme_font_override("font", _ui_font)
	_pause_btn.add_theme_font_size_override("font_size", 20)
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.visible = false
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.10, 0.07, 0.18, 0.92)
	btn_style.border_color = FateConfig.COLOR_GOLD
	btn_style.set_border_width_all(2)
	btn_style.set_corner_radius_all(4)
	for st in ["normal", "hover", "pressed", "focus"]:
		_pause_btn.add_theme_stylebox_override(st, btn_style)
	_pause_btn.add_theme_color_override("font_color", FateConfig.COLOR_GOLD)
	_pause_btn.pressed.connect(_toggle_pause)
	layer.add_child(_pause_btn)

	_pause_panel = Control.new()
	_pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.visible = false
	_pause_panel.theme = _make_ui_theme(20)
	layer.add_child(_pause_panel)

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.01, 0.05, 0.88)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_panel.add_child(bg)

	var box := VBoxContainer.new()
	box.position = Vector2(470.0, 120.0)
	box.size = Vector2(340.0, 470.0)
	box.add_theme_constant_override("separation", 14)
	_pause_panel.add_child(box)

	var title := Label.new()
	title.text = "暂 停"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", FateConfig.COLOR_GOLD)
	box.add_child(title)

	var tip := Label.new()
	tip.text = "%s ｜ 目标 %d 分 ｜ 当前 %d 分" % [
		GameState.level_display(), GameState.get_target(), GameState.level_score]
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 14)
	tip.add_theme_color_override("font_color", FateConfig.COLOR_TEXT_DIM)
	box.add_child(tip)

	box.add_child(_make_pause_button("继续游戏", _resume_game))
	box.add_child(_make_pause_button("本局重新开始", _restart_run))
	box.add_child(_make_pause_button("退出到主菜单", _exit_run))
	box.add_child(_make_pause_button("放弃本局", _abandon_run))

func _make_pause_button(text: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340.0, 62.0)
	b.add_theme_font_size_override("font_size", 22)
	b.focus_mode = Control.FOCUS_NONE
	# 深紫底 + 描边，让按钮在遮罩上清晰可辨
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.10, 0.24, 0.96)
	normal.border_color = FateConfig.COLOR_PANEL_EDGE
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(4)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.24, 0.17, 0.38, 0.98)
	hover.border_color = FateConfig.COLOR_GOLD
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.34, 0.25, 0.50, 1.0)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", normal)
	b.add_theme_color_override("font_color", FateConfig.COLOR_TEXT)
	b.add_theme_color_override("font_hover_color", FateConfig.COLOR_GOLD)
	b.pressed.connect(handler)
	return b

func _toggle_pause() -> void:
	var want := not _pause_panel.visible
	_pause_panel.visible = want
	get_tree().paused = want
	if want:
		Audio.play_sfx("click")

func _resume_game() -> void:
	_pause_panel.visible = false
	get_tree().paused = false

## 本局重新开始：清空进度，从第 1 间走廊重来
func _restart_run() -> void:
	get_tree().paused = false
	_pause_panel.visible = false
	GameState.start_new_run()
	var err := get_tree().change_scene_to_file(CORRIDOR_SCENE_PATH)
	if err != OK:
		get_tree().reload_current_scene()

## 退出到主菜单：保存当前进度，可从主菜单「继续未尽之命运」接上
func _exit_run() -> void:
	get_tree().paused = false
	_pause_panel.visible = false
	GameState.save_game()
	_goto_menu()

## 放弃本局：清掉「进行中」标记后回主菜单，主菜单不再出现「继续未尽之命运」
func _abandon_run() -> void:
	get_tree().paused = false
	_pause_panel.visible = false
	GameState.abandon_run()
	_goto_menu()

# ================= v1.13 SHIFT：重力反转 =================

## 切换重力方向（Shift 键 / 屏幕按钮）。只改下落方向，不改任何得分规则。
func toggle_gravity() -> void:
	if get_tree().paused:
		return
	if phase != Phase.PLAY:
		return
	GameState.gravity_dir = FateConfig.GRAVITY_UP \
		if GameState.gravity_dir > 0.0 else FateConfig.GRAVITY_DOWN
	_update_shift_button()
	Audio.play_sfx("click")
	if fx != null:
		var up := GameState.gravity_dir < 0.0
		fx.popup("重力↑ 上浮" if up else "重力↓ 下落", FateConfig.VIEW_SIZE * 0.5,
			FateConfig.COLOR_VIOLET if up else FateConfig.COLOR_JADE, 30)
		fx.flash(FateConfig.COLOR_VIOLET if up else FateConfig.COLOR_JADE, 0.12, 0.4)
	if hud != null and hud.has_method("set_phase_hint"):
		hud.call("set_phase_hint", _play_hint())

func _play_hint() -> String:
	var hint := "按住左侧弹簧蓄力，松手向右发射 · 按 SHIFT 反转重力"
	if GameState.gravity_dir < 0.0:
		hint += "\n当前：重力向上（弹珠会上浮）"
	else:
		hint += "\n当前：重力向下（弹珠会下落）"
	if GameState.double_mode:
		hint += " ｜ 双倍注：得分/命核×2，黑柱惩罚×2，失败碎片减半"
	return hint

func _update_shift_button() -> void:
	if _shift_btn == null or not is_instance_valid(_shift_btn):
		return
	var up := GameState.gravity_dir < 0.0
	_shift_btn.text = "SHIFT\n%s" % ("↑" if up else "↓")

func _setup_shift_button() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	_shift_btn = Button.new()
	_shift_btn.text = "SHIFT\n↓"
	_shift_btn.position = Vector2(1196.0, 336.0)
	_shift_btn.size = Vector2(76.0, 144.0)
	if _ui_font != null:
		_shift_btn.add_theme_font_override("font", _ui_font)
	_shift_btn.add_theme_font_size_override("font_size", 20)
	_shift_btn.focus_mode = Control.FOCUS_NONE
	_shift_btn.visible = false
	# 半透明像素风底：深紫底 + 紫色描边，避免按钮在台面背景上看不见
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		match state:
			"hover":
				sb.bg_color = Color(0.16, 0.11, 0.26, 0.96)
			"pressed":
				sb.bg_color = Color(0.30, 0.22, 0.48, 0.98)
			_:
				sb.bg_color = Color(0.10, 0.07, 0.18, 0.92)
		sb.border_color = FateConfig.COLOR_VIOLET
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		_shift_btn.add_theme_stylebox_override(state, sb)
	_shift_btn.add_theme_color_override("font_color", FateConfig.COLOR_GOLD)
	_shift_btn.add_theme_color_override("font_hover_color", FateConfig.COLOR_TEXT)
	_shift_btn.add_theme_color_override("font_pressed_color", FateConfig.COLOR_TEXT)
	_shift_btn.pressed.connect(toggle_gravity)
	layer.add_child(_shift_btn)
	_update_shift_button()

func _on_shift_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if k.pressed and not k.echo and (k.keycode == KEY_SHIFT or k.physical_keycode == KEY_SHIFT):
		toggle_gravity()

# ================= 发射阶段 =================

func _on_launch_requested(power_t: float) -> void:
	# v1.13：暂停期间任何路径都不应出球（输入已被 paused 拦住，这里是接口层兜底）
	if get_tree().paused:
		return
	if phase != Phase.PLAY or not _active_balls.is_empty():
		return
	if GameState.level_shots_fired >= FateConfig.MAX_SHOTS_PER_LEVEL:
		_hud_error("本关发射次数已用尽（%d/%d）" % [FateConfig.MAX_SHOTS_PER_LEVEL, FateConfig.MAX_SHOTS_PER_LEVEL])
		if launcher != null:
			launcher.set_locked(true)
		return
	if not GameState.can_fire_ball():
		_hud_error("没有可用的弹珠了")
		return
	var info := GameState.take_next_ball()
	if info.is_empty():
		_hud_error("本关发射次数已用尽（%d/%d）" % [FateConfig.MAX_SHOTS_PER_LEVEL, FateConfig.MAX_SHOTS_PER_LEVEL])
		if launcher != null:
			launcher.set_locked(true)
		return
	# v1.11：每次新弹珠发射时，已黏在立柱上的球各触发一次该柱效果
	_trigger_stuck_pegs()
	var card := String(info.get("card", ""))
	var ball = BALL_SCRIPT.new()
	ball.type = int(info.get("type", FateConfig.BALL_TYPE_FATE))
	ball.advanced = ball.type >= FateConfig.BALL_TYPE_CORE
	ball.card = card
	ball.radius_scale = FateConfig.SHRINK_SCALE if card == "shrinkcard" else 1.0
	ball.immortal = _break_active
	ball.position = FateConfig.LAUNCH_POS
	add_child(ball)
	_register_ball(ball)
	var speed := lerpf(FateConfig.LAUNCH_POWER_MIN, FateConfig.LAUNCH_POWER_MAX, clampf(power_t, 0.0, 1.0))
	match card:
		"powercard":
			speed *= 1.3
		"shrinkcard":
			speed *= FateConfig.SHRINK_SPEED_MULT
	# v1.13（Game Off SHIFT）：从台面左侧中央向右下方发射，初速度交给物理，
	# 重力方向由 GameState.gravity_dir 决定（Shift 可实时反转）。
	ball.begin_scripted_launch(speed, speed * FateConfig.LAUNCH_DOWN_RATIO)
	board.set_gate_closed(false)
	if launcher != null:
		launcher.set_locked(true)
	Audio.play_sfx("launch")
	if fx != null:
		fx.burst(ball.global_position, FateConfig.COLOR_GOLD, 12, 180.0)
		fx.shake(2.0, 0.12)
	_refresh_hud()

## 注册一颗场上的球（含分裂副球），统一连接信号
func _register_ball(ball: Node) -> void:
	_active_balls.append(ball)
	ball.connect("peg_hit", Callable(self, "_on_ball_peg_hit"))
	ball.connect("fell_out", Callable(self, "_on_ball_fell_out").bind(ball))
	ball.connect("white_coin", Callable(self, "_on_ball_white_coin"))
	ball.connect("stuck_at", Callable(self, "_on_ball_stuck").bind(ball))
	ball.connect("split_requested", Callable(self, "_on_ball_split_requested").bind(ball))
	ball.connect("eroded", Callable(self, "_on_ball_eroded").bind(ball))
	ball.connect("recalled", Callable(self, "_on_ball_recalled").bind(ball))

## 裂隙侵蚀：球撞绿柱/绿线累计达到上限后自毁（不结算分数）
func _on_ball_eroded(world_pos: Vector2, ball: Node) -> void:
	if ball == null or not is_instance_valid(ball):
		return
	Audio.play_sfx("crack")
	if fx != null:
		fx.popup("侵蚀自毁", world_pos + Vector2(0.0, -26.0), FateConfig.COLOR_JADE, 24)
		fx.burst(world_pos, FateConfig.COLOR_JADE, 14, 200.0)
	_finish_ball(ball)

## 归命拾珠囊：弹珠收回弹珠库（60% 额外同型），并按回收弹珠基础分加分
func _on_ball_recalled(world_pos: Vector2, ball_type: int, ball: Node) -> void:
	if ball == null or not is_instance_valid(ball):
		return
	Audio.play_sfx("coin")
	var lib_before := int(GameState.library_normal) + int(GameState.library_advanced) + int(GameState.library_high)
	GameState.recover_ball_to_library(ball_type, true)
	var lib_after := int(GameState.library_normal) + int(GameState.library_advanced) + int(GameState.library_high)
	var gained := maxi(lib_after - lib_before, 1)
	var points := GameState.get_ball_base(ball_type) * gained
	GameState.add_direct_score(points)
	if fx != null:
		fx.popup("收回弹珠库 +%d分" % points, world_pos + Vector2(0.0, -26.0), FateConfig.COLOR_GOLD, 24)
	_refresh_hud()
	_finish_ball(ball)

## v1.11：每次新发射时，触发所有仍黏在立柱上的弹珠对应的立柱效果（每球每轮一次）
func _trigger_stuck_pegs() -> void:
	for ball in _stuck_balls:
		if ball == null or not is_instance_valid(ball):
			continue
		if not bool(ball.get("stuck")):
			continue
		var peg_type := int(ball.get("stuck_peg_type"))
		var ball_type := int(ball.get("type"))
		var pos: Vector2 = ball.global_position
		match peg_type:
			FateConfig.PEG_TYPE_YELLOW:
				var gain := GameState.get_ball_base(ball_type)
				GameState.add_direct_score(gain)
				if fx != null:
					fx.popup("黄柱余响 +%d" % gain, pos + Vector2(0.0, -26.0), FateConfig.COLOR_GOLD, 22)
			FateConfig.PEG_TYPE_WHITE:
				var coins := GameState.white_coin_amount()
				GameState.add_coins(coins)
				if fx != null:
					fx.popup("白柱余响 命核+%d" % coins, pos + Vector2(0.0, -26.0), FateConfig.COLOR_WHITE_PEG, 22)
			FateConfig.PEG_TYPE_BLACK:
				var pen := FateConfig.BLACK_PENALTY * GameState.get_penalty_mult()
				GameState.level_score = maxi(0, GameState.level_score - pen)
				GameState.total_score = maxi(0, GameState.total_score - pen)
				GameState.score_changed.emit(GameState.level_score, GameState.total_score)
				if fx != null:
					fx.popup("黑柱余响 -%d" % pen, pos + Vector2(0.0, -26.0), Color(0.62, 0.42, 0.95), 22)
			FateConfig.PEG_TYPE_GREEN:
				if fx != null:
					fx.popup("绿线余响", pos + Vector2(0.0, -26.0), FateConfig.COLOR_JADE, 22)
				Audio.play_sfx("peg_green", -2.0)
		_refresh_hud()

func _on_ball_peg_hit(peg_type: int, world_pos: Vector2, equipped: String) -> void:
	var sfx := &"peg"
	var color := Color(0.75, 0.72, 0.85)
	match peg_type:
		FateConfig.PEG_TYPE_YELLOW:
			sfx = &"peg_yellow"
			color = FateConfig.COLOR_GOLD
		FateConfig.PEG_TYPE_GREEN:
			sfx = &"peg_green"
			color = FateConfig.COLOR_JADE
		FateConfig.PEG_TYPE_BLACK:
			sfx = &"crack"
			color = Color(0.55, 0.35, 0.95)
		FateConfig.PEG_TYPE_WHITE:
			sfx = &"peg"
			color = FateConfig.COLOR_WHITE_PEG
	Audio.play_sfx(sfx, -2.0, randf_range(0.92, 1.08))
	if fx != null:
		fx.burst(world_pos, color, 5, 130.0, 2.2, 240.0)
		if equipped != "":
			fx.burst(world_pos, color, 3, 90.0, 1.6, 160.0)
		if peg_type == FateConfig.PEG_TYPE_BLACK:
			fx.popup("-%d" % (FateConfig.BLACK_PENALTY * GameState.get_penalty_mult()), world_pos + Vector2(0.0, -18.0), Color(0.62, 0.42, 0.95), 22)
		elif peg_type == FateConfig.PEG_TYPE_WHITE:
			fx.burst(world_pos, Color(1.0, 1.0, 1.0), 4, 100.0, 1.8, 180.0)

func _on_ball_white_coin(world_pos: Vector2) -> void:
	# 白柱给币数量受双倍注影响（普通 1 / 双倍 2）
	var amount := GameState.white_coin_amount()
	GameState.add_coins(amount)
	Audio.play_sfx("coin")
	if fx != null:
		fx.popup("命核 +%d" % amount, world_pos + Vector2(0.0, -26.0), FateConfig.COLOR_GOLD, 24)
	_refresh_hud()

## 命链粘性勾：球完全冻结在本轮结束，0.6s 后从场上移除（不弹开）
func _on_ball_stuck(world_pos: Vector2, ball: Node) -> void:
	Audio.play_sfx("guardian", -4.0)
	if fx != null:
		fx.burst(world_pos, FateConfig.COLOR_JADE, 10, 120.0)
		fx.popup("黏住 · 待下一球触发", world_pos + Vector2(0.0, -22.0), FateConfig.COLOR_JADE, 22)
	if ball == null or not is_instance_valid(ball):
		return
	# 从活动球中移除（允许下一球发射），但保留冻结在场，供每次新发射触发效果
	_active_balls.erase(ball)
	if not _stuck_balls.has(ball):
		_stuck_balls.append(ball)
	if launcher != null and phase == Phase.PLAY:
		launcher.set_locked(not GameState.can_fire_ball())
	_check_level_end()

## 分裂卡：撞到第一根柱子后由 ball 发出请求，这里生成 2 颗副球（共 3 颗）
## 信号参数顺序：split_requested(world_pos, velocity) + bind(ball)
## 注意：body_entered 处于物理查询 flush 中，不能立即 add_child 物理体，
## 因此用 call_deferred 延迟到帧末再生成副球。
func _on_ball_split_requested(world_pos: Vector2, velocity: Vector2, source_ball: Node) -> void:
	if source_ball == null or not is_instance_valid(source_ball):
		return
	call_deferred("_spawn_split_balls", world_pos, velocity,
		int(source_ball.get("type")), float(source_ball.get("radius_scale")))

func _spawn_split_balls(world_pos: Vector2, velocity: Vector2, ball_type: int, radius_scale: float) -> void:
	var base_angle := velocity.angle()
	var speed := maxf(velocity.length() * 0.8, 260.0)
	for i in 2:
		var child = BALL_SCRIPT.new()
		child.type = ball_type
		child.advanced = ball_type >= FateConfig.BALL_TYPE_CORE
		child.card = ""
		child.radius_scale = radius_scale
		child.immortal = _break_active
		child.position = world_pos + Vector2(0.0, 16.0 + float(i) * 16.0)
		add_child(child)
		_register_ball(child)
		var angle := base_angle + deg_to_rad(40.0) * (1.0 if i == 0 else -1.0)
		child.linear_velocity = Vector2(cos(angle), sin(angle)) * speed
	Audio.play_sfx("crack")
	if fx != null:
		fx.burst(world_pos, Color(1.0, 0.45, 0.48), 18, 240.0)
		fx.popup("分裂！", world_pos + Vector2(0.0, -30.0), Color(1.0, 0.45, 0.48), 24)
		fx.shake(3.0)

# ================= 单球结算 =================

func _on_slot_hit(ball: Node, slot_index: int, _mult: float, world_pos: Vector2) -> void:
	if ball == null or not is_instance_valid(ball):
		return
	if bool(ball.get("settled")):
		return
	ball.set("settled", true)
	var ball_type := int(ball.get("type"))
	var card := String(ball.get("card"))
	var buffed := card != ""
	var yellow_hits := int(ball.get("yellow_hits"))
	var black_hits := int(ball.get("black_hits"))
	var base := GameState.get_ball_base(ball_type)
	# 黑柱：每撞一次最终得分 -1（双倍注时惩罚×2，最低 0）
	if black_hits > 0:
		base = maxi(0, base - black_hits * FateConfig.BLACK_PENALTY * GameState.get_penalty_mult())
	# 倍率以 GameState 随机框配置为准；万流归宗破命期间得分翻倍
	var mult := GameState.get_pocket_mult(slot_index)
	if _break_active:
		mult *= 2.0
	var value := GameState.award_ball_score(base, yellow_hits, mult, buffed)
	var popup_pos := world_pos + Vector2(0.0, -40.0)
	if hud != null and hud.has_method("popup_score"):
		hud.call("popup_score", value, popup_pos)
	if mult <= 0.0:
		Audio.play_sfx("void")
		if fx != null:
			fx.popup("×0", popup_pos, FateConfig.COLOR_VIOLET, 28)
			fx.burst(world_pos, Color(0.35, 0.20, 0.60), 18, 260.0)
			fx.flash(Color(0.18, 0.05, 0.30), 0.25, 0.5)
			fx.shake(4.0)
	else:
		Audio.play_sfx("slot")
		if fx != null:
			var popup_color := FateConfig.COLOR_GOLD if value >= 20 else FateConfig.COLOR_TEXT
			fx.popup("+%d" % value, popup_pos, popup_color, 32)
			fx.burst(world_pos, FateConfig.COLOR_GOLD, 16, 280.0)
			if mult >= 1.5:
				fx.flash(FateConfig.COLOR_GOLD, 0.14, 0.4)
				fx.shake(3.0)
	# 随机框奖励：命核+2 / 再射一球（命核数量受双倍注影响）
	var coins_before_bonus := GameState.coins
	var bonus := GameState.apply_pocket_bonus(slot_index)
	if bonus == "coin2":
		Audio.play_sfx("coin")
		if fx != null:
			fx.popup("命核 +%d" % maxi(GameState.coins - coins_before_bonus, 1), popup_pos + Vector2(0.0, -26.0), FateConfig.COLOR_GOLD, 22)
	elif bonus == "ball1":
		Audio.play_sfx("launch", -4.0)
		if fx != null:
			fx.popup("再射一球", popup_pos + Vector2(0.0, -26.0), FateConfig.COLOR_JADE, 22)
	elif bonus == "ball1_limit":
		if fx != null:
			fx.popup("再射一球已达上限", popup_pos + Vector2(0.0, -26.0), FateConfig.COLOR_TEXT_DIM, 20)
	_finish_ball(ball)

func _on_ball_fell_out(world_pos: Vector2, ball: Node) -> void:
	if ball == null or not is_instance_valid(ball):
		return
	if bool(ball.get("settled")):
		return
	ball.set("settled", true)
	var base := GameState.get_ball_base(int(ball.get("type")))
	var black_hits := int(ball.get("black_hits"))
	if black_hits > 0:
		base = maxi(0, base - black_hits * FateConfig.BLACK_PENALTY * GameState.get_penalty_mult())
	GameState.award_ball_score(base, int(ball.get("yellow_hits")), 0.0, String(ball.get("card")) != "")
	var popup_pos := world_pos + Vector2(0.0, -40.0)
	if hud != null and hud.has_method("popup_score"):
		hud.call("popup_score", 0, popup_pos)
	Audio.play_sfx("void")
	if fx != null:
		fx.popup("坠入虚空", popup_pos, FateConfig.COLOR_CRIMSON, 26)
		fx.burst(world_pos, Color(0.30, 0.10, 0.45), 16, 240.0)
		fx.flash(Color(0.10, 0.02, 0.15), 0.30, 0.6)
		fx.shake(5.0)
	_finish_ball(ball)

func _finish_ball(ball: Node) -> void:
	_active_balls.erase(ball)
	if ball != null and is_instance_valid(ball):
		ball.queue_free()
	if launcher != null and phase == Phase.PLAY:
		# 7 发硬上限：发射次数用尽或没有剩余弹珠时锁定
		launcher.set_locked(not GameState.can_fire_ball())
	_check_level_end()

func _cleanup_active_balls() -> void:
	for ball in _active_balls:
		if ball != null and is_instance_valid(ball):
			ball.queue_free()
	_active_balls.clear()
	for ball in _stuck_balls:
		if ball != null and is_instance_valid(ball):
			ball.queue_free()
	_stuck_balls.clear()

# ================= 关卡判定 =================

## 所有弹珠结算完（含分裂副球）后判定：达标立即过关；弹珠用尽未达标失败。
func _check_level_end() -> void:
	if phase != Phase.PLAY or _level_resolved:
		return
	if not _active_balls.is_empty():
		return
	if GameState.level_score >= GameState.get_target():
		_level_resolved = true
		_on_level_cleared()
		return
	# 7 发硬上限：发射次数用尽即失败（即使还有未使用的槽位奖励）
	if not GameState.can_fire_ball():
		_level_resolved = true
		_on_run_failed()

func _on_level_cleared() -> void:
	phase = Phase.TRANSITION
	if launcher != null:
		launcher.set_locked(true)
	if hud != null and hud.has_method("set_phase_hint"):
		hud.call("set_phase_hint", "命运偏移 · 本间通过！")
	if fx != null:
		fx.popup("命运偏移 · 本间通过", FateConfig.VIEW_SIZE * 0.5, FateConfig.COLOR_GOLD, 42)
		fx.flash(FateConfig.COLOR_GOLD, 0.28, 0.7)
		fx.shake(3.0)
	Audio.play_sfx("win")
	var result := GameState.complete_room()
	if bool(result.get("last", false)):
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree():
			return
		var summary: Dictionary = result.get("summary", {})
		_show_result(true, summary)
		return
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree():
		return
	Audio.play_sfx("click")
	get_tree().change_scene_to_file(CORRIDOR_SCENE_PATH)

func _on_run_failed() -> void:
	phase = Phase.TRANSITION
	if launcher != null:
		launcher.set_locked(true)
	Audio.play_sfx("lose")
	if fx != null:
		fx.flash(Color(0.08, 0.0, 0.12), 0.35, 0.8)
		fx.shake(4.0)
	var summary := GameState.fail_room()
	# v1.9：第九关失败且行囊拥有命源琉璃珠 → 不显示失败结算，直接进入隐藏第10关
	if bool(summary.get("advance_to_hidden", false)):
		await get_tree().create_timer(0.8).timeout
		if not is_inside_tree():
			return
		GameState.prepare_level(FateConfig.MAX_LEVEL)
		Audio.play_sfx("door")
		var err := get_tree().change_scene_to_file(GAME_SCENE_PATH)
		if err != OK:
			_show_result(false, summary)
		return
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree():
		return
	_show_result(false, summary)

# ================= 结算 =================

func _show_result(victory: bool, summary: Dictionary) -> void:
	phase = Phase.RESULT
	if _shift_btn != null and is_instance_valid(_shift_btn):
		_shift_btn.visible = false
	if _pause_btn != null and is_instance_valid(_pause_btn):
		_pause_btn.visible = false
	_result_victory = victory
	if hud != null and hud.has_method("set_phase"):
		hud.call("set_phase", 2)
	_close_overlay()
	Audio.play_bgm("victory" if victory else "defeat")
	var layer := _ensure_ui_layer()
	var result = _instantiate_scene(RESULT_SCENE_PATH)
	if result == null or not result.has_method("show_result"):
		if result != null:
			result.free()
		result = RESULT_FALLBACK.new()
	_overlay_root = result
	layer.add_child(result)
	result.call("show_result", victory, summary)
	if result.has_signal("retry_pressed"):
		result.connect("retry_pressed", Callable(self, "_on_retry_pressed"))
	if result.has_signal("menu_pressed"):
		result.connect("menu_pressed", Callable(self, "_on_menu_pressed"))
	# v1.6 失败结算：返回上一存档点（走廊①；level≤2 由 UI 禁用）
	for sig in ["checkpoint_pressed", "prev_checkpoint_pressed", "checkpoint_return_pressed"]:
		if result.has_signal(sig):
			result.connect(sig, Callable(self, "_on_checkpoint_pressed"))
			break

func _on_retry_pressed() -> void:
	if _result_victory:
		GameState.start_new_run()
		var err := get_tree().change_scene_to_file(CORRIDOR_SCENE_PATH)
		if err != OK:
			get_tree().reload_current_scene()
	else:
		# 失败重试本关：从零开始 PREP，但保留本关已购买道具（③存档点）
		GameState.prepare_level(GameState.level)
		var err := get_tree().change_scene_to_file(GAME_SCENE_PATH)
		if err != OK:
			get_tree().reload_current_scene()

## 失败结算「返回上一存档点」：回到 level-2 的走廊，清空本关临时数据
func _on_checkpoint_pressed() -> void:
	GameState.level = maxi(1, int(GameState.level) - 2)
	GameState.level_score = 0
	GameState.level_coins_gained = 0
	GameState.pending_items.clear()
	GameState.bought_items_this_room.clear()
	GameState.slot_bonus_count = 0
	GameState.mark_checkpoint(FateConfig.CHECKPOINT_CORRIDOR)
	GameState.save_game()
	Audio.play_bgm("menu")
	var err := get_tree().change_scene_to_file(CORRIDOR_SCENE_PATH)
	if err != OK:
		_goto_menu()

func _on_menu_pressed() -> void:
	_goto_menu()

func _on_exit_pressed() -> void:
	_goto_menu()

# ================= 回主菜单 =================

func _goto_menu() -> void:
	# v1.4：返回标题不结束本局（保留 run_active 供「继续试炼」续关），仅保存
	GameState.save_game()
	Audio.play_bgm("menu")
	if ResourceLoader.exists(MENU_SCENE_PATH):
		var err := get_tree().change_scene_to_file(MENU_SCENE_PATH)
		if err == OK:
			return
	_show_missing_menu_fallback()

func _show_missing_menu_fallback() -> void:
	_close_overlay()
	phase = Phase.RESULT
	var layer := _ensure_ui_layer()
	var panel := Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.theme = _make_ui_theme(20)
	_overlay_root = panel
	layer.add_child(panel)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.01, 0.05, 1.0)
	bg.size = FateConfig.VIEW_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bg)
	var label := Label.new()
	label.text = "主菜单场景尚未就绪\nres://scenes/main_menu.tscn"
	label.position = Vector2(240.0, 280.0)
	label.size = Vector2(800.0, 120.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", FateConfig.COLOR_TEXT)
	panel.add_child(label)

# ================= 状态刷新 =================

func _refresh_hud() -> void:
	if hud != null and hud.has_method("refresh"):
		hud.call("refresh")

func _hud_error(text: String) -> void:
	if hud != null and hud.has_method("flash_error"):
		hud.call("flash_error", text)

func _on_coins_changed(_value: int) -> void:
	_refresh_hud()

func _on_score_changed(_level_score: int, _total_score: int) -> void:
	_refresh_hud()

func _on_balls_changed(_balls_left: int, _balls_total: int) -> void:
	_refresh_hud()

func _on_items_changed() -> void:
	_refresh_hud()

func _on_library_changed(_normal: int, _advanced: int, _high: int) -> void:
	_refresh_hud()
