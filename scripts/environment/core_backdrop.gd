class_name CoreBackdrop
extends Node2D
## District 10, The Core: inside the Central Spire, the hall that holds
## SENTINEL. A vast cylindrical shaft lit from below by the core itself;
## the play layer stays black against it.
##
## Layers (screen space, on a background CanvasLayer, scrolled by hand):
##   the hall: near-black at the top, hot red-orange haze at the floor
##   the core: a white-hot column far away, ringed by server tiers, its
##     light breathing; SENTINEL's eye at the top of the column
##   server-rack walls at two depths: rack stacks with LED rows
##   gantries: catwalks on trusses, hanging cable bundles, pipe runs
##   near pillars and pipes, darker, passing quickly
##   fx: data pulses running down the cables, rising embers, a red scan
## Static layers are drawn once (cached) and only moved.

@export var size: Vector2 = Vector2(1280, 720)
@export var seed_value: int = 71
@export var top_color: Color = Color(0.1, 0.03, 0.04)
@export var glow_color: Color = Color(1.0, 0.36, 0.22)
@export var haze_color: Color = Color(0.62, 0.2, 0.17)
@export var core_color: Color = Color(1.0, 0.92, 0.85)
@export var red: Color = Color(1.0, 0.22, 0.16)

const SPAN := 2400.0

var _time: float = 0.0
var _cam := Vector2.ZERO
var _layers: Array = []   ## [node, depth, vertical factor]
var _core: Node2D
var _core_static: Node2D
var _core_top: Node2D
var _fx: Node2D
var _cables: Array = []   ## [layer index, PackedVector2Array]
var _embers: Array = []   ## [x, y, speed, size, phase]
var _specs: Array = []    ## [node, paint, tiled, bake resolution]
var _baked: Dictionary = {}   ## node -> [texture, offset, size]
## Bake region above and below the screen (generous; the result is cropped).
const BAKE_UP := 1200.0
const BAKE_DOWN := 1200.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_add_layer(_draw_hall, false, 0.5)
	_core = Node2D.new()
	_core.draw.connect(_draw_core.bind(_core))
	add_child(_core)
	_core_static = Node2D.new()
	_core_static.draw.connect(_paint_layer.bind(_core_static, _draw_core_static, false))
	_core.add_child(_core_static)
	_specs.append([_core_static, _draw_core_static, false, 1.0])
	_core_top = Node2D.new()
	_core_top.draw.connect(func() -> void:
		if _baked.has(_core_static):
			_draw_core_top(_core_top))
	_core.add_child(_core_top)
	_layers.append([_core, 0.04, 0.02])
	# Rack walls, far then nearer.
	for d in [[0.05, 0.3, 31], [0.11, 0.55, 32]]:
		var dark: float = d[1]
		var sd: int = d[2]
		_layers.append([_add_layer(func(c: Node2D) -> void: _draw_racks(c, dark, sd), true, 0.5 if sd == 31 else 1.0), d[0], 0.25])
	# Gantries with cables (cables recorded for the data pulses).
	_build_cables(rng, 3)
	_layers.append([_add_layer(func(c: Node2D) -> void: _draw_gantries(c, 0.72, 41), true), 0.2, 0.35])
	_layers.append([_add_layer(func(c: Node2D) -> void: _draw_pillars(c, 51), true), 0.38, 0.45])
	for i in 46:
		_embers.append([rng.randf_range(0, size.x), rng.randf_range(0, size.y), rng.randf_range(20, 70),
			rng.randf_range(1.0, 2.6), rng.randf_range(0, TAU)])
	_fx = Node2D.new()
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_bake_all.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		_cam = cam.get_screen_center_position()
	for l in _layers:
		var n: Node2D = l[0]
		n.position = Vector2(-fposmod(_cam.x * (l[1] as float), SPAN), -_cam.y * (l[1] as float) * (l[2] as float) * 4.0)
	# The core drifts slowly across and wraps (it is the hall's centre).
	_core.position.x = fposmod(size.x * 0.62 - _cam.x * 0.04 + 500.0, size.x + 1000.0) - 500.0
	_core.queue_redraw()
	_core_top.queue_redraw()
	_fx.queue_redraw()


