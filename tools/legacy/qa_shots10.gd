extends Node
## Lead v1.9 验收：行囊选择/携带弹珠跳转/弧线+绿线/HUD 7发/存档回退
const OUT := "G:/GoDot/shots"
const GAME := "res://scenes/game.tscn"
var _n := 0
var game: Node = null
var hud: Node = null

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Engine.time_scale = 1.0
	await get_tree().process_frame
	await _run()
	print("[QA10] done")
	get_tree().quit(0)

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_n += 1
	img.save_png("%s/v19_%02d_%s.png" % [OUT, _n, name])
	print("[QA10] ", name)

func _find_button(root: Node, sub: String) -> Button:
	for ch in root.get_children():
		if ch is Button and String(ch.text).find(sub) >= 0:
			return ch
	for ch in root.get_children():
		var r := _find_button(ch, sub)
		if r != null:
			return r
	return null

func _find_label(root: Node, sub: String) -> Label:
	for ch in root.get_children():
		if ch is Label and String(ch.text).find(sub) >= 0:
			return ch
	for ch in root.get_children():
		var r := _find_label(ch, sub)
		if r != null:
			return r
	return null

func _find_with_method(root: Node, method: String) -> Node:
	for ch in root.get_children():
		if ch.has_method(method):
			return ch
	var found: Node = null
	for ch in root.get_children():
		found = _find_with_method(ch, method)
		if found != null:
			return found
	return found

func _press(btn: Button) -> void:
	if btn != null:
		btn.emit_signal("pressed")

func _click_control(ctrl: Control) -> void:
	var c := ctrl.get_global_rect().get_center()
	var d := InputEventMouseButton.new(); d.button_index = MOUSE_BUTTON_LEFT; d.position = c; d.pressed = true
	get_viewport().push_input(d)
	await get_tree().create_timer(0.08).timeout
	var u := InputEventMouseButton.new(); u.button_index = MOUSE_BUTTON_LEFT; u.position = c; u.pressed = false
	get_viewport().push_input(u)

func _run() -> void:
	print("[QA10] === 行囊选择 → PREP 消费 ===")
	GameState.start_new_run()
	GameState.meta_balls_normal = 3
	GameState.meta_balls_advanced = 2
	GameState.meta_balls_high = 1
	GameState.meta_cards = ["shrinkcard", "reflector"]
	GameState.select_meta_ball_type(0, 2)
	GameState.select_meta_ball_type(1, 1)
	GameState.toggle_selected_card("shrinkcard")
	GameState.toggle_selected_card("reflector")
	GameState.prepare_level(1)
	print("[QA10] consumed lib=", GameState.library_normal, "/", GameState.library_advanced, "/", GameState.library_high,
		" pending=", GameState.pending_items, " meta=", GameState.meta_balls_normal, "/", GameState.meta_balls_advanced, "/", GameState.meta_balls_high)
	game = (load(GAME) as PackedScene).instantiate()
	add_child(game)
	await get_tree().create_timer(1.4).timeout
	var prep := _find_with_method(game, "open_prep")
	await _shot("prep_carried_selection")
	# 点击「携带弹珠」标题
	var carry_label := _find_label(prep, "携带弹珠")
	var carry_ctrl: Control = carry_label.get_parent() if carry_label != null else null
	print("[QA10] carry_label=", carry_label, " ctrl=", carry_ctrl)
	if carry_ctrl != null:
		await _click_control(carry_ctrl)
	await get_tree().create_timer(1.0).timeout
	var panel := _find_with_method(get_tree().root, "open_to_tab")
	print("[QA10] panel=", panel, " active_tab=", panel.get("_active_tab") if panel != null else "?")
	await _shot("prep_click_carry_balls_panel")
	if panel != null:
		_press(_find_button(panel, "关闭"))
		await get_tree().create_timer(0.6).timeout
	# 开始试炼
	_press(_find_button(prep, "开始试炼"))
	await get_tree().create_timer(0.6).timeout
	_press(_find_button(prep, "稳妥开局"))
	await get_tree().create_timer(1.4).timeout
	print("[QA10] phase=", game.get("phase"), " shots=", GameState.level_shots_fired)
	hud = game.get("hud")
	var board = game.get("board")
	if board != null:
		var links = board.get("links")
		print("[QA10] links=", links.size() if links != null else -1)
	await _shot("board_arc_and_links")
	# HUD 7/7
	GameState.level_shots_fired = 7
	GameState.balls_left = 0
	if hud != null and hud.has_method("refresh"):
		hud.call("refresh")
	await get_tree().create_timer(0.6).timeout
	await _shot("hud_7of7")
	game.queue_free()
	await get_tree().process_frame

	print("[QA10] === 第九关失败 + 命源 → 第10关 ===")
	GameState.start_new_run()
	GameState.level = 9
	GameState.library_high = 1
	var adv := GameState.fail_room()
	print("[QA10] advance=", adv.get("advance_to_hidden", false), " level=", adv.get("level", 0))
	print("[QA10] visible_max=", GameState.visible_max_level())

	print("[QA10] === ③存档点回退（货币/道具/弹珠库） ===")
	GameState.start_new_run()
	GameState.prepare_level(1)
	GameState.pending_items = ["shrinkcard", "reflector"]
	GameState.library_normal = 2
	GameState.mark_checkpoint(FateConfig.CHECKPOINT_LEVEL, GameState.pending_items)
	var coins0 := GameState.coins
	var lib0 := GameState.library_normal
	GameState.buy_item("shrinkcard")
	GameState.add_coins(10)
	GameState.save_game()
	GameState.load_save()
	print("[QA10] reload coins=", GameState.coins, " (expect ", coins0, ") lib=", GameState.library_normal, " (expect ", lib0,
		") pending=", GameState.pending_items, " checkpoint=", GameState.checkpoint)
