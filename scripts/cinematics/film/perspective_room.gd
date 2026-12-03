class_name PerspectiveRoom
extends Node2D
## One-point-perspective server hall: a tall back window onto the burning
## city, rows of server racks down both walls (unit seams, vents, blinking
## LED columns, patch cables), cable trays and light panels on the ceiling,
## a raised tile floor with reflections, a terminal (PROJECT BLACKGLASS),
## haze from the window, dust and sparks from a damaged panel.
## Static parts draw once; lights/sparks/alarm draw on a dynamic layer.

const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")

@export var size: Vector2 = Vector2(1280, 720)
## Back wall rectangle (the window), in local pixels.
@export var back: Rect2 = Rect2(420, 170, 440, 300)
@export var wall_color: Color = Color(0.03, 0.04, 0.06)
@export var window_top: Color = Color(0.55, 0.25, 0.18)
@export var window_bottom: Color = Color(1.0, 0.55, 0.3)
@export var strip_color: Color = Color(0.45, 0.9, 1.0, 0.8)
@export var mullions: int = 4
## Terminal screen text (empty = no terminal).
@export var terminal_text: String = "PROJECT BLACKGLASS"
@export var terminal_side: float = 1.0
## Terminal progress bar 0..1 (the film can animate it).
var terminal_progress: float = 1.0
## 0..1 red searchlight sweeping across the window (animated by the film).
var alarm: float = 0.0
var sweep: float = 0.0
var _time: float = 0.0
var _dyn: Node2D
var _leds: Array = []          # [pos, size, color, rate, phase]
var _sparks: Array = []        # [pos, vel, life]
var _spark_src: Vector2
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 5
	_dyn = Node2D.new()
	_dyn.draw.connect(_draw_dynamic)
	add_child(_dyn)
	_spark_src = Vector2(size.x * 0.27, size.y * 0.09)


func _process(delta: float) -> void:
	_time += delta
	# Sparks: bursts from the damaged ceiling panel.
	if _rng.randf() < delta * 2.5:
		for i in _rng.randi_range(4, 10):
			_sparks.append([_spark_src, Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-40, 60)), _rng.randf_range(0.4, 0.9)])
	for s in _sparks:
		s[1] = (s[1] as Vector2) + Vector2(0, 520) * delta
		s[0] = (s[0] as Vector2) + (s[1] as Vector2) * delta
		s[2] = float(s[2]) - delta
	_sparks = _sparks.filter(func(s: Array) -> bool: return float(s[2]) > 0.0)
	_dyn.queue_redraw()


# Perspective helpers: lerp a point from the frame edge toward the back rect.
func _wall_pt(side: float, t: float, v: float) -> Vector2:
	# side -1 left wall, +1 right; t 0 (front) .. 1 (back); v 0 (top) .. 1 (floor)
	var b := back
	var x := lerpf(0.0 if side < 0 else size.x, b.position.x if side < 0 else b.end.x, t)
	var top := lerpf(0.0, b.position.y, t)
	var bot := lerpf(size.y, b.end.y, t)
	return Vector2(x, lerpf(top, bot, v))


func _floor_pt(u: float, t: float) -> Vector2:
	# u 0 (left) .. 1 (right), t 0 front .. 1 back.
	var l := Vector2(0.0, size.y).lerp(Vector2(back.position.x, back.end.y), t)
	var r := Vector2(size.x, size.y).lerp(back.end, t)
	return l.lerp(r, u)


func _ceil_pt(u: float, t: float) -> Vector2:
	var l := Vector2.ZERO.lerp(back.position, t)
	var r := Vector2(size.x, 0).lerp(Vector2(back.end.x, back.position.y), t)
	return l.lerp(r, u)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c, d]), col)