## Baking isn't possible here. Drawn live, the full-detail layers cost
## hundreds of draw calls a frame, which slows a phone to single figures:
## outside headless runs, keep the soft far layers and drop the detailed
## ones instead.
func _bake_failed() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for sp in _specs:
		if not _baked.has(sp[0]) and (sp[3] as float) >= 1.0:
			(sp[0] as Node2D).visible = false


## A static layer: drawn live until it is baked, then as one texture.
func _add_layer(paint: Callable, tiled: bool, res: float = 1.0) -> Node2D:
	var n := Node2D.new()
	n.draw.connect(_paint_layer.bind(n, paint, tiled))
	add_child(n)
	_specs.append([n, paint, tiled, res])
	return n


func _paint_layer(n: Node2D, paint: Callable, tiled: bool) -> void:
	if _baked.has(n):
		var b: Array = _baked[n]
		n.draw_texture_rect(b[0], Rect2(b[1], b[2]), false)
		if tiled:
			n.draw_texture_rect(b[0], Rect2(b[1] + Vector2(SPAN, 0), b[2]), false)
		return
	# Live: one SPAN-wide tile twice so the wrap is seamless.
	for off: float in ([0.0, SPAN] if tiled else [0.0]):
		n.draw_set_transform(Vector2(off, 0))
		paint.call(n)
	n.draw_set_transform(Vector2.ZERO)


func _bake_all() -> void:
	for sp in _specs:
		var n: Node2D = sp[0]
		var tiled: bool = sp[2]
		var region := Rect2(-200, -BAKE_UP, SPAN + 400, size.y + BAKE_UP + BAKE_DOWN) if tiled else Rect2(Vector2.ZERO, size)
		if n == _core_static:
			region = Rect2(-480, -200, 960, size.y + 400)
		var b := await LayerBaker.bake(self, region, sp[1], sp[3])
		if not is_inside_tree():
			return
		if b.is_empty():
			_bake_failed()
			return
		_baked[n] = b
		n.material = LayerBaker.material()
		n.queue_redraw()
		if OS.is_debug_build() and OS.has_environment("HALCYON_BAKE_LOG"):
			print("baked layer: %s at %s" % [(b[0] as Texture2D).get_size(), b[1]])


## Darkened tone at a depth (0 = far, light; 1 = near, dark).
func _tone(k: float) -> Color:
	return haze_color.lerp(Color(0.05, 0.015, 0.02), k)


# --------------------------------------------------------------------------

func _draw_hall(n: Node2D) -> void:
	var steps := 24
	for i in steps:
		var a := float(i) / steps
		var b := float(i + 1) / steps
		var ca := top_color.lerp(haze_color, pow(a, 1.6)).lerp(glow_color, pow(maxf(a - 0.6, 0.0) / 0.4, 2.0) * 0.55)
		var cb := top_color.lerp(haze_color, pow(b, 1.6)).lerp(glow_color, pow(maxf(b - 0.6, 0.0) / 0.4, 2.0) * 0.55)
		Draw2D.polygon(n, PackedVector2Array([Vector2(0, a * size.y), Vector2(size.x, a * size.y),
			Vector2(size.x, b * size.y), Vector2(0, b * size.y)]), PackedColorArray([ca, ca, cb, cb]))
	# The shaft's curved far wall: faint vertical ribs bending with the drum.
	for i in 40:
		var u := (float(i) + 0.5) / 40.0
		var x := size.x * (0.5 + 0.5 * sin((u - 0.5) * PI))
		Draw2D.line(n, Vector2(x, 0), Vector2(x, size.y), Color(haze_color.lightened(0.1), 0.1), 2.0)
	for j in 7:
		var y := size.y * (0.08 + j * 0.11)
		Draw2D.line(n, Vector2(0, y), Vector2(size.x, y), Color(haze_color.lightened(0.15), 0.08), 1.0)


