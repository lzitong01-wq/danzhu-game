extends SceneTree

## 生成 itch.io 封面图 630x500
## 从主菜单截图裁切：保留左侧标题 + 按钮 + 右侧角色剪影

func _initialize() -> void:
	var src := "res://docs/screenshots_v113/v113_01_main_menu.png"
	var abs_path := ProjectSettings.globalize_path(src)
	var img := Image.load_from_file(abs_path)
	if img == null:
		print("FAIL 无法加载 ", abs_path)
		quit(1)
		return
	print("原图: ", img.get_width(), "x", img.get_height())

	# 目标比例 630/500 = 1.26
	# 原图 1280x720 = 1.778（更宽）→ 按高度算裁切宽度：720 * 1.26 = 907
	var crop_w := int(round(img.get_height() * 630.0 / 500.0))
	print("裁切宽度: ", crop_w)

	# 左侧裁切（保留标题与按钮）
	var cropped := img.get_region(Rect2i(0, 0, crop_w, img.get_height()))
	cropped.resize(630, 500, Image.INTERPOLATE_LANCZOS)

	var out := "res://docs/itch_cover.png"
	cropped.save_png(ProjectSettings.globalize_path(out))
	print("已保存: ", out, " → ", cropped.get_width(), "x", cropped.get_height())

	# 另做一张「弹珠台 + 重力反转」的封面（更突出 SHIFT 玩法）
	var src2 := "res://docs/screenshots_v113/v113_04_gravity_up.png"
	var img2 := Image.load_from_file(ProjectSettings.globalize_path(src2))
	if img2 != null:
		# 弹珠台在右侧，裁切靠右区域
		var cw := int(round(img2.get_height() * 630.0 / 500.0))
		var x0: int = clampi(img2.get_width() - cw, 0, img2.get_width() - cw)
		var cropped2 := img2.get_region(Rect2i(x0, 0, cw, img2.get_height()))
		cropped2.resize(630, 500, Image.INTERPOLATE_LANCZOS)
		var out2 := "res://docs/itch_cover_board.png"
		cropped2.save_png(ProjectSettings.globalize_path(out2))
		print("已保存: ", out2, " → ", cropped2.get_width(), "x", cropped2.get_height())

	print("RESULT done")
	quit(0)
