extends SceneTree

## 字体字符完整性检查
## 用途：扫描 scripts/ 下所有 .gd 与 scenes/ 下所有 .tscn，
## 找出「会被渲染但字体没有字形」的字符（会显示成空白方框）。
##
## 运行：godot --headless --path . --script tools/check_glyphs.gd
## 退出后看控制台输出，有 MISS 就说明该换字符了。

const SCAN_DIRS := ["scripts", "scenes"]
const FONTS := [
	"res://assets/fonts/FateBody.ttf",
	"res://assets/fonts/FateTitle.ttf",
]

## 这些区间的字符视为「安全」（ASCII / 汉字 / 中文标点 / 全角）
func _is_expected(cp: int) -> bool:
	if cp < 128:
		return true
	if cp >= 0x4E00 and cp <= 0x9FFF:
		return true
	if cp >= 0x3000 and cp <= 0x303F:
		return true
	if cp >= 0xFF00 and cp <= 0xFFEF:
		return true
	return false

func _collect_files(dir: String, exts: Array, out: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if name.begins_with("."):
			name = d.get_next()
			continue
		var full := dir.path_join(name)
		if d.current_is_dir():
			_collect_files(full, exts, out)
		else:
			for e in exts:
				if name.ends_with(String(e)):
					out.append(full)
					break
		name = d.get_next()
	d.list_dir_end()

func _initialize() -> void:
	var files: Array = []
	for dir in SCAN_DIRS:
		_collect_files(dir, [".gd", ".tscn", ".tres"], files)
	print("=== 字体字符检查 ===")
	print("扫描文件: ", files.size(), " 个")

	# 载入字体
	var fonts: Array = []
	for path in FONTS:
		var p := String(path)
		if not ResourceLoader.exists(p):
			continue
		var f = load(p)
		if f is Font:
			fonts.append(f)
			print("  字体: ", p.get_file(), " (", (f as Font).get_font_name(), ")")
	if fonts.is_empty():
		print("FAIL 没有可用字体")
		quit(1)
		return

	# 收集所有「可疑字符」及其出现位置
	var hits := {}   # cp -> Array[String] "file:line"
	for f in files:
		var path := String(f)
		var text := FileAccess.get_file_as_string(path)
		if text == "":
			continue
		var lines := text.split("\n")
		for li in lines.size():
			var line := String(lines[li])
			for ci in line.length():
				var cp := line.unicode_at(ci)
				if _is_expected(cp):
					continue
				if not hits.has(cp):
					hits[cp] = []
				var locs: Array = hits[cp]
				if locs.size() < 3:
					locs.append("%s:%d" % [path, li + 1])

	# 逐个字符检查是否有字形
	var missing: Array = []
	var ok_count := 0
	for cp in hits.keys():
		var has := true
		for f in fonts:
			if not (f as Font).has_char(int(cp)):
				has = false
				break
		if has:
			ok_count += 1
		else:
			missing.append(cp)

	print("")
	print("特殊字符（非 ASCII/汉字/中文标点）: ", hits.size(), " 种")
	print("  字体支持: ", ok_count, " 种")
	print("  缺字形  : ", missing.size(), " 种")
	print("")

	if missing.is_empty():
		print("PASS 全部字符都有字形，不会出现方框")
		print("RESULT ok")
		quit(0)
		return

	missing.sort()
	for cp in missing:
		var c := char(int(cp))
		var locs: Array = hits[cp]
		print("MISS  U+%04X  [%s]  出现 %d 处:" % [int(cp), c, locs.size()])
		for l in locs:
			print("        ", l)
	print("")
	print("RESULT failed=%d" % missing.size())
	print("修法：把上面这些字符换成字体里已有的等价字符（如 × → ×、◆ 等），")
	print("      或用 PX.rect 之类画图形代替文字。")
	quit(1)