func _draw_core(n: Node2D) -> void:
	# The column: white-hot centre in a wide red bloom, with light rising
	# inside it. (The tiers and the eye's ring are the baked child layer;
	# the LEDs and the eye's core are drawn over it by _draw_core_top.)
	var breathe := 0.85 + 0.15 * sin(_time * 1.3)
	var h := size.y
	var top := -300.0
	for i in 6:
		var r := 420.0 - i * 60.0
		Draw2D.rect(n, Rect2(-r, top, r * 2.0, h + 600.0), Color(glow_color, 0.035 * breathe))
	Draw2D.rect(n, Rect2(-70, top, 140, h + 600.0), Color(glow_color.lightened(0.3), 0.5 * breathe))
	Draw2D.rect(n, Rect2(-40, top, 80, h + 600.0), Color(core_color, 0.8 * breathe))
	Draw2D.rect(n, Rect2(-18, top, 36, h + 600.0), Color(1, 1, 1, 0.95))
	for k in 5:
		var y := fposmod(h - _time * 160.0 - k * 190.0, h + 300.0) - 150.0
		Draw2D.rect(n, Rect2(-40, y, 80, 16), Color(1, 1, 1, 0.5))
	if not _baked.has(_core_static):
		_draw_core_static(n)
		_draw_core_top(n)


## Tiers curving round the column, rack faces, the eye's ring: static.
func _draw_core_static(n: Node2D) -> void:
	var h := size.y
	for t in 5:
		var y := h * (0.2 + t * 0.17)
		var rx := 300.0 + t * 30.0
		var ry := 38.0 + t * 4.0
		var band := 30.0
		var front := PackedVector2Array()
		for i in 41:
			var a := PI * float(i) / 40.0
			front.append(Vector2(cos(a) * rx, y + sin(a) * ry))
		for i in 41:
			var a := PI - PI * float(i) / 40.0
			front.append(Vector2(cos(a) * rx, y + band + sin(a) * ry))
		Draw2D.colored_polygon(n, front, _tone(0.62))
		var rim := PackedVector2Array()
		for i in 41:
			var a := PI * float(i) / 40.0
			rim.append(Vector2(cos(a) * rx, y + sin(a) * ry))
		Draw2D.polyline(n, rim, Color(glow_color.lightened(0.2), 0.62), 2.0)
		var lines := PackedVector2Array()
		for i in 28:
			var p := _led_pos(t, i) - Vector2(0, 6)
			p.y += 6.0
			lines.append(p)
			lines.append(p + Vector2(0, band - 8.0))
		Draw2D.multiline(n, lines, Color(0, 0, 0, 0.3), 1.0)
	var eye := Vector2(0, h * 0.06)
	Draw2D.circle(n, eye, 110.0, _tone(0.75))
	Draw2D.arc(n, eye, 110.0, 0, TAU, 64, Color(glow_color, 0.7), 3.0)
	var spokes := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		spokes.append(eye + Vector2(cos(a), sin(a)) * 80.0)
		spokes.append(eye + Vector2(cos(a), sin(a)) * 104.0)
	Draw2D.multiline(n, spokes, Color(glow_color, 0.4), 2.0)


## A tier's LED position (tier t, slot i) relative to the core.
func _led_pos(t: int, i: int) -> Vector2:
	var y := size.y * (0.2 + t * 0.17)
	var rx := 300.0 + t * 30.0
	var ry := 38.0 + t * 4.0
	var a := PI * (0.03 + 0.94 * float(i) / 27.0)
	return Vector2(cos(a) * rx, y + sin(a) * ry + 6.0)


