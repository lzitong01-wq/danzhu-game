extends Node2D
## 走廊主角 v1.12：用户 P1 抠图角色（72×222，6/4 帧，0.85x）。
## 走路改为“按位移距离推进帧”：每移动 WALK_PX_PER_FRAME 像素推进 1 帧，
## 脚落地帧（meta footstep_frames 0/3）触发浮尘；降低移动速度避免滑步。

const PX := preload("res://scripts/gameplay/px.gd")

## 走廊移动速度缩放（距离同步后仍显滑步，故比 FateConfig 430 略降）
const WALK_SPEED_SCALE := 0.45
## 每移动多少像素推进 1 帧（与 6 帧步幅/72px 宽角色匹配）
const WALK_PX_PER_FRAME := 10.0
const BOB_BY_FRAME: Array[float] = [0.0, -1.2, -2.2, 0.0, -1.2, -2.2]

## 当前水平速度（由 corridor.gd 读取并推进位置）
var velocity_x: float = 0.0
var facing: float = 1.0

var _sprite: Sprite2D = null
var _walk_tex: Texture2D = null
var _idle_tex: Texture2D = null
var _frame_h := FateConfig.PLAYER_FRAME_SIZE.y
var _frame_count := FateConfig.PLAYER_WALK_FRAMES
var _step_frames: Array[int] = [0, 3]
var _walk_frame := 0
var _walk_dist := 0.0
var _moving := false
var _t := 0.0
var _bob := 0.0
var _dust: Array = []
var _dust_timer := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
	_load_meta()
	_load_textures()
	if _walk_tex != null:
		_sprite = Sprite2D.new()
		_sprite.texture = _walk_tex
		_sprite.hframes = _frame_count
		_sprite.vframes = 1
		_sprite.frame = 0
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.scale = Vector2.ONE * FateConfig.PLAYER_SCALE
		_sprite.z_index = 6
		_frame_h = float(_walk_tex.get_height())
		_sprite.position = Vector2(0.0, -_frame_h * FateConfig.PLAYER_SCALE * 0.5)
		add_child(_sprite)
	queue_redraw()

## 读取 ui-dev 的脚步元数据（帧数 / 落地帧）
func _load_meta() -> void:
	var path := "res://assets/art/player_walk_meta.json"
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	_frame_count = maxi(1, int(d.get("frames", _frame_count)))
	_step_frames.clear()
	for v in d.get("footstep_frames", [0, 3]):
		_step_frames.append(int(v))
	if _step_frames.is_empty():
		_step_frames = [0, 3]

func _load_textures() -> void:
	if ResourceLoader.exists(FateConfig.PLAYER_WALK_SPRITE):
		var tex = load(FateConfig.PLAYER_WALK_SPRITE)
		if tex is Texture2D:
			_walk_tex = tex
	if ResourceLoader.exists(FateConfig.PLAYER_IDLE_SPRITE):
		var tex2 = load(FateConfig.PLAYER_IDLE_SPRITE)
		if tex2 is Texture2D:
			_idle_tex = tex2

## 每帧由 corridor.gd 调用：dir ∈ [-1,1]，内部做加速度/摩擦与“按距离”步行动画
func update_motion(dir: float, delta: float) -> void:
	var target := clampf(dir, -1.0, 1.0) * FateConfig.CORRIDOR_PLAYER_SPEED * WALK_SPEED_SCALE
	var accel := 2600.0 if absf(dir) > 0.01 else 2200.0
	velocity_x = move_toward(velocity_x, target, accel * delta)
	if absf(velocity_x) > 10.0:
		facing = signf(velocity_x)
	_moving = absf(velocity_x) > 15.0
	_t += delta
	if _sprite != null:
		_animate(delta)