func _draw() -> void:
	_leds.clear()
	var w := size.x
	var h := size.y
	var b := back
	var wall := wall_color
	# Shells: ceiling, floor, walls.
	_quad(Vector2.ZERO, Vector2(w, 0), Vector2(b.end.x, b.position.y), b.position, wall.lightened(0.02))
	_quad(Vector2(0, h), Vector2(w, h), b.end, Vector2(b.position.x, b.end.y), wall.lightened(0.04))
	_quad(Vector2.ZERO, b.position, Vector2(b.position.x, b.end.y), Vector2(0, h), wall)
	_quad(Vector2(w, 0), Vector2(w, h), b.end, Vector2(b.end.x, b.position.y), wall)

	_draw_window()

	# Floor: raised tiles converging, with the window's glow reflected.
	for i in 13:
		var u := float(i) / 12.0
		draw_line(_floor_pt(u, 0.0), _floor_pt(u, 1.0), Color(1, 1, 1, 0.05), 1.0)
	var t := 0.0
	var step := 0.18
	for i in 12:
		draw_line(_floor_pt(0, t), _floor_pt(1, t), Color(1, 1, 1, 0.05), 1.0)
		t += step
		step *= 0.8
	var refl := PackedVector2Array([Vector2(b.position.x, b.end.y), Vector2(b.end.x, b.end.y), Vector2(b.end.x + 260, h), Vector2(b.position.x - 260, h)])
	draw_polygon(refl, PackedColorArray([Color(window_bottom, 0.4), Color(window_bottom, 0.4), Color(window_bottom, 0.0), Color(window_bottom, 0.0)]))
	for i in mullions + 1:
		var mx := b.position.x + b.size.x * float(i) / float(mullions)
		draw_line(Vector2(mx, b.end.y), Vector2(lerpf(mx, w * 0.5, -0.6), h), Color(0.02, 0.02, 0.03, 0.6), 3.0)

	# Ceiling: cable trays, light panels (one dead), a hanging cable bundle.
	for k in 4:
		var tt := 0.12 + 0.22 * float(k)
		var a := _ceil_pt(0.25, tt)
		var c := _ceil_pt(0.75, tt)
		var a2 := _ceil_pt(0.25, tt + 0.07)
		var c2 := _ceil_pt(0.75, tt + 0.07)
		_quad(a, c, c2, a2, Color(0.9, 0.97, 1.0, 0.55 if k != 1 else 0.06))
		_quad(a, c, c2, a2, Color(strip_color, 0.12))
	for side in [-1.0, 1.0]:
		var u0 := 0.08 if side < 0 else 0.86
		var p0 := _ceil_pt(u0, 0.0) + Vector2(0, 34)
		var p1 := _ceil_pt(u0, 1.0) + Vector2(0, 6)
		var p0b := _ceil_pt(u0 + 0.06, 0.0) + Vector2(0, 34)
		var p1b := _ceil_pt(u0 + 0.06, 1.0) + Vector2(0, 6)
		_quad(p0, p0b, p1b, p1, Color(0.06, 0.07, 0.09))
		for j in 10:
			var tj := float(j) / 10.0
			draw_line(p0.lerp(p1, tj), p0b.lerp(p1b, tj), Color(0.12, 0.13, 0.16), 1.0 + 2.0 * (1.0 - tj))
	# Hanging loose cables near the damaged panel.
	for j in 4:
		var top := _spark_src + Vector2(float(j) * 9.0 - 14.0, 0)
		var pts := PackedVector2Array()
		for q in 9:
			var k := float(q) / 8.0
			pts.append(top + Vector2(sin(k * 3.0 + float(j)) * 12.0 * k, k * (90.0 + 30.0 * float(j))))
		draw_polyline(pts, Color(0.02, 0.02, 0.03), 3.0)
	_quad(_spark_src + Vector2(-40, -8), _spark_src + Vector2(40, -8), _spark_src + Vector2(30, 8), _spark_src + Vector2(-34, 10), Color(0.01, 0.01, 0.015))

	# Racks: both walls, each a front face in perspective with unit seams,
	# vents, LED columns (registered for the dynamic layer) and patch cables.
	for side in [-1.0, 1.0]:
		var k := 0
		var tt := 0.02
		while tt < 0.92:
			var t1 := tt + 0.1 * (1.0 - tt * 0.5)
			_rack(side, tt, t1, k)
			tt = t1 + 0.025 * (1.0 - tt)
			k += 1

	if terminal_text != "":
		_terminal()

	# Haze: soft light pouring in from the window.
	var c0 := b.get_center()
	for i in 6:
		var s := 1.0 + float(i) * 0.35
		var r := Rect2(c0 - b.size * s * 0.5, b.size * s)
		draw_rect(r, Color(window_bottom, 0.035))
	draw_polygon(PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), Vector2(b.end.x + 360, h), Vector2(b.position.x - 360, h)]),
		PackedColorArray([Color(window_bottom, 0.07), Color(window_bottom, 0.07), Color(window_bottom, 0.0), Color(window_bottom, 0.0)]))