## Blinking LEDs (all rects: one batch) and the eye's breathing core.
func _draw_core_top(n: Node2D) -> void:
	var breathe := 0.85 + 0.15 * sin(_time * 1.3)
	for t in 5:
		for i in 28:
			if fmod(float(i * 7 + t * 3) + _time * 2.0, 5.0) < 3.4:
				Draw2D.rect(n, Rect2(_led_pos(t, i) + Vector2(2, 6), Vector2(4, 2)), Color(core_color, 0.85) if i % 4 else Color(red, 0.95))
	var eye := Vector2(0, size.y * 0.06)
	Draw2D.circle(n, eye, 54.0, Color(red, 0.9 * breathe))
	Draw2D.circle(n, eye, 20.0, Color(1, 0.92, 0.88))


func _draw_racks(n: Node2D, darkness: float, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var col := _tone(darkness)
	var x := 0.0
	while x < SPAN:
		var w := rng.randf_range(80, 170)
		var top := size.y * rng.randf_range(0.42, 0.68)
		if rng.randf() < 0.35:
			x += w * 1.4  # A gap: the hall's glow shows through.
			continue
		# Cabinet doors: vertical seams.
		var cabs := int(w / 40.0)
		Draw2D.rect(n, Rect2(x, top, w, size.y - top + 40.0), col)
		# Rack units: thin horizontal seams and LED rows.
		var y := top + 10.0
		while y < size.y:
			Draw2D.line(n, Vector2(x + 4, y), Vector2(x + w - 4, y), Color(0, 0, 0, 0.25), 1.0)
			var leds := int(w / 14.0)
			for i in leds:
				if rng.randf() < 0.42:
					var lc := red if rng.randf() < 0.3 else core_color
					Draw2D.rect(n, Rect2(x + 8 + i * 13.0, y + 5.0, 4, 2), Color(lc, 0.35 + 0.4 * (1.0 - darkness)))
			y += rng.randf_range(16, 26)
		for c in cabs:
			var cx := x + w * float(c + 1) / float(cabs + 1)
			Draw2D.line(n, Vector2(cx, top + 4), Vector2(cx, size.y + 40), Color(0, 0, 0, 0.3), 1.0)
		# Lit top edge from the core's glow.
		Draw2D.line(n, Vector2(x, top), Vector2(x + w, top), Color(glow_color, 0.35 * (1.0 - darkness)), 2.0)
		x += w + rng.randf_range(6, 30)


func _build_cables(rng: RandomNumberGenerator, layer: int) -> void:
	var x := 0.0
	while x < SPAN:
		var span := rng.randf_range(260, 520)
		var y0 := size.y * rng.randf_range(0.22, 0.4)
		var sag := rng.randf_range(40, 110)
		var pts := PackedVector2Array()
		for i in 17:
			var u := float(i) / 16.0
			pts.append(Vector2(x + span * u, y0 + sag * 4.0 * u * (1.0 - u)))
		_cables.append([layer, pts])
		x += span + rng.randf_range(40, 260)


func _draw_gantries(n: Node2D, darkness: float, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var col := _tone(darkness)
	# Two catwalk levels on trusses, crossing the whole hall.
	for lv: float in [0.3, 0.58]:
		var y := size.y * lv
		Draw2D.rect(n, Rect2(0, y, SPAN, 10), col)
		Draw2D.line(n, Vector2(0, y - 22), Vector2(SPAN, y - 22), col, 2.0)
		var x := 0.0
		while x < SPAN:
			Draw2D.line(n, Vector2(x, y), Vector2(x, y - 22), col, 2.0)
			Draw2D.line(n, Vector2(x, y + 10), Vector2(x + 24, y + 30), col, 2.0)
			Draw2D.line(n, Vector2(x + 48, y + 10), Vector2(x + 24, y + 30), col, 2.0)
			x += 48.0
		Draw2D.line(n, Vector2(0, y + 30), Vector2(SPAN, y + 30), col, 3.0)
		Draw2D.line(n, Vector2(0, y), Vector2(SPAN, y), Color(glow_color, 0.25), 1.0)
		# Hangers up into the dark.
		x = rng.randf_range(0, 200)
		while x < SPAN:
			Draw2D.line(n, Vector2(x, y - 22), Vector2(x, -40), Color(col, 0.8), 2.0)
			x += rng.randf_range(300, 600)
	# Cable bundles.
	for c in _cables:
		var pts: PackedVector2Array = c[1]
		Draw2D.polyline(n, pts, col, 5.0)
		Draw2D.polyline(n, pts, Color(col.darkened(0.3), 1.0), 2.0)
	# Pipe runs low on the far wall.
	for k in 3:
		var py := size.y * (0.74 + k * 0.035)
		Draw2D.rect(n, Rect2(0, py, SPAN, 9.0 - k * 2.0), col)
		Draw2D.line(n, Vector2(0, py), Vector2(SPAN, py), Color(glow_color, 0.2), 1.0)
		var x := rng.randf_range(0, 120)
		while x < SPAN:
			Draw2D.rect(n, Rect2(x, py - 3, 10, 15 - k * 2), col.darkened(0.2))
			x += rng.randf_range(120, 260)


func _draw_pillars(n: Node2D, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var col := _tone(0.9)
	var x := rng.randf_range(100, 400)
	while x < SPAN:
		var w := rng.randf_range(50, 90)
		Draw2D.rect(n, Rect2(x, -80, w, size.y + 200), col)
		# Bolted flanges and a rim of glow on the core-facing side.
		var y := 20.0
		while y < size.y + 100:
			Draw2D.rect(n, Rect2(x - 6, y, w + 12, 10), col)
			y += rng.randf_range(110, 180)
		Draw2D.line(n, Vector2(x + w, -80), Vector2(x + w, size.y + 120), Color(glow_color, 0.28), 2.0)
		# A vertical pipe beside some pillars.
		if rng.randf() < 0.5:
			Draw2D.rect(n, Rect2(x + w + 16, -80, 16, size.y + 200), col)
		x += rng.randf_range(700, 1200)


func _draw_fx() -> void:
	# Data pulses running along the cable bundles toward the core.
	var g: Node2D = _layers[3][0]
	for i in _cables.size():
		var pts: PackedVector2Array = _cables[i][1]
		var k := fmod(_time * 0.35 + float(i) * 0.37, 1.0)
		var idx := k * (pts.size() - 1)
		var a := int(idx)
		var p := pts[a].lerp(pts[mini(a + 1, pts.size() - 1)], idx - a)
		for off in [0.0, SPAN]:
			var s: Vector2 = p + Vector2(off, 0) + g.position
			if s.x > -20 and s.x < size.x + 20:
				Draw2D.rect(_fx, Rect2(s - Vector2(5, 5), Vector2(10, 10)), Color(red, 0.25))
				Draw2D.rect(_fx, Rect2(s - Vector2(2.5, 2.5), Vector2(5, 5)), Color(1, 0.85, 0.8, 0.95))
	# Embers rising off the floor's heat.
	for e in _embers:
		var y: float = fposmod(e[1] - _time * e[2], size.y + 40.0) - 20.0
		var x: float = e[0] + sin(_time * 0.8 + e[4]) * 14.0
		var a := clampf(y / size.y, 0.0, 1.0)
		var r: float = e[3]
		Draw2D.rect(_fx, Rect2(x - r, y - r, r * 2.0, r * 2.0), Color(glow_color.lightened(0.3), 0.5 * a))
	# A slow red scan sweeping the hall every 9 s.
	var sweep := fmod(_time, 9.0) / 2.2
	if sweep < 1.0:
		var sx := lerpf(-60.0, size.x + 60.0, sweep)
		Draw2D.rect(_fx, Rect2(sx - 40, 0, 80, size.y), Color(red, 0.05))
		Draw2D.line(_fx, Vector2(sx, 0), Vector2(sx, size.y), Color(red, 0.35), 2.0)
