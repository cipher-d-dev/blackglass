class_name ArchiveBackdrop
extends Node2D
## District 07, The Archive: SENTINEL's memory of Halcyon, rebuilt from
## millions of camera frames. Bone-white void; the only colours are
## SENTINEL red and the white eye. Kael is the one black thing in it.
##
## Layers (screen space, on a background CanvasLayer, scrolled by hand):
##   the void: pale grey at the top (keeps the HUD readable) to white
##   the city hanging upside down overhead, dissolving into points
##   a vast eye far away, watching (white core, dark rings)
##   half-scanned buildings at three depths: slice stacks with chunks
##     missing, dissolving into dot clouds at the top
##   drifting camera frames, some with a red scan box
##   memory sweeps: a red scan line crossing, a pale line scrubbing down
## Static layers are drawn once (cached) and only moved.

@export var size: Vector2 = Vector2(1280, 720)
@export var seed_value: int = 7
@export var ink: Color = Color(0.16, 0.16, 0.18)
@export var red: Color = Color(0.86, 0.12, 0.1)

const SPAN := 2600.0

var _time: float = 0.0
var _cam := Vector2.ZERO
var _layers: Array = []  ## [node, depth, vertical factor]
var _fx: Node2D
var _frames: Array = []  ## [x, y, depth, w, h, has_box, drift]


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var sky := Node2D.new()
	sky.draw.connect(_draw_void.bind(sky))
	add_child(sky)
	var eye := Node2D.new()
	eye.draw.connect(_draw_eye.bind(eye))
	add_child(eye)
	_layers.append([eye, 0.01, 0.02])
	# Upside-down city overhead: two depths.
	for d in [[0.03, 0.55, 11], [0.08, 0.75, 12]]:
		var n := Node2D.new()
		n.draw.connect(_tiled.bind(n, _draw_hanging.bind(n, d[1], d[2])))
		add_child(n)
		_layers.append([n, d[0], 0.05])
	# Scanned buildings rising from below the horizon: far to near.
	for d in [[0.06, 0.28, 21, 0.62], [0.14, 0.45, 22, 0.7], [0.28, 0.7, 23, 0.8]]:
		var n := Node2D.new()
		n.draw.connect(_tiled.bind(n, _draw_scanned.bind(n, d[1], d[2], d[3])))
		add_child(n)
		_layers.append([n, d[0], 0.3])
	for i in 14:
		_frames.append([rng.randf_range(0, SPAN), rng.randf_range(0.12, 0.7) * size.y, rng.randf_range(0.04, 0.2),
			rng.randf_range(70, 150), rng.randf_range(44, 90), rng.randf() < 0.45, rng.randf_range(-6, 6)])
	_fx = Node2D.new()
	_fx.draw.connect(_draw_fx)
	add_child(_fx)


func _process(delta: float) -> void:
	_time += delta
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		_cam = cam.get_screen_center_position()
	for l in _layers:
		var n: Node2D = l[0]
		n.position = Vector2(-fposmod(_cam.x * (l[1] as float), SPAN), -_cam.y * (l[1] as float) * (l[2] as float) * 4.0)
	_fx.queue_redraw()


# --------------------------------------------------------------------------

## Draw one SPAN-wide tile twice so the wrap is seamless.
func _tiled(n: Node2D, fn: Callable) -> void:
	for off in [0.0, SPAN]:
		n.draw_set_transform(Vector2(off, 0))
		fn.call()
	n.draw_set_transform(Vector2.ZERO)