func _animate(delta: float) -> void:
	var walk := _moving and _walk_tex != null
	if walk:
		_sprite.texture = _walk_tex
		_sprite.hframes = _frame_count
		# 按实际位移推进帧：走一步的位移与腿部步幅同步，避免滑步
		_walk_dist += absf(velocity_x) * delta
		while _walk_dist >= WALK_PX_PER_FRAME:
			_walk_dist -= WALK_PX_PER_FRAME
			var prev_frame := _walk_frame
			_walk_frame = (_walk_frame + 1) % maxi(_frame_count, 1)
			if _walk_frame != prev_frame and _step_frames.has(_walk_frame):
				_on_footstep()
		_sprite.frame = clampi(_walk_frame, 0, maxi(_frame_count - 1, 0))
		_bob = BOB_BY_FRAME[_walk_frame % BOB_BY_FRAME.size()]
	elif _idle_tex != null:
		_sprite.texture = _idle_tex
		_sprite.hframes = FateConfig.PLAYER_IDLE_FRAMES
		_walk_frame = 0
		_walk_dist = 0.0
		_sprite.frame = int(_t * 4.0) % maxi(FateConfig.PLAYER_IDLE_FRAMES, 1)
		_bob = sin(_t * 3.0) * 1.0
	_sprite.flip_h = facing < 0.0
	_sprite.position.y = -_frame_h * FateConfig.PLAYER_SCALE * 0.5 + _bob

## 落地帧触发浮尘（每步一次）
func _on_footstep() -> void:
	_dust.append({
		"pos": position + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-2.0, 2.0)),
		"vel": Vector2(-signf(velocity_x) * _rng.randf_range(25.0, 80.0), _rng.randf_range(-35.0, -10.0)),
		"life": 0.45,
		"max_life": 0.45,
	})
	_dust.append({
		"pos": position + Vector2(_rng.randf_range(-6.0, 6.0), 0.0),
		"vel": Vector2(-signf(velocity_x) * _rng.randf_range(10.0, 40.0), _rng.randf_range(-20.0, -6.0)),
		"life": 0.3,
		"max_life": 0.3,
	})

func _process(delta: float) -> void:
	if _sprite == null:
		queue_redraw()
	if _dust.is_empty():
		return
	var alive: Array = []
	for p in _dust:
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			continue
		p["pos"] = Vector2(p["pos"]) + Vector2(p["vel"]) * delta
		alive.append(p)
	_dust = alive
	queue_redraw()

func get_speed() -> float:
	return velocity_x

func _draw() -> void:
	# 浮尘粒子（像素方块）
	for p in _dust:
		var alpha := clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0) * 0.5
		PX.rect(self, Rect2(Vector2(p["pos"]) - position, Vector2(4.0, 4.0)), Color(0.62, 0.55, 0.45, alpha))
	# 贴图缺失时的程序化像素小人兜底
	if _sprite != null:
		return
	var bob := sin(_t * 3.6) * 2.0
	PX.disc(self, Vector2(0.0, 2.0), 20.0, Color(0.02, 0.0, 0.05, 0.35))
	var cloak := PackedVector2Array([
		Vector2(-20.0, bob), Vector2(-18.0, -34.0 + bob), Vector2(-10.0, -58.0 + bob),
		Vector2(0.0, -66.0 + bob), Vector2(10.0, -58.0 + bob), Vector2(18.0, -34.0 + bob),
		Vector2(20.0, bob),
	])
	draw_colored_polygon(cloak, Color(0.14, 0.09, 0.24))
	draw_polyline(cloak, Color(0.55, 0.45, 0.85, 0.45), 2.0)
	PX.disc(self, Vector2(0.0, -56.0 + bob), 14.0, Color(0.10, 0.06, 0.17))
	PX.ring(self, Vector2(0.0, -56.0 + bob), 14.0, Color(0.55, 0.45, 0.85, 0.7), 1)
	var glow := 0.55 + 0.35 * sin(_t * 4.0)
	PX.disc(self, Vector2(0.0, -30.0 + bob), 8.0, Color(0.55, 0.75, 1.0, 0.14 * glow))
	PX.rect(self, Rect2(-4.0, -34.0 + bob, 8.0, 8.0), Color(0.65, 0.82, 1.0, 0.95))
	PX.rect(self, Rect2(-4.0, -34.0 + bob, 4.0, 4.0), Color(1.0, 1.0, 1.0, 0.9))
	draw_line(Vector2(-6.0, -2.0), Vector2(-8.0, bob), Color(0.14, 0.09, 0.24), 4.0)
	draw_line(Vector2(6.0, -2.0), Vector2(8.0, bob), Color(0.14, 0.09, 0.24), 4.0)
