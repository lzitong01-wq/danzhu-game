extends Node
## Debug v1.9.1: ball launch bounce-back
func _ready() -> void:
	await get_tree().process_frame
	GameState.start_new_run()
	GameState.prepare_level(1)
	var game := (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().create_timer(1.2).timeout
	var prep = null
	for c in game.get_children():
		if c.has_method("open_prep"):
			prep = c
	var b = _find_button(game, "开始试炼")
	if b: b.emit_signal("pressed")
	await get_tree().create_timer(0.5).timeout
	b = _find_button(game, "稳妥开局")
	if b: b.emit_signal("pressed")
	await get_tree().create_timer(1.0).timeout
	print("[D] phase=", game.get("phase"))
	game.call("_on_launch_requested", 0.65)
	for i in 24:
		await get_tree().create_timer(0.1).timeout
		var balls = game.get("_active_balls")
		if balls.is_empty():
			print("[D] t=", i * 0.1, " no balls")
			continue
		var ball = balls[0]
		print("[D] t=%.1f pos=(%.0f,%.0f) vel=(%.0f,%.0f) flat=%s" % [i * 0.1,
			ball.global_position.x, ball.global_position.y,
			ball.linear_velocity.x, ball.linear_velocity.y, str(ball.get("_flat_throw_done"))])
	get_tree().quit(0)

func _find_button(root: Node, sub: String) -> Button:
	for ch in root.get_children():
		if ch is Button and String(ch.text).find(sub) >= 0: return ch
	for ch in root.get_children():
		var r := _find_button(ch, sub)
		if r != null: return r
	return null
