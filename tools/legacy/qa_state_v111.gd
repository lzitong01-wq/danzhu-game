extends Node
## v1.11 numeric checks
func _ready() -> void:
	GameState.start_new_run()
	print("[N] targets=", range(1, 11).map(func(lv): return FateConfig.LEVEL_TARGETS[lv - 1]))
	print("[N] weights=", FateConfig.PEG_WEIGHTS, " synth=", FateConfig.SYNTH_CORE_SUCCESS, "/", FateConfig.SYNTH_SOURCE_SUCCESS, " maxsynth=", FateConfig.MAX_SYNTH_PER_LEVEL)
	print("[N] carry=", FateConfig.META_MAX_SELECT_BALLS, " reward=", FateConfig.CLEAR_COIN_REWARD)
	# synth twice
	GameState.library_normal = 9
	var r1 = GameState.synthesize_core()
	var c1 = GameState.synth_used_count
	var r2 = GameState.synthesize_core()
	var c2 = GameState.synth_used_count
	var r3 = GameState.synthesize_core()
	print("[N] synth1=", r1.get("ok"), " count=", c1, " synth2=", r2.get("ok"), " count=", c2, " synth3_ok=", r3.get("ok"), " used=", GameState.synth_used)
	# overflow -> library
	GameState.ball_slots.clear()
	for i in 7:
		GameState.ball_slots.append({"type": 0, "card": ""})
	GameState.balls_total = 7
	GameState.balls_left = 7
	var before = GameState.library_normal
	GameState.grant_extra_ball(0)
	print("[N] overflow lib ", before, "->", GameState.library_normal, " slots=", GameState.ball_slots.size())
	# carry cap 5
	GameState.meta_balls_normal = 9
	GameState.selected_balls_normal = 0
	for i in 8:
		GameState.select_meta_ball_type(0, 1)
	print("[N] selected=", GameState.selected_balls_normal, " (expect 5)")
	# reward
	GameState.coins = 9
	GameState.finish_level(true)
	print("[N] coins after clear=", GameState.coins, " (expect 16)")
	# bgm mp3
	print("[N] bgm stream=", Audio.get("_current_bgm"), " path ok=", ResourceLoader.exists("res://assets/audio/bgm/demo.mp3"))
	get_tree().quit(0)
