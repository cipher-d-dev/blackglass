class_name EpilogueFilm
extends CanvasLayer
## The epilogue after Level 10's failsafe: the short film that tells the
## player the story's point has landed.
##   1. The morning after. The Spire's red eye goes dark; power comes back
##      district by district and the big screen shows Hale's order.
##   2. A roof edge. Kael (his real mocap, sitting) watches the sun come up.
##      One drone rises over the edge with a white eye, and types:
##      THANK YOU, COURIER. / NOW OPERATING INDEPENDENTLY.
##   3. (After the title card, which the caller shows.) A credits roll.
## Drawn in a 1280x720 virtual frame scaled to cover the screen. Tapping
## during the credits speeds them up.

const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const DroneVisualScript := preload("res://scripts/enemies/drone_visual.gd")
const W := 1280.0
const H := 720.0
const CYAN := Color(0.45, 0.92, 1.0)
const CREDITS := [
	["", "HALCYON"],
	["A GAME BY", "CIPHER-D-DEV"],
	["MADE FOR", "THE MAVULY HACKATHON"],
	["ENGINE", "GODOT ENGINE"],
	["MOTION CAPTURE", "MIXAMO"],
	["TYPE", "CHAKRA PETCH  ·  COURIER PRIME"],
	["SOUND AND MUSIC", "ORIGINAL, SYNTHESIZED IN CODE"],
	["", "THANK YOU FOR PLAYING"],
]
const CREDIT_STEP := 130.0

@export var hale_lines: PackedStringArray = ["ORDER 0417 · FESTIVAL", "AUTHORISED · DIR. HALE"]

var _stage: Control
var _world: Node2D
var _fade: ColorRect
var _shot: int = 0          # 0 black, 1 city, 2 roof, 3 credits
var _t: float = 0.0         # time in the current shot
var _power: float = 0.0     # 0..1 sweep of lights coming back
var _eye: float = 1.0       # the Spire's red eye
var _zoom: float = 1.0      # slow push-in on the roof shot
var _far: Array = []        # [x, w, h]
var _mid: Array = []        # [x, w, h, windows]
var _near: Array = []       # [x, w, h, windows, roof detail]
var _birds: Array = []      # [x, y, speed, phase]
var _credits_y: float = 0.0
var _credit_speed: float = 1.0
var _kael: SilhouetteModel
var _drone: Node2D
var _sky_night: GradientTexture2D
var _sky_day: GradientTexture2D
var _haze: GradientTexture2D
var _glow: GradientTexture2D


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_stage = Control.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.draw.connect(_draw_stage)
	_stage.gui_input.connect(_on_input)
	add_child(_stage)
	_world = Node2D.new()
	_stage.add_child(_world)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func _build() -> void:
	_sky_night = _vgrad([Color(0.04, 0.06, 0.14), Color(0.2, 0.19, 0.33), Color(0.58, 0.37, 0.42), Color(0.95, 0.58, 0.4)], [0.0, 0.45, 0.76, 1.0])
	_sky_day = _vgrad([Color(0.22, 0.36, 0.58), Color(0.5, 0.56, 0.72), Color(0.92, 0.72, 0.64), Color(1.0, 0.85, 0.64)], [0.0, 0.48, 0.78, 1.0])
	_haze = _vgrad([Color(1, 0.8, 0.68, 0.0), Color(1, 0.8, 0.68, 1.0)], [0.0, 1.0])
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.22, 1.0])
	_glow = GradientTexture2D.new()
	_glow.gradient = g
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 256
	_glow.height = 256
	var rng := RandomNumberGenerator.new()
	rng.seed = 1017
	var x := -40.0
	while x < W + 300.0:
		var w := rng.randf_range(36, 100)
		_far.append([x, w, rng.randf_range(60, 200)])
		x += w + rng.randf_range(0, 8)
	x = -60.0
	while x < W + 400.0:
		var w := rng.randf_range(60, 130)
		var h := rng.randf_range(160, 300)
		_mid.append([x, w, h, _windows(rng, x, w, h, 0.28)])
		x += w + rng.randf_range(4, 30)
	x = -80.0
	while x < W + 500.0:
		var w := rng.randf_range(90, 170)
		var h := rng.randf_range(120, 280)
		if _near.size() == 2:
			w = 220.0   # the block that carries the big screen
			h = 200.0
		_near.append([x, w, h, _windows(rng, x, w, h, 0.5), 0 if _near.size() == 2 else rng.randi() % 5])
		x += w + rng.randf_range(8, 26)
	for i in 6:
		_birds.append([rng.randf_range(-200, 300), rng.randf_range(150, 300), rng.randf_range(34, 50), rng.randf() * TAU])