func _draw_void(n: Node2D) -> void:
	var w := size.x
	var h := size.y
	var top := Color(0.62, 0.61, 0.6)
	var mid := Color(0.9, 0.895, 0.88)
	var low := Color(0.965, 0.96, 0.95)
	var bot := Color(0.86, 0.855, 0.84)
	n.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.35), Vector2(0, h * 0.35)]),
		PackedColorArray([top, top, mid, mid]))
	n.draw_polygon(PackedVector2Array([Vector2(0, h * 0.35), Vector2(w, h * 0.35), Vector2(w, h * 0.72), Vector2(0, h * 0.72)]),
		PackedColorArray([mid, mid, low, low]))
	n.draw_polygon(PackedVector2Array([Vector2(0, h * 0.72), Vector2(w, h * 0.72), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([low, low, bot, bot]))
	# Horizon: a single fine line, the floor of the memory.
	n.draw_line(Vector2(0, h * 0.72), Vector2(w, h * 0.72), Color(ink, 0.25), 1.0)


func _draw_eye(n: Node2D) -> void:
	for k in 2:
		var c := Vector2(size.x * 0.7 + k * SPAN, size.y * 0.4)
		for i in 5:
			var r := 150.0 + i * 46.0 + i * i * 6.0
			n.draw_arc(c, r, 0, TAU, 128, Color(ink, 0.05 + 0.012 * (4 - i)), 1.0, true)
		# Bezel ticks.
		for t in 120:
			var a := TAU * t / 120.0
			var r0 := 140.0
			var r1 := r0 + (14.0 if t % 10 == 0 else 6.0)
			n.draw_line(c + Vector2.from_angle(a) * r0, c + Vector2.from_angle(a) * r1, Color(ink, 0.2), 1.0)
		# Iris: radial fibres from the pupil out, like a lens iris / a human eye.
		n.draw_circle(c, 120.0, Color(ink, 0.06))
		for t in 160:
			var a := TAU * t / 160.0 + sin(t * 1.7) * 0.02
			var r0 := 40.0
			var r1 := 112.0 - absf(sin(t * 2.3)) * 18.0
			n.draw_line(c + Vector2.from_angle(a) * r0, c + Vector2.from_angle(a) * r1, Color(ink, 0.08 + 0.06 * absf(sin(t * 0.9))), 1.0)
		n.draw_arc(c, 118.0, 0, TAU, 96, Color(ink, 0.3), 2.0, true)
		# Aperture blades around a white pupil: the core is white, not red.
		for b in 8:
			var a0 := TAU * b / 8.0
			n.draw_line(c + Vector2.from_angle(a0) * 40.0, c + Vector2.from_angle(a0 + 0.9) * 28.0, Color(ink, 0.35), 1.5)
		n.draw_circle(c, 32.0, Color(1, 1, 1, 1))
		n.draw_arc(c, 32.0, 0, TAU, 64, Color(ink, 0.45), 2.0, true)
		n.draw_circle(c, 6.0, Color(ink, 0.15))


func _draw_hanging(n: Node2D, alpha: float, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + sd
	var x := 0.0
	var col := Color(ink, 0.42 * alpha)
	while x < SPAN:
		var bw := rng.randf_range(50, 150) * (0.6 + alpha * 0.6)
		var bh := rng.randf_range(60, 210) * (0.5 + alpha * 0.7)
		var bx := x
		var w2 := bw if bx + bw <= SPAN else SPAN - bx
		# Solid from the top, slices below, then points.
		n.draw_rect(Rect2(bx, 0, w2, bh * 0.55), col)
		var y := bh * 0.55
		while y < bh:
			var gap := rng.randf() < 0.2
			if not gap:
				n.draw_line(Vector2(bx, y), Vector2(bx + w2, y), col, 1.0)
			y += 4.0 + (y - bh * 0.55) * 0.08
		for i in int(w2 * 0.25):
			var py := bh + absf(rng.randfn(0.0, 26.0))
			n.draw_rect(Rect2(bx + rng.randf() * w2, py, 2, 2), Color(col, col.a * (1.0 - (py - bh) / 90.0)))
		# Lit windows, upside down: pale dashes.
		for r in int(bh * 0.5 / 14.0):
			for c in int(w2 / 14.0):
				if rng.randf() < 0.25:
					n.draw_rect(Rect2(bx + 4 + c * 14, 6 + r * 14, 6, 3), Color(1, 1, 1, 0.35 * alpha))
		x += bw + rng.randf_range(-10, 40)


func _draw_scanned(n: Node2D, alpha: float, sd: int, base_k: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 17 + sd
	var base := size.y * base_k + 80.0
	# Aerial perspective: nearer = darker and more detailed.
	var tone := lerpf(0.9, 0.66, alpha)
	var face := Color(tone, tone, tone + 0.012)
	var detail := Color(ink, 0.1 + alpha * 0.22)
	var void_c := Color(0.93, 0.925, 0.915)
	var x := rng.randf_range(0, 120)
	while x < SPAN:
		var bw := rng.randf_range(90, 230) * (0.55 + alpha * 0.7)
		var bh := rng.randf_range(200, 520) * (0.45 + alpha * 0.8)
		if x + bw > SPAN - 20.0:
			break
		var done := rng.randf_range(0.45, 0.9)  # How much of it is scanned in.
		var solid_top := base - bh * done
		var top := base - bh
		# The scanned part: a real facade.
		n.draw_rect(Rect2(x, solid_top, bw, base - solid_top), face)
		var fl := 16.0 + alpha * 8.0
		var fy := solid_top + fl
		var cols := int(bw / (12.0 + alpha * 6.0))
		var kind := rng.randi_range(0, 2)
		while fy < base:
			n.draw_line(Vector2(x, fy), Vector2(x + bw, fy), Color(detail, detail.a * 0.6), 1.0)
			for c in cols:
				var wx := x + 4.0 + c * (bw - 8.0) / cols
				var ww := (bw - 8.0) / cols - 4.0
				if kind == 0 and rng.randf() < 0.85:
					n.draw_rect(Rect2(wx, fy - fl + 4.0, ww, fl * 0.5), Color(detail, detail.a * 0.8))
				elif kind == 1 and c % 2 == 0:
					n.draw_rect(Rect2(wx, fy - fl + 2.0, ww * 0.6, fl - 4.0), Color(detail, detail.a * 0.6))
			fy += fl
		if kind == 2:
			# Curtain wall: long vertical mullions instead of windows.
			var mx := x + 6.0
			while mx < x + bw:
				n.draw_line(Vector2(mx, solid_top), Vector2(mx, base), Color(detail, detail.a * 0.7), 1.0)
				mx += 9.0
		# Edges, and a roof lip where the scan has finished.
		n.draw_line(Vector2(x, solid_top), Vector2(x, base), Color(ink, 0.15 + alpha * 0.2), 1.0)
		n.draw_line(Vector2(x + bw, solid_top), Vector2(x + bw, base), Color(ink, 0.15 + alpha * 0.2), 1.0)
		# The scan front: slices stepping up out of the solid part.
		var sy := solid_top
		var row := 0
		while sy > solid_top - 60.0 and sy > top:
			var a := x
			while a < x + bw:
				var run := rng.randf_range(10, bw * 0.5)
				var e := minf(a + run, x + bw)
				if rng.randf() > 0.25 + row * 0.07:
					n.draw_line(Vector2(a, sy), Vector2(e, sy), face.darkened(0.08), 2.0)
				a = e + rng.randf_range(2, 14)
			sy -= 5.0
			row += 1
		# The unscanned rest: wireframe and a cloud of points.
		n.draw_polyline(PackedVector2Array([Vector2(x, solid_top), Vector2(x, top), Vector2(x + bw, top), Vector2(x + bw, solid_top)]),
			Color(ink, 0.1 + alpha * 0.12), 1.0)
		for i in int(bw * (solid_top - top) / 220.0):
			var py := lerpf(solid_top - 50.0, top, pow(rng.randf(), 1.4))
			n.draw_rect(Rect2(x + rng.randf() * bw, py, 2, 2), Color(ink, 0.2 + alpha * 0.25))
		# Missing tiles in the facade.
		for i in rng.randi_range(0, 3):
			var cw := rng.randf_range(14, 40) * (0.6 + alpha)
			var ch := rng.randf_range(14, 50) * (0.6 + alpha)
			var cx := x + rng.randf_range(0, bw - cw)
			var cy := rng.randf_range(solid_top + 10.0, base - ch)
			n.draw_rect(Rect2(cx, cy, cw, ch), void_c)
			n.draw_rect(Rect2(cx, cy, cw, ch), Color(ink, 0.12), false, 1.0)
		# Survey tag.
		if rng.randf() < 0.35:
			n.draw_line(Vector2(x + bw + 4, top), Vector2(x + bw + 22, top - 10), Color(ink, 0.25), 1.0)
			n.draw_rect(Rect2(x + bw + 22, top - 14, 30, 7), Color(ink, 0.2))
		x += bw + rng.randf_range(10, 110) * (1.2 - alpha * 0.6)


func _draw_fx() -> void:
	var w := size.x
	var h := size.y
	# Drifting camera frames: corner brackets, a timestamp tick, maybe a box.
	for f in _frames:
		var depth: float = f[2]
		var fx := fposmod(f[0] - _cam.x * depth + _time * (f[6] as float), w + 300.0) - 150.0
		var fy: float = f[1] - _cam.y * depth * 0.4
		var fw: float = f[3]
		var fh: float = f[4]
		var c := Color(ink, 0.18 + depth)
		var L := 10.0
		for corner: Vector2 in [Vector2(0, 0), Vector2(fw, 0), Vector2(0, fh), Vector2(fw, fh)]:
			var p: Vector2 = Vector2(fx, fy) + corner
			var sx := 1.0 if corner.x == 0.0 else -1.0
			var sy := 1.0 if corner.y == 0.0 else -1.0
			_fx.draw_line(p, p + Vector2(sx * L, 0), c, 1.0)
			_fx.draw_line(p, p + Vector2(0, sy * L), c, 1.0)
		_fx.draw_rect(Rect2(fx + 4, fy + fh - 8, 18, 3), Color(c, c.a * 0.7))
		if f[5]:
			var on := fmod(_time + (f[0] as float), 2.0) < 1.6
			if on:
				_fx.draw_rect(Rect2(fx + fw * 0.38, fy + fh * 0.22, fw * 0.24, fh * 0.34), Color(red, 0.55), false, 1.0)
	# Red memory sweep: a vertical line crossing every few seconds.
	var k := fmod(_time, 7.0) / 7.0
	var sx2 := lerpf(-80.0, w + 80.0, k)
	_fx.draw_rect(Rect2(sx2 - 60, 0, 60, h), Color(red, 0.035))
	_fx.draw_line(Vector2(sx2, 0), Vector2(sx2, h), Color(red, 0.35), 1.0)
	# Pale scrub line down the screen.
	var sy2 := fmod(_time * 90.0, h + 200.0) - 100.0
	_fx.draw_line(Vector2(0, sy2), Vector2(w, sy2), Color(1, 1, 1, 0.5), 2.0)
	_fx.draw_rect(Rect2(0, sy2 - 30, w, 30), Color(1, 1, 1, 0.08))
