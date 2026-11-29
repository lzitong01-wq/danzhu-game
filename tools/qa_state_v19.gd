extends Node
## v1.9 GameState 行囊/快照/7发 逻辑自检
func _ready() -> void:
	GameState.start_new_run()
	GameState.meta_balls_normal = 5
	GameState.meta_balls_advanced = 2
	GameState.meta_balls_high = 1
	GameState.meta_cards = ["reflector", "shrinkcard"]
	GameState.selected_balls_normal = 2
	GameState.selected_balls_advanced = 1
	GameState.selected_cards = ["reflector"]
	GameState.prepare_level(1)
	print("[ST] after prepare lib=", GameState.library_normal, "/", GameState.library_advanced, "/", GameState.library_high,
		" meta=", GameState.meta_balls_normal, "/", GameState.meta_balls_advanced, "/", GameState.meta_balls_high,
		" pending=", GameState.pending_items, " meta_cards=", GameState.meta_cards,
		" shots=", GameState.level_shots_fired)
	# 7 发上限
	for i in 8:
		var info = GameState.take_next_ball()
		print("[ST] shot ", i + 1, " -> ", "OK" if not info.is_empty() else "BLOCKED", " fired=", GameState.level_shots_fired)
	# 关末：剩余球/道具进行囊
	GameState.finish_level(true)
	print("[ST] after finish meta=", GameState.meta_balls_normal, "/", GameState.meta_balls_advanced, "/", GameState.meta_balls_high,
		" meta_cards=", GameState.meta_cards, " lib=", GameState.library_normal, "/", GameState.library_advanced, "/", GameState.library_high,
		" pending=", GameState.pending_items, " coins=", GameState.coins)
	# 商店快照回滚
	GameState.mark_checkpoint(FateConfig.CHECKPOINT_SHOP)
	var coins_before = GameState.coins
	var meta_before = GameState.meta_balls_normal
	GameState.buy_item("shrinkcard")
	print("[ST] shop buy coins ", coins_before, "->", GameState.coins)
	GameState.save_game()
	GameState.load_save()
	print("[ST] reload checkpoint=", GameState.checkpoint, " coins=", GameState.coins, " (expect ", coins_before, ")")
	get_tree().quit(0)
