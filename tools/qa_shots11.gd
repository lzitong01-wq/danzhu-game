extends Node
## Lead v1.10 验收：按钮右移/对话上半身下移/绿线细且稳定/发射
const OUT := "G:/GoDot/shots"
var _n := 0

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Engine.time_scale = 1.0
	await get_tree().process_frame
	await _run()
	print("[QA11] done")
	get_tree().quit(0)

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_n += 1
	img.save_png("%s/v110_%02d_%s.png" % [OUT, _n, name])
	print("[QA11] ", name)

func _find_button(root: Node, sub: String) -> Button:
	for ch in root.get_children():
		if ch is Button and String(ch.text).find(sub) >= 0: return ch
	for ch in root.get_children():
		var r := _find_button(ch, sub)
		if r != null: return r
	return null

func _click(pos: Vector2) -> void:
	var d := InputEventMouseButton.new(); d.button_index = MOUSE_BUTTON_LEFT; d.position = pos; d.pressed = true
	get_viewport().push_input(d)
	await get_tree().create_timer(0.08).timeout
	var u := InputEventMouseButton.new(); u.button_index = MOUSE_BUTTON_LEFT; u.position = pos; u.pressed = false
	get_viewport().push_input(u)

func _run() -> void:
	print("[QA11] === 走廊交互按钮 / 对话布局 ===")
	GameState.start_new_run()
	GameState.level = 2
	var c := (load("res://scenes/corridor.tscn") as PackedScene).instantiate()
	add_child(c)
	await get_tree().create_timer(1.2).timeout
	var p = c.get("player")
	var npc = c.get_npc_position(1)
	p.position = Vector2(npc.x + 30.0, FateConfig.CORRIDOR_FLOOR_Y - 40.0)
	await get_tree().create_timer(0.8).timeout
	var ib: Button = c.get("_interact_btn")
	var eb: Button = c.get("_enter_btn")
	var db: Button = c.get("_dialog_enter_btn")
	print("[QA11] interact_rect=", ib.get_global_rect(), " enter=", eb.position, " dialog=", db.position)
	await _shot("corridor_action_btn_right")
	await _click(ib.get_global_rect().get_center())
	await get_tree().create_timer(1.0).timeout
	var portrait: TextureRect = c.get("_dialog_portrait")
	print("[QA11] dialog_state=", c.get("_dialog_state"), " portrait_rect=", portrait.get_global_rect() if portrait != null else "?", " tex=", portrait.texture)
	await _shot("dialog_upper_body_down")
	c.queue_free()
	await get_tree().process_frame

	print("[QA11] === 绿线细且同关稳定 ===")
	GameState.start_new_run()
	GameState.level = 3
	GameState.prepare_level(3)
	var game := (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().create_timer(1.4).timeout
	var prep = null
	for ch in game.get_children():
		if ch.has_method("open_prep"): prep = ch
	_press(_find_button(prep, "开始试炼"))
	await get_tree().create_timer(0.5).timeout
	_press(_find_button(prep, "稳妥开局"))
	await get_tree().create_timer(0.8).timeout
	var board = game.get("board")
	var links1: Array = []
	for pair in board.get("links"):
		links1.append([pair[0].x, pair[0].y, pair[1].x, pair[1].y])
	board.call("build")
	var links2: Array = []
	for pair in board.get("links"):
		links2.append([pair[0].x, pair[0].y, pair[1].x, pair[1].y])
	print("[QA11] links1=", links1.size(), " links2=", links2.size(), " same=", str(links1) == str(links2))
	await _shot("board_thin_links")
	game.queue_free()
	await get_tree().process_frame

func _press(btn: Button) -> void:
	if btn != null: btn.emit_signal("pressed")
