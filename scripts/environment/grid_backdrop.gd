class_name GridBackdrop
extends Node2D
## The Grid (District 07): inside SENTINEL's network. Drawn in screen space
## on a background CanvasLayer and scrolled by the camera by hand:
##   a void falling from indigo to black with a magenta horizon,
##   a perspective floor grid running to the vanishing point,
##   a vast ring far away with a WHITE core (the system is watching, and
##   it is not red: foreshadowing, never explained),
##   slowly turning wireframe monoliths at three depths,
##   columns of falling data.

@export var size: Vector2 = Vector2(1280, 720)
@export var horizon_y: float = 0.62
@export var top_color: Color = Color(0.01, 0.01, 0.04)
@export var mid_color: Color = Color(0.06, 0.03, 0.16)
@export var horizon_color: Color = Color(0.9, 0.25, 0.8)
@export var line_color: Color = Color(0.35, 0.95, 1.0)
@export var seed_value: int = 7

var _time: float = 0.0
var _cam := Vector2.ZERO
var _monos: Array = []   ## [x, y, depth, w, h, spin, phase]
var _rain: Array = []    ## [x, depth, speed, len, phase]


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 26:
		var depth := rng.randf_range(0.05, 0.35)
		_monos.append([rng.randf_range(0.0, 4000.0), rng.randf_range(0.12, 0.6), depth,
			rng.randf_range(30, 90) * (0.4 + depth * 2.0), rng.randf_range(60, 220) * (0.4 + depth * 2.0),
			rng.randf_range(-0.4, 0.4), rng.randf() * TAU])
	for i in 40:
		_rain.append([rng.randf_range(0.0, 3000.0), rng.randf_range(0.05, 0.25), rng.randf_range(80, 260),
			rng.randf_range(40, 160), rng.randf() * 10.0])


func _process(delta: float) -> void:
	_time += delta
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		_cam = cam.get_screen_center_position()
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var hy := h * horizon_y
	# Void.
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, hy), Vector2(0, hy)]),
		PackedColorArray([top_color, top_color, mid_color, mid_color]))
	draw_polygon(PackedVector2Array([Vector2(0, hy), Vector2(w, hy), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color(horizon_color, 0.35), Color(horizon_color, 0.35), top_color, top_color]))
	for i in 6:
		draw_rect(Rect2(0, hy - 4.0 - i * 6.0, w, 6.0), Color(horizon_color, 0.05 * (6 - i)))
	_draw_rain(w, hy)
	_draw_ring(w, hy)
	for m in _monos:
		_draw_mono(m, w, hy)
	_draw_floor(w, h, hy)


func _draw_ring(w: float, hy: float) -> void:
	var c := Vector2(w * 0.5 - fposmod(_cam.x * 0.01, 2400.0) + 300.0, hy - 150.0 - _cam.y * 0.01)
	var pulse := 0.5 + 0.5 * sin(_time * 1.3)
	for i in 5:
		var r := 70.0 + i * 34.0
		draw_arc(c, r, _time * (0.2 + i * 0.07) * (1 if i % 2 == 0 else -1), _time * 0.2 + TAU * 0.8, 48,
			Color(line_color, 0.12 + 0.04 * (4 - i)), 2.0, true)
	draw_circle(c, 58.0, Color(1, 1, 1, 0.05 + 0.04 * pulse))
	draw_circle(c, 26.0, Color(1, 1, 1, 0.15 + 0.1 * pulse))
	draw_circle(c, 11.0, Color(1, 1, 1, 0.85))


func _draw_mono(m: Array, w: float, hy: float) -> void:
	var depth: float = m[2]
	var span := w + 600.0
	var x := fposmod(m[0] - _cam.x * depth, span) - 300.0
	var y: float = hy * (m[1] as float) + 120.0 - _cam.y * depth * 0.5
	var mw: float = m[3]
	var mh: float = m[4]
	var t: float = _time * (m[5] as float) + (m[6] as float)
	# A box turning about its vertical axis: front + back faces, projected.
	var c1 := cos(t)
	var s1 := sin(t)
	var pts: Array[Vector2] = []
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var px: float = corner.x * mw * 0.5
		var pz: float = corner.y * mw * 0.5
		pts.append(Vector2(px * c1 - pz * s1, (px * s1 + pz * c1) * 0.25))
	var a := 0.2 + depth * 1.2
	var col := Color(line_color, a)
	var dim := Color(line_color, a * 0.35)
	for i in 4:
		var p0 := Vector2(x, y) + pts[i]
		var p1 := Vector2(x, y) + pts[(i + 1) % 4]
		draw_line(p0 - Vector2(0, mh), p1 - Vector2(0, mh), col, 1.5)
		draw_line(p0, p1, dim, 1.0)
		draw_line(p0, p0 - Vector2(0, mh), col if pts[i].y > 0.0 else dim, 1.0)
	draw_rect(Rect2(x - mw * 0.3, y - mh * 0.9, mw * 0.6, mh * 0.8), Color(line_color, a * 0.05))


func _draw_rain(w: float, hy: float) -> void:
	for r in _rain:
		var depth: float = r[1]
		var x := fposmod(r[0] - _cam.x * depth, w + 200.0) - 100.0
		var y := fposmod(_time * (r[2] as float) + (r[4] as float) * 100.0, hy + 200.0) - 100.0
		var ln: float = r[3]
		for k in 6:
			var yy := y - k * ln / 6.0
			draw_rect(Rect2(x, yy, 3, ln / 9.0), Color(line_color, (0.35 - k * 0.05) * (0.5 + depth * 2.0)))


func _draw_floor(w: float, h: float, hy: float) -> void:
	var vp := Vector2(w * 0.5, hy)
	var spacing := 90.0
	var off := fposmod(_cam.x * 0.6, spacing)
	for i in range(-14, 16):
		var bx := w * 0.5 + i * spacing * 2.4 - off * 2.4
		draw_line(vp, Vector2(bx, h + 40.0), Color(line_color, 0.16), 1.0)
	var z := fposmod(_time * 0.25, 1.0)
	for i in 9:
		var k := (float(i) + z) / 9.0
		var yy := hy + (h - hy) * k * k
		draw_line(Vector2(0, yy), Vector2(w, yy), Color(line_color, 0.05 + 0.18 * k), 1.0)
	draw_line(Vector2(0, hy), Vector2(w, hy), Color(horizon_color, 0.7), 2.0)
