extends SceneTree

## 生成 itch 页面横幅 1280x400
## 做法：搭一个 1280x720 的布局（内容居中在 y=160~560），截图后裁切中间 400 高

var _frame := 0
var _stage := 0

const W := 1280
const H := 720
const BANNER_H := 400

func _initialize() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.022, 0.075)
	bg.size = Vector2(W, H)
	root.add_child(bg)

	# 左侧：主菜单截图（取左半边，含标题区）
	var left := TextureRect.new()
	var tex_l := ImageTexture.create_from_image(_load_crop(
		"res://docs/screenshots_v113/v113_01_main_menu.png",
		Rect2i(0, 0, 640, 720), Vector2i(640, 720)))
	if tex_l != null:
		left.texture = tex_l
	left.position = Vector2(0, 0)
	left.size = Vector2(640, H)
	left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(left)

	# 右侧：弹珠台截图（取右半边，含立柱与 SHIFT 按钮）
	var right := TextureRect.new()
	var tex_r := ImageTexture.create_from_image(_load_crop(
		"res://docs/screenshots_v113/v113_04_gravity_up.png",
		Rect2i(400, 60, 880, 660), Vector2i(880, 660)))
	if tex_r != null:
		right.texture = tex_r
	right.position = Vector2(640, 0)
	right.size = Vector2(640, H)
	right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(right)

	# 中间渐变遮罩（左暗右亮，让文字可读）
	var grad := Gradient.new()
	grad.set_color(0, Color(0.035, 0.022, 0.075, 0.965))
	grad.set_color(1, Color(0.035, 0.022, 0.075, 0.15))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = W
	gt.height = H
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	var veil := TextureRect.new()
	veil.texture = gt
	veil.position = Vector2.ZERO
	veil.size = Vector2(W, H)
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(veil)

	# 顶部与底部暗角
	var top_shade := ColorRect.new()
	top_shade.color = Color(0.02, 0.01, 0.04, 0.55)
	top_shade.position = Vector2(0, 0)
	top_shade.size = Vector2(W, 120)
	root.add_child(top_shade)

	var bot_shade := ColorRect.new()
	bot_shade.color = Color(0.02, 0.01, 0.04, 0.65)
	bot_shade.position = Vector2(0, H - 140)
	bot_shade.size = Vector2(W, 140)
	root.add_child(bot_shade)

	# 标题
	var title_font = load("res://assets/fonts/FateTitle.ttf")
	var body_font = load("res://assets/fonts/FateBody.ttf")

	var title := Label.new()
	title.text = "！？珠珠？！"
	title.position = Vector2(70, 210)
	title.size = Vector2(760, 110)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if title_font != null:
		title.add_theme_font_override("font", title_font)
	title.add_theme_font_size_override("font_size", 82)
	title.add_theme_color_override("font_color", Color(0.96, 0.85, 0.55))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 4)
	root.add_child(title)

	var sub := Label.new()
	sub.text = "命运回廊 · 弹珠试炼"
	sub.position = Vector2(74, 320)
	sub.size = Vector2(700, 46)
	if body_font != null:
		sub.add_theme_font_override("font", body_font)
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_color", Color(0.82, 0.86, 0.95))
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	sub.add_theme_constant_override("shadow_offset_x", 2)
	sub.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(sub)

	# SHIFT 标签
	var tag := Label.new()
	tag.text = "SHIFT 反转重力  ·  像素弹珠肉鸽"
	tag.position = Vector2(74, 372)
	tag.size = Vector2(760, 40)
	if body_font != null:
		tag.add_theme_font_override("font", body_font)
	tag.add_theme_font_size_override("font_size", 22)
	tag.add_theme_color_override("font_color", Color(0.55, 0.85, 0.95))
	root.add_child(tag)

	# 右下角 jam 标识
	var badge := Label.new()
	badge.text = "GitHub Game Off 2026"
	badge.position = Vector2(W - 420, 515)
	badge.size = Vector2(390, 34)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if body_font != null:
		badge.add_theme_font_override("font", body_font)
	badge.add_theme_font_size_override("font_size", 20)
	badge.add_theme_color_override("font_color", Color(0.72, 0.74, 0.82))
	root.add_child(badge)

func _load_crop(path: String, rect: Rect2i, target: Vector2i) -> Image:
	var abs_path := ProjectSettings.globalize_path(path)
	var img := Image.load_from_file(abs_path)
	if img == null:
		push_warning("无法加载 " + abs_path)
		return null
	var r := Rect2i(
		clampi(rect.position.x, 0, img.get_width() - 1),
		clampi(rect.position.y, 0, img.get_height() - 1),
		0, 0)
	r.size.x = clampi(rect.size.x, 1, img.get_width() - r.position.x)
	r.size.y = clampi(rect.size.y, 1, img.get_height() - r.position.y)
	var out := img.get_region(r)
	out.resize(target.x, target.y, Image.INTERPOLATE_LANCZOS)
	return out

func _process(_d: float) -> bool:
	_frame += 1
	if _frame == 40:
		var img := root.get_texture().get_image()
		# 裁切中间 400 高
		var y0 := (img.get_height() - BANNER_H) / 2
		var cropped := img.get_region(Rect2i(0, y0, img.get_width(), BANNER_H))
		cropped.save_png(ProjectSettings.globalize_path("res://docs/itch_banner.png"))
		print("SHOT docs/itch_banner.png → ", cropped.get_width(), "x", cropped.get_height())
		print("RESULT done")
		return true
	return false
