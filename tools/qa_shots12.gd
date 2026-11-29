extends Node
## v1.12 验收：发射可见轨迹/立柱岔开/行走脚步/音频
const OUT := "G:/GoDot/shots"
var _n := 0

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	Engine.time_scale = 1.0
	await get_tree().process_frame
	await _run()
	print("[QA12] done")
	get_tree().quit(0)

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_n += 1
	img.save_png("%s/v112_%02d_%s.png" % [OUT, _n, name])
	print("[QA12] ", name)

func _find_button(root: Node, sub: String) -> Button:
	for ch in root.get_children():
		if ch is Button and String(ch.text).find(sub) >= 0: return ch
	for ch in root.get_children():
		var r := _find_button(ch, sub)
		if r != null: return r
	return null

func _find_method(root: Node, m: String) -> Node:
	for ch in root.get_children():
		if ch.has_method(m): return ch
	for ch in root.get_children():
		var r := _find_method(ch, m)
		if r != null: return r
	return null

func _run() -> void:
	print("[QA12] === 走廊行走脚步 ===")
	GameState.start_new_run()
	GameState.level = 2
	var c := (load("res://scenes/corridor.tscn") as PackedScene).instantiate()
	add_child(c)
	await get_tree().create_timer(1.2).timeout
	var joy = c.get("joystick")
	if joy != null: joy.vector = Vector2(1, 0)
	await get_tree().create_timer(0.5).timeout
	var p = c.get("player")
	print("[QA12] walk frame=", p.get("_walk_frame") if p != null else "?", " pos=", p.position.x if p != null else 0)
	await _shot("corridor_walk_step_a")
	await get_tree().create_timer(0.16).timeout
	await _shot("corridor_walk_step_b")
	if joy != null: joy.vector = Vector2.ZERO
	c.queue_free()
	await get_tree().process_frame

	print("[QA12] === 发射轨迹 / 立柱岔开 ===")
	GameState.start_new_run()
	GameState.prepare_level(3)
	var game := (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().create_timer(1.4).timeout
	var prep = _find_method(game, "open_prep")
	_press(_find_button(prep, "开始试炼"))
	await get_tree().create_timer(0.5).timeout
	_press(_find_button(prep, "稳妥开局"))
	await get_tree().create_timer(0.8).timeout
	print("[QA12] phase=", game.get("phase"))
	await _shot("board_pegs_staggered")
	var board = game.get("board")
	var pegs = board.get("pegs")
	var cols = {}
	for pg in pegs:
		var col := int(round((pg.position.x - FateConfig.PEG_AREA.position.x) / (FateConfig.PEG_AREA.size.x / FateConfig.PEG_COLS)))
		cols[col] = true
	# 最右列每行 x 打印（按 row 7 取每行最后一颗）
	var xs := []
	for row in FateConfig.PEG_ROWS:
		var best := 0.0
		for col in FateConfig.PEG_COLS:
			var idx := row * FateConfig.PEG_COLS + col
			if idx < pegs.size(): best = maxf(best, pegs[idx].position.x)
		xs.append(roundi(best))
	print("[QA12] rightmost peg x per row=", xs)
	# 发射并在不同时刻截图
	game.call("_on_launch_requested", 0.6)
	await get_tree().create_timer(0.08).timeout
	var balls = game.get("_active_balls")
	print("[QA12] t=.08 ball=", balls[0].global_position if balls.size() > 0 else "none")
	await _shot("launch_rise")
	await get_tree().create_timer(0.10).timeout
	balls = game.get("_active_balls")
	print("[QA12] t=.18 ball=", balls[0].global_position if balls.size() > 0 else "none")
	await _shot("launch_top_curve")
	await get_tree().create_timer(0.16).timeout
	balls = game.get("_active_balls")
	print("[QA12] t=.34 ball=", balls[0].global_position if balls.size() > 0 else "none")
	await _shot("launch_enter_board")
	game.queue_free()
	await get_tree().process_frame

func _press(btn: Button) -> void:
	if btn != null: btn.emit_signal("pressed")