func _draw_window() -> void:
	var b := back
	draw_polygon(PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]),
		PackedColorArray([window_top, window_top, window_bottom, window_bottom]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	# Far skyline, then smoke, then a nearer skyline with lit windows.
	var x := b.position.x
	while x < b.end.x:
		var bw := rng.randf_range(10.0, 26.0)
		var bh := rng.randf_range(0.3, 0.8) * b.size.y
		draw_rect(Rect2(x, b.end.y - bh, minf(bw, b.end.x - x), bh), Color(window_top.darkened(0.2), 0.7))
		x += bw + rng.randf_range(0.0, 4.0)
	for i in 8:
		var sc := Vector2(b.position.x + b.size.x * rng.randf_range(0.2, 0.7), b.position.y + b.size.y * rng.randf_range(0.1, 0.5))
		var sr := rng.randf_range(20, 55)
		for q in 4:
			draw_circle(sc, sr * (1.0 - 0.2 * float(q)), Color(0.15, 0.06, 0.06, 0.07))
	x = b.position.x
	while x < b.end.x:
		var bw := rng.randf_range(18.0, 44.0)
		var bh := rng.randf_range(0.15, 0.55) * b.size.y
		var bwc := minf(bw, b.end.x - x)
		draw_rect(Rect2(x, b.end.y - bh, bwc, bh), Color(0.08, 0.035, 0.04))
		var wy := b.end.y - bh + 6.0
		while wy < b.end.y - 4.0:
			var wx := x + 3.0
			while wx < x + bwc - 4.0:
				if rng.randf() < 0.18:
					draw_rect(Rect2(wx, wy, 2, 2), Color(1.0, 0.75, 0.45, 0.8))
				wx += 5.0
			wy += 6.0
		x += bw + rng.randf_range(0.0, 6.0)
	# Glass reflections and the frame.
	draw_colored_polygon(PackedVector2Array([b.position + Vector2(b.size.x * 0.1, 0), b.position + Vector2(b.size.x * 0.22, 0),
		b.position + Vector2(b.size.x * 0.05, b.size.y), b.position + Vector2(-b.size.x * 0.07, b.size.y)]), Color(1, 1, 1, 0.05))
	for i in range(0, mullions + 1):
		var mx := b.position.x + b.size.x * float(i) / float(mullions)
		draw_rect(Rect2(mx - 3, b.position.y, 6, b.size.y), Color(0.02, 0.02, 0.03))
	draw_rect(Rect2(b.position.x, b.position.y + b.size.y * 0.42 - 3, b.size.x, 5), Color(0.02, 0.02, 0.03))
	draw_rect(b, Color(0.02, 0.02, 0.03), false, 8.0)


func _rack(side: float, t0: float, t1: float, k: int) -> void:
	var tl := _wall_pt(side, t0, 0.1)
	var tr := _wall_pt(side, t1, 0.1)
	var bl := _wall_pt(side, t0, 1.0)
	var br := _wall_pt(side, t1, 1.0)
	_quad(tl, tr, br, bl, Color(0.016, 0.02, 0.028))
	# Rim from the window light on the edge nearest the centre.
	draw_line(tr, br, Color(window_bottom, 0.35), 1.5)
	draw_line(tl, tr, Color(1, 1, 1, 0.06), 1.0)
	var units := 14
	var near := 1.0 - t0
	for u in units:
		var v0 := 0.1 + 0.9 * float(u) / float(units)
		var v1 := 0.1 + 0.9 * float(u + 1) / float(units)
		var a := tl.lerp(bl, (v0 - 0.1) / 0.9)
		var b2 := tr.lerp(br, (v0 - 0.1) / 0.9)
		draw_line(a, b2, Color(1, 1, 1, 0.07), 1.0)
		# Vent slats on some units.
		if (u + k) % 3 == 0:
			for s in 4:
				var f := 0.3 + 0.12 * float(s)
				var p := a.lerp(b2, f)
				var q := tl.lerp(bl, (v1 - 0.1) / 0.9).lerp(tr.lerp(br, (v1 - 0.1) / 0.9), f)
				draw_line(p.lerp(q, 0.2), p.lerp(q, 0.8), Color(0, 0, 0, 0.6), maxf(1.0, 2.0 * near))
		# LEDs: a short column near the outer edge of each unit.
		var lp := a.lerp(b2, 0.12).lerp(tl.lerp(bl, (v1 - 0.1) / 0.9).lerp(tr.lerp(br, (v1 - 0.1) / 0.9), 0.12), 0.5)
		var col := strip_color
		var roll := _rng.randf()
		if roll < 0.12:
			col = Color(1.0, 0.7, 0.25)
		elif roll < 0.3:
			col = Color(0.45, 1.0, 0.6)
		for j in 3:
			_leds.append([lp + (b2 - a) * 0.05 * float(j), maxf(1.2, 3.0 * near), col, _rng.randf_range(2.0, 9.0), _rng.randf() * TAU])
	# Patch cables looping from the rack front.
	if k % 2 == 0:
		var c0 := tl.lerp(bl, 0.35).lerp(tr.lerp(br, 0.35), 0.6)
		var c1 := tl.lerp(bl, 0.55).lerp(tr.lerp(br, 0.55), 0.7)
		var pts := PackedVector2Array()
		for q in 9:
			var f := float(q) / 8.0
			pts.append(c0.lerp(c1, f) + Vector2(side * -sin(f * PI) * 22.0 * near, 0))
		draw_polyline(pts, Color(0.06, 0.25, 0.35, 0.9), maxf(1.0, 3.0 * near))


func _terminal() -> void:
	# A console desk with a tilted monitor, on the right wall near the front.
	var side := terminal_side
	var base := _wall_pt(side, 0.32, 1.0)
	var mon := Rect2(base + Vector2(-side * 230 - 110, -300), Vector2(220, 140))
	# Pedestal console down to the floor, with a sloped keyboard deck.
	var px := mon.get_center().x
	_quad(Vector2(px - 70, base.y - 4), Vector2(px + 70, base.y - 4), Vector2(px + 54, mon.end.y + 40), Vector2(px - 54, mon.end.y + 40), Color(0.025, 0.03, 0.04))
	_quad(Vector2(px - 96, mon.end.y + 40), Vector2(px + 96, mon.end.y + 40), Vector2(px + 84, mon.end.y + 20), Vector2(px - 84, mon.end.y + 20), Color(0.05, 0.06, 0.075))
	draw_line(Vector2(px - 96, mon.end.y + 40), Vector2(px + 96, mon.end.y + 40), Color(strip_color, 0.4), 1.5)
	draw_rect(Rect2(px - 8, mon.end.y, 16, 22), Color(0.02, 0.02, 0.03))
	draw_rect(mon.grow(8), Color(0.02, 0.022, 0.03))
	draw_rect(mon, Color(0.02, 0.08, 0.1))
	for i in 5:
		draw_rect(mon.grow(10.0 + float(i) * 12.0), Color(strip_color, 0.03))
	_term_rect = mon


var _term_rect: Rect2 = Rect2()


func _draw_dynamic() -> void:
	var n := _dyn
	for l in _leds:
		var on := sin(_time * float(l[3]) + float(l[4])) > -0.3
		if on:
			var c: Color = l[2]
			n.draw_rect(Rect2(l[0], Vector2(l[1], l[1])), Color(c, 0.9))
			n.draw_circle(l[0] + Vector2(l[1], l[1]) * 0.5, float(l[1]) * 2.2, Color(c, 0.12))
	# Terminal text: header, file list scrolling, extraction bar.
	if _term_rect.size.x > 0.0:
		var m := _term_rect.grow(-10)
		var c := strip_color
		n.draw_string(FONT, m.position + Vector2(0, 18), terminal_text, HORIZONTAL_ALIGNMENT_LEFT, m.size.x, 17, Color(c, 0.95))
		n.draw_string(FONT_MED, m.position + Vector2(0, 36), "HALCYON CIVIC SYSTEMS  ·  RESTRICTED", HORIZONTAL_ALIGNMENT_LEFT, m.size.x, 9, Color(c, 0.6))
		for i in 4:
			var row := int(_time * 3.0) + i
			n.draw_string(FONT_MED, m.position + Vector2(0, 54 + i * 12), "> %s_%04d.enc" % [["DIRECTIVE", "LEDGER", "SCAN_LOG", "PROTOCOL"][row % 4], (row * 7919) % 10000],
				HORIZONTAL_ALIGNMENT_LEFT, m.size.x, 9, Color(c, 0.5))
		var bar := Rect2(m.position + Vector2(0, m.size.y - 14), Vector2(m.size.x, 8))
		n.draw_rect(bar, Color(c, 0.2), false, 1.0)
		n.draw_rect(Rect2(bar.position, Vector2(bar.size.x * terminal_progress, bar.size.y)), Color(c, 0.85))
		var label := "EXTRACTED" if terminal_progress >= 1.0 else "EXTRACTING %d%%" % int(terminal_progress * 100.0)
		n.draw_string(FONT_MED, bar.position + Vector2(0, -4), label, HORIZONTAL_ALIGNMENT_LEFT, m.size.x, 9, Color(c, 0.8))
		n.draw_rect(_term_rect, Color(1, 1, 1, 0.03 + 0.02 * sin(_time * 30.0)))
	# Sparks with short streaks and a flash at the source while bursting.
	if not _sparks.is_empty():
		n.draw_circle(_spark_src, 18.0, Color(1.0, 0.8, 0.5, 0.15))
	for s in _sparks:
		var p: Vector2 = s[0]
		var v: Vector2 = s[1]
		n.draw_line(p, p - v * 0.03, Color(1.0, 0.85, 0.5, clampf(float(s[2]) * 2.0, 0.0, 1.0)), 1.5)
	# Dust motes drifting in the window light.
	for i in 24:
		var f := float(i)
		var p := back.get_center() + Vector2(sin(f * 3.7 + _time * 0.2) * back.size.x * 0.9, fposmod(f * 37.0 - _time * 8.0, size.y * 0.8) - back.size.y * 0.3)
		n.draw_circle(p, 1.2, Color(window_bottom.lightened(0.4), 0.25 + 0.2 * sin(_time + f)))
	# Red searchlight sweeping through the window, and the room tinting red.
	if alarm > 0.0:
		var b := back
		var w := size.x
		var h := size.y
		var sx := lerpf(b.position.x - 200.0, b.end.x + 200.0, sweep)
		n.draw_polygon(PackedVector2Array([Vector2(sx - 40, b.position.y), Vector2(sx + 40, b.position.y), Vector2(sx * 0.4 + w * 0.6 + 260, h), Vector2(sx * 0.4 + w * 0.6 - 260, h)]),
			PackedColorArray([Color(1.0, 0.3, 0.2, 0.4 * alarm), Color(1.0, 0.3, 0.2, 0.4 * alarm), Color(1.0, 0.2, 0.12, 0.0), Color(1.0, 0.2, 0.12, 0.0)]))
		n.draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.05, 0.03, 0.18 * alarm * (0.8 + 0.2 * sin(_time * 10.0))))