## Lit-window slots for a block, each with the power level that lights it
## (the sweep runs left to right).
func _windows(rng: RandomNumberGenerator, x: float, w: float, h: float, chance: float) -> Array:
	var wins: Array = []
	var wy := H - h + 20.0
	while wy < H - 10.0:
		var wx := x + 10.0
		while wx < x + w - 14.0:
			if rng.randf() < chance:
				wins.append([Vector2(wx, wy), clampf((wx + 80.0) / (W + 480.0) + rng.randf_range(-0.05, 0.05), 0.0, 1.0)])
			wx += 13.0
		wy += 16.0
	return wins


func _vgrad(cols: Array, offs: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray(cols)
	g.offsets = PackedFloat32Array(offs)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 4
	t.height = 256
	return t


func _on_input(e: InputEvent) -> void:
	var pressed := (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed) \
		or (e is InputEventMouseButton and (e as InputEventMouseButton).pressed)
	if pressed and _shot == 3:
		_credit_speed = 4.0


func _process(delta: float) -> void:
	_t += delta
	_world.transform = _xform()
	if _shot == 3:
		_credits_y -= 58.0 * _credit_speed * delta
	_stage.queue_redraw()


## Virtual frame -> screen, with the push-in about the roof edge.
func _xform() -> Transform2D:
	var vs := _stage.get_viewport_rect().size
	var s := maxf(vs.x / W, vs.y / H)
	var pivot := Vector2(700, 520)
	var origin := (vs - Vector2(W, H) * s) * 0.5 + s * (pivot - pivot * _zoom)
	return Transform2D(0.0, Vector2.ONE * s * _zoom, 0.0, origin)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _fade_to(a: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", a, time)
	await tw.finished


## Shots 1 and 2. Awaitable; ends on black.
func play() -> void:
	# 1. The morning after.
	_shot = 1
	_t = 0.0
	_fade_to(0.0, 1.6)
	var eye := create_tween()
	eye.tween_interval(1.4)
	eye.tween_property(self, "_eye", 0.0, 1.0)
	var pw := create_tween()
	pw.tween_interval(2.6)
	pw.tween_property(self, "_power", 1.0, 4.8).set_trans(Tween.TRANS_SINE)
	await _wait(2.8)
	Audio.music(true)
	Audio.theme(true)
	await _wait(5.6)
	await _fade_to(1.0, 1.0)

	# 2. The roof edge.
	_shot = 2
	_t = 0.0
	_zoom = 1.0
	_kael = SilhouetteModel.new()
	_kael.start_clip = "sit_pose"
	_kael.res_scale = 3.0
	_kael.rim_color = Color(1.0, 0.72, 0.48, 0.9)
	_kael.position = Vector2(676, 536)
	_kael.scale = Vector2.ONE * 3.2
	_kael.hips_anchor = Vector2(0, -6)
	_world.add_child(_kael)
	var push := create_tween().set_trans(Tween.TRANS_SINE)
	push.tween_property(self, "_zoom", 1.07, 18.0)
	await _wait(0.2)
	await _fade_to(0.0, 1.4)
	await _wait(2.4)
	_drone = DroneVisualScript.new() as Node2D
	_drone.set(&"eye_color", Color(1, 1, 1))
	_drone.set(&"beam_enabled", false)
	_drone.set(&"auto_sweep", false)
	_drone.scale = Vector2.ONE * 1.5
	_drone.position = Vector2(930, 900)
	_world.add_child(_drone)
	var up := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	up.tween_property(_drone, "position", Vector2(905, 360), 3.4)
	await _wait(3.8)
	var l1 := _line("THANK YOU, COURIER.", Vector2(905, 250))
	await _wait(3.4)
	l1.queue_free()
	var l2 := _line("NOW OPERATING INDEPENDENTLY.", Vector2(905, 250))
	await _wait(3.8)
	var away := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	away.tween_property(_drone, "position", Vector2(1150, -140), 2.6)
	await _wait(1.2)
	l2.queue_free()
	await _wait(2.0)
	await _fade_to(1.0, 1.6)
	_kael.queue_free()
	_drone.queue_free()
	_shot = 0
	await _wait(0.4)


## The credits roll on black. Awaitable.
func roll_credits() -> void:
	_shot = 3
	_t = 0.0
	_credits_y = H + 40.0
	_fade.color.a = 0.0
	# Stop with the last line held in the middle of the screen.
	var end_y := H * 0.5 - float(CREDITS.size() - 1) * CREDIT_STEP - 20.0
	while _credits_y > end_y:
		await get_tree().process_frame
	_credits_y = end_y
	_shot = 4
	await _wait(2.4 / _credit_speed)
	await _fade_to(1.0, 0.8)


func _line(text: String, at: Vector2) -> SystemText:
	var t := SystemText.new()
	t.autostart = true
	t.font_size = 30
	t.text = text
	t.position = at
	_world.add_child(t)
	return t


# ---------------------------------------------------------------- drawing

func _draw_stage() -> void:
	var vs := _stage.get_viewport_rect().size
	_stage.draw_rect(Rect2(Vector2.ZERO, vs), Color.BLACK)
	_stage.draw_set_transform_matrix(_xform())
	match _shot:
		1:
			_draw_city()
		2:
			_draw_roof()
		3, 4:
			_draw_credits()
	_stage.draw_set_transform_matrix(Transform2D.IDENTITY)


## Dawn sky: night fading to morning by `k`, a soft sun glow, cloud streaks
## lit from below, a few birds.
func _sky(k: float, sun: Vector2, sun_r: float) -> void:
	var r := Rect2(-80, -80, W + 160, H + 160)
	_stage.draw_texture_rect(_sky_night, r, false)
	_stage.draw_texture_rect(_sky_day, r, false, Color(1, 1, 1, k))
	_stage.draw_texture_rect(_glow, Rect2(sun - Vector2.ONE * sun_r * 9.0, Vector2.ONE * sun_r * 18.0), false, Color(1.0, 0.78, 0.5, 0.35))
	_stage.draw_texture_rect(_glow, Rect2(sun - Vector2.ONE * sun_r * 3.0, Vector2.ONE * sun_r * 6.0), false, Color(1.0, 0.9, 0.7, 0.55))
	_stage.draw_circle(sun, sun_r, Color(1.0, 0.95, 0.84))
	var drift := _t * 6.0
	for c: Array in [[120.0, 170.0, 420.0], [620.0, 120.0, 300.0], [900.0, 250.0, 520.0], [300.0, 330.0, 360.0]]:
		var cx: float = fposmod(c[0] + drift, W + 600.0) - 300.0
		var cy: float = c[1]
		var cw: float = c[2]
		_stage.draw_rect(Rect2(cx, cy, cw, 5), Color(1.0, 0.86, 0.78, 0.22 + 0.1 * k))
		_stage.draw_rect(Rect2(cx + cw * 0.15, cy + 6, cw * 0.6, 3), Color(1.0, 0.7, 0.55, 0.18 + 0.1 * k))
	for b in _birds:
		var bx: float = fposmod(b[0] + _t * b[2], W + 400.0) - 200.0
		var by: float = b[1] + sin(_t * 0.8 + b[3]) * 6.0
		var flap := sin(_t * 9.0 + b[3]) * 4.0
		var bc := Color(0.1, 0.09, 0.13, 0.8)
		_stage.draw_line(Vector2(bx - 7, by - flap), Vector2(bx, by), bc, 1.6)
		_stage.draw_line(Vector2(bx, by), Vector2(bx + 7, by - flap), bc, 1.6)


func _block_windows(wins: Array, dx: float, alpha: float) -> void:
	for wv in wins:
		if _power >= wv[1]:
			var p: Vector2 = wv[0]
			var warm := fmod(p.x * 0.37 + p.y * 0.11, 1.0) < 0.4
			var c := Color(1.0, 0.8, 0.5, alpha) if warm else Color(0.72, 0.9, 1.0, alpha * 0.9)
			# A brief flicker as each one comes on.
			var age := (_power - float(wv[1])) * 20.0
			if age < 1.0 and fmod(age * 7.0, 1.0) < 0.5:
				continue
			_stage.draw_rect(Rect2(p.x + dx, p.y, 6, 7), c)


func _draw_city() -> void:
	var k := clampf(_t / 9.0, 0.0, 1.0) * 0.6
	var pan := -26.0 * _t
	var sun := Vector2(960, 600 - 70.0 * k)
	_sky(k, sun, 30.0)
	# Far skyline in the haze.
	var far_c := Color(0.42, 0.33, 0.42).lerp(Color(0.62, 0.52, 0.58), k)
	for b in _far:
		_stage.draw_rect(Rect2(b[0] + pan * 0.25, H - 150.0 - b[2], b[1], b[2] + 150.0), far_c)
	_stage.draw_texture_rect(_haze, Rect2(-80, 430, W + 160, 200), false, Color(1, 1, 1, 0.35))
	# The Central Spire, its red eye going out.
	var sx := 610.0 + pan * 0.4
	var spire_c := Color(0.25, 0.2, 0.28).lerp(Color(0.38, 0.32, 0.4), k)
	_stage.draw_colored_polygon(PackedVector2Array([Vector2(sx - 56, H), Vector2(sx - 30, 300), Vector2(sx - 18, 230),
		Vector2(sx - 5, 120), Vector2(sx + 5, 120), Vector2(sx + 18, 230), Vector2(sx + 30, 300), Vector2(sx + 56, H)]), spire_c)
	for ty: float in [300.0, 380.0, 470.0]:
		var hw := 30.0 + (ty - 300.0) * 0.14
		_stage.draw_rect(Rect2(sx - hw - 6, ty, (hw + 6) * 2.0, 6), spire_c.darkened(0.15))
	_stage.draw_line(Vector2(sx + 4, 122), Vector2(sx + 4, H), Color(1, 0.8, 0.6, 0.18 + 0.2 * k), 2.0)
	_stage.draw_line(Vector2(sx, 120), Vector2(sx, 60), spire_c, 2.0)
	if _eye > 0.01:
		var flick := 1.0 if _eye > 0.4 else (1.0 if fmod(_t * 13.0, 1.0) < 0.6 else 0.3)
		_stage.draw_texture_rect(_glow, Rect2(Vector2(sx, 210) - Vector2(60, 60), Vector2(120, 120)), false, Color(1, 0.2, 0.15, 0.6 * _eye * flick))
		_stage.draw_circle(Vector2(sx, 210), 8.0, Color(1, 0.3, 0.2, _eye * flick))
	else:
		_stage.draw_circle(Vector2(sx, 210), 8.0, Color(0.12, 0.1, 0.13))
	# Mid blocks.
	var mid_c := Color(0.16, 0.13, 0.2).lerp(Color(0.24, 0.2, 0.27), k)
	for b in _mid:
		var bx: float = b[0] + pan * 0.6
		_stage.draw_rect(Rect2(bx, H - b[2], b[1], b[2]), mid_c)
		_stage.draw_rect(Rect2(bx + b[1] - 3, H - b[2], 3, b[2]), Color(1, 0.7, 0.5, 0.12 + 0.12 * k))
		_block_windows(b[3], pan * 0.6, 0.55)
	_stage.draw_texture_rect(_haze, Rect2(-80, 560, W + 160, 160), false, Color(1, 1, 1, 0.12))
	# Near blocks, black, with roof gear and a warm sun-side edge.
	var near_c := Color(0.035, 0.035, 0.055)
	for i in _near.size():
		var b: Array = _near[i]
		var bx: float = b[0] + pan
		var bw: float = b[1]
		var top: float = H - float(b[2])
		_stage.draw_rect(Rect2(bx, top, bw, b[2]), near_c)
		_stage.draw_rect(Rect2(bx - 3, top - 6, bw + 6, 6), near_c)
		match int(b[4]):
			1:
				_stage.draw_rect(Rect2(bx + bw * 0.6, top - 40, 30, 26), near_c)
				_stage.draw_rect(Rect2(bx + bw * 0.6 + 4, top - 14, 3, 10), near_c)
				_stage.draw_rect(Rect2(bx + bw * 0.6 + 23, top - 14, 3, 10), near_c)
			2:
				_stage.draw_line(Vector2(bx + bw * 0.3, top - 6), Vector2(bx + bw * 0.3, top - 70), near_c, 3.0)
				if fmod(_t + i, 2.0) < 1.0:
					_stage.draw_circle(Vector2(bx + bw * 0.3, top - 72), 3.0, Color(1, 0.3, 0.2, 0.9))
			3:
				_stage.draw_rect(Rect2(bx + 16, top - 34, bw * 0.5, 28), near_c)
			4:
				_stage.draw_rect(Rect2(bx + bw - 50, top - 20, 34, 14), near_c)
		_stage.draw_rect(Rect2(bx + bw - 2, top - 6, 2, b[2] + 6), Color(1, 0.72, 0.5, 0.35 + 0.25 * k))
		_block_windows(b[3], pan, 0.9)
	# The big screen, on its block: dark, then Hale's order.
	var host: Array = _near[2]
	var hx: float = host[0] + pan
	var htop: float = H - float(host[2])
	var sb := Rect2(hx + 10, htop - 128, 200, 92)
	_stage.draw_rect(Rect2(sb.position.x + 34, sb.end.y, 6, 36), near_c)
	_stage.draw_rect(Rect2(sb.end.x - 40, sb.end.y, 6, 36), near_c)
	_stage.draw_rect(sb.grow(6), near_c)
	if _power > 0.12:
		var on := clampf((_power - 0.12) * 8.0, 0.0, 1.0)
		_stage.draw_rect(sb, Color(0.24, 0.05, 0.05, on))
		_stage.draw_texture_rect(_glow, sb.grow(60), false, Color(1, 0.3, 0.25, 0.18 * on))
		var line: String = hale_lines[int(_t / 1.8) % hale_lines.size()] if not hale_lines.is_empty() else ""
		_stage.draw_string(FONT_BOLD, sb.position + Vector2(0, 54), line, HORIZONTAL_ALIGNMENT_CENTER, sb.size.x, 17, Color(1, 0.6, 0.5, on))
		for yy in range(0, int(sb.size.y), 3):
			_stage.draw_rect(Rect2(sb.position.x, sb.position.y + yy, sb.size.x, 1), Color(0, 0, 0, 0.22))
	# Caption.
	var a := clampf((_t - 1.0) / 1.0, 0.0, 1.0) * clampf((8.2 - _t) / 0.8, 0.0, 1.0)
	_stage.draw_string(FONT_MED, Vector2(72, 90), "THE MORNING AFTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1, 0.92 * a))
	_stage.draw_rect(Rect2(72, 104, 80, 2), Color(1, 0.82, 0.6, 0.9 * a))
	_stage.draw_string(FONT_MED, Vector2(72, 134), "POWER RETURNING  ·  DISTRICT BY DISTRICT", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.7 * a))


func _draw_roof() -> void:
	var k := 0.8 + 0.2 * clampf(_t / 16.0, 0.0, 1.0)
	var sun := Vector2(1010, 470 - 24.0 * clampf(_t / 16.0, 0.0, 1.0))
	_sky(k, sun, 34.0)
	# The city far below, lit, in the morning haze.
	var far_c := Color(0.6, 0.5, 0.56)
	for b in _far:
		_stage.draw_rect(Rect2(b[0] * 0.8 + 60, 600 - float(b[2]) * 0.45, b[1] * 0.8, 200), far_c)
	_stage.draw_colored_polygon(PackedVector2Array([Vector2(372, 640), Vector2(386, 360), Vector2(394, 300),
		Vector2(398, 300), Vector2(406, 360), Vector2(420, 640)]), Color(0.46, 0.38, 0.46))
	_stage.draw_circle(Vector2(396, 330), 3.0, Color(0.2, 0.17, 0.22))
	_stage.draw_texture_rect(_haze, Rect2(-80, 480, W + 160, 170), false, Color(1, 1, 1, 0.45))
	var mid_c := Color(0.3, 0.24, 0.32)
	for b in _mid:
		var bx: float = float(b[0]) * 0.7 + 200.0
		var h: float = float(b[2]) * 0.5
		_stage.draw_rect(Rect2(bx, 680 - h, float(b[1]) * 0.7, h + 60), mid_c)
		_stage.draw_rect(Rect2(bx + float(b[1]) * 0.7 - 2, 680 - h, 2, h), Color(1, 0.75, 0.55, 0.3))
	_stage.draw_texture_rect(_haze, Rect2(-80, 600, W + 160, 140), false, Color(1, 1, 1, 0.25))
	# The roof he sits on: solid black, a parapet, a vent and a mast.
	var roof := Color(0.012, 0.014, 0.02)
	_stage.draw_rect(Rect2(-200, 540, 900, 400), roof)
	_stage.draw_rect(Rect2(-200, 528, 904, 14), roof)
	_stage.draw_rect(Rect2(90, 462, 110, 68), roof)
	_stage.draw_rect(Rect2(80, 454, 130, 10), roof)
	for v in 4:
		_stage.draw_rect(Rect2(100 + v * 26, 474, 16, 3), Color(1, 0.75, 0.5, 0.12))
	_stage.draw_rect(Rect2(300, 300, 5, 230), roof)
	_stage.draw_line(Vector2(302, 340), Vector2(268, 306), roof, 3.0)
	_stage.draw_line(Vector2(302, 340), Vector2(336, 306), roof, 3.0)
	if fmod(_t, 1.8) < 0.9:
		_stage.draw_texture_rect(_glow, Rect2(Vector2(302, 297) - Vector2(14, 14), Vector2(28, 28)), false, Color(1, 0.4, 0.3, 0.8))
	# Sun on the parapet's edge.
	_stage.draw_rect(Rect2(-200, 528, 904, 2), Color(1.0, 0.76, 0.52, 0.6))
	_stage.draw_rect(Rect2(702, 528, 2, 400), Color(1.0, 0.76, 0.52, 0.45))
	# The white eye's light.
	if _drone != null and is_instance_valid(_drone):
		_stage.draw_texture_rect(_glow, Rect2(_drone.position - Vector2(70, 60), Vector2(140, 140)), false, Color(1, 1, 1, 0.22))


func _draw_credits() -> void:
	_stage.draw_rect(Rect2(-W, -H, W * 3, H * 3), Color.BLACK)
	var y := _credits_y
	for i in CREDITS.size():
		var cap: String = CREDITS[i][0]
		var name: String = CREDITS[i][1]
		# Lines fade in from the bottom and out at the top.
		var a := clampf((H - 40.0 - y) / 120.0, 0.0, 1.0) * clampf((y - 40.0) / 120.0, 0.0, 1.0)
		if i == CREDITS.size() - 1:
			a = clampf((H - 40.0 - y) / 120.0, 0.0, 1.0)
		if cap != "":
			_stage.draw_string(FONT_MED, Vector2(0, y), cap, HORIZONTAL_ALIGNMENT_CENTER, W, 15, Color(CYAN, 0.8 * a))
			_stage.draw_string(FONT_BOLD, Vector2(0, y + 38), name, HORIZONTAL_ALIGNMENT_CENTER, W, 30, Color(0.95, 0.97, 1.0, a))
		else:
			_stage.draw_string(FONT_BOLD, Vector2(0, y + 26), name, HORIZONTAL_ALIGNMENT_CENTER, W, 42, Color(0.95, 0.97, 1.0, a))
			if i == CREDITS.size() - 1:
				# The white eye, once more.
				_stage.draw_texture_rect(_glow, Rect2(Vector2(W * 0.5, y + 74) - Vector2(30, 30), Vector2(60, 60)), false, Color(1, 1, 1, 0.5 * a))
				_stage.draw_circle(Vector2(W * 0.5, y + 74), 4.0, Color(1, 1, 1, a))
		y += CREDIT_STEP
