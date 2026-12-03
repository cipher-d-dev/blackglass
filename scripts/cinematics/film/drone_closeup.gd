class_name DroneCloseup
extends Node2D
## Hero close-up of a SENTINEL drone's sensor head for the film: armoured
## plates with seams, bolts, decals and scuffs; a layered lens with aperture
## blades; out-of-focus rotors; a bokeh city behind. Tween `alarm` 0 -> 1:
## the aperture snaps shut to a red pinpoint, red light spills on the hull
## and an anamorphic flare streaks across the frame.

const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")

@export var size: Vector2 = Vector2(1280, 720)
@export var calm_color: Color = Color(0.45, 0.92, 1.0)
@export var alarm_color: Color = Color(1.0, 0.2, 0.12)
@export var bokeh_colors: PackedColorArray = PackedColorArray([Color("ffb46e"), Color("ff7ab0"), Color("7fdcff"), Color("ffe2a0")])
## 0 = calm (cyan, open aperture), 1 = hostile (red, closed).
var alarm: float = 0.0
var _time: float = 0.0
var _bokeh: Array = []
var _rain: Array = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 70:
		_bokeh.append([Vector2(rng.randf_range(-60, size.x + 60), rng.randf_range(-40, size.y * 0.95)),
			rng.randf_range(8, 64), bokeh_colors[rng.randi() % bokeh_colors.size()], rng.randf_range(0.05, 0.22), rng.randf_range(-6, 6)])
	for i in 90:
		_rain.append([Vector2(rng.randf_range(0, size.x), rng.randf_range(0, size.y)), rng.randf_range(500, 900), rng.randf_range(10, 26)])


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _eye() -> Color:
	return calm_color.lerp(alarm_color, clampf(alarm * 1.6, 0.0, 1.0))


func _draw() -> void:
	_draw_background()
	var bob := Vector2(sin(_time * 1.3) * 4.0, sin(_time * 2.1) * 6.0)
	var c := size * 0.5 + Vector2(0, 30) + bob
	var e := _eye()
	_draw_rotors(c)
	_draw_shell(c, e)
	_draw_lens(c + Vector2(0, 40), e)
	_draw_flare(c + Vector2(0, 40), e)


func _draw_background() -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([Color("0b0a1c"), Color("0b0a1c"), Color("241433"), Color("241433")]))
	for b in _bokeh:
		var p: Vector2 = b[0] + Vector2(b[4] * _time, 0)
		var r: float = b[1]
		var col: Color = b[2]
		var a: float = b[3] * (1.0 - alarm * 0.5)
		draw_circle(p, r, Color(col, a * 0.35))
		draw_circle(p, r * 0.86, Color(col, a * 0.5))
		draw_arc(p, r * 0.93, 0, TAU, 28, Color(col, a * 0.6), 1.5)
	for d in _rain:
		var y := fposmod((d[0] as Vector2).y + _time * float(d[1]), size.y + 40.0) - 20.0
		var x := (d[0] as Vector2).x
		draw_line(Vector2(x, y), Vector2(x - 3, y + float(d[2])), Color(0.8, 0.85, 1.0, 0.12), 1.0)
	# Red city glow rising behind once hostile.
	if alarm > 0.0:
		for i in 6:
			var k := 1.0 - float(i) / 6.0
			_ellipse(Vector2(size.x * 0.5, size.y), Vector2(size.x * 0.7, size.y * 0.6) * k, Color(alarm_color, 0.05 * alarm))


func _draw_rotors(c: Vector2) -> void:
	# Out-of-focus arms and rotor discs at the frame edges.
	for sx in [-1.0, 1.0]:
		for layer in 4:
			var g := float(layer) * 10.0
			var arm := PackedVector2Array([c + Vector2(sx * 230, -60 - g), c + Vector2(sx * 700, -230 - g), c + Vector2(sx * 720, -150 + g), c + Vector2(sx * 250, 10 + g)])
			draw_colored_polygon(arm, Color(0.02, 0.02, 0.04, 0.3))
		var hub := c + Vector2(sx * 640, -220)
		for layer in 5:
			_ellipse(hub, Vector2(300 + layer * 14, 46 + layer * 5), Color(0.6, 0.75, 0.9, 0.025))
		draw_line(hub + Vector2(sin(_time * 30.0) * 280, 0), hub, Color(0.7, 0.85, 1.0, 0.08), 6.0)


func _draw_shell(c: Vector2, e: Color) -> void:
	var gun := Color("2a2f3a")
	var gun_d := Color("0d1016")
	var gun_l := Color("4a5263")
	# Main armour shell (front view), gradient top -> bottom.
	var shell := PackedVector2Array([c + Vector2(-330, -40), c + Vector2(-250, -190), c + Vector2(-90, -245), c + Vector2(90, -245),
		c + Vector2(250, -190), c + Vector2(330, -40), c + Vector2(270, 130), c + Vector2(120, 210), c + Vector2(-120, 210), c + Vector2(-270, 130)])
	draw_polygon(shell, PackedColorArray([gun, gun_l, gun_l, gun_l, gun_l, gun, gun_d, gun_d, gun_d, gun_d]))
	# Upper visor plate.
	var visor := PackedVector2Array([c + Vector2(-210, -170), c + Vector2(-80, -215), c + Vector2(80, -215), c + Vector2(210, -170), c + Vector2(150, -120), c + Vector2(-150, -120)])
	draw_polygon(visor, PackedColorArray([gun_l, gun_l.lightened(0.15), gun_l.lightened(0.15), gun_l, gun, gun]))
	# Cheek plates.
	for sx in [-1.0, 1.0]:
		var cheek := PackedVector2Array([c + Vector2(sx * 175, -110), c + Vector2(sx * 305, -45), c + Vector2(sx * 255, 115), c + Vector2(sx * 150, 150)])
		draw_polygon(cheek, PackedColorArray([gun, gun_l.darkened(0.1), gun_d, gun_d]))
		draw_polyline(PackedVector2Array([cheek[0], cheek[1], cheek[2], cheek[3], cheek[0]]), Color(0, 0, 0, 0.6), 2.0)
		# Vent slits.
		for v in 5:
			var p := c + Vector2(sx * (215 + v * 12), -30 + v * 14)
			draw_line(p, p + Vector2(sx * 26, 20), Color(0, 0, 0, 0.75), 4.0)
			draw_line(p + Vector2(0, -2), p + Vector2(sx * 26, 18), Color(gun_l, 0.4), 1.0)
		# Bolts.
		for bp in [Vector2(180, -100), Vector2(285, -48), Vector2(245, 100), Vector2(160, 135)]:
			var b := c + Vector2(sx * bp.x, bp.y)
			draw_circle(b, 5.0, gun_d)
			draw_circle(b + Vector2(-1, -1), 3.0, gun_l)
	draw_polyline(PackedVector2Array([visor[0], visor[1], visor[2], visor[3], visor[4], visor[5], visor[0]]), Color(0, 0, 0, 0.6), 2.0)
	# Seams and scuffs.
	draw_line(c + Vector2(-90, -245), c + Vector2(-60, -170), Color(0, 0, 0, 0.5), 2.0)
	draw_line(c + Vector2(90, -245), c + Vector2(60, -170), Color(0, 0, 0, 0.5), 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 16:
		var p := c + Vector2(rng.randf_range(-260, 260), rng.randf_range(-200, 170))
		draw_line(p, p + Vector2(rng.randf_range(-24, 24), rng.randf_range(-6, 6)), Color(1, 1, 1, 0.07), 1.0)
	# Warning chevrons and a serial.
	for i in 5:
		var p := c + Vector2(-250 + i * 14, 95)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(8, 0), p + Vector2(16, 14), p + Vector2(8, 14)]), Color(0.95, 0.75, 0.2, 0.75))
	draw_string(FONT, c + Vector2(150, 100), "SNTL-07", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.8, 0.85, 0.9, 0.45))
	draw_string(FONT, c + Vector2(-60, -180), "SENTINEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 0.9, 1.0, 0.35))
	# Rim light from the festival (top) and, once hostile, red spill.
	draw_polyline(PackedVector2Array([shell[0], shell[1], shell[2], shell[3], shell[4], shell[5]]), Color(1.0, 0.8, 0.6, 0.55), 3.0)
	if alarm > 0.0:
		draw_polyline(PackedVector2Array([shell[5], shell[6], shell[7], shell[8], shell[9], shell[0]]), Color(e, 0.6 * alarm), 4.0)


func _draw_lens(p: Vector2, e: Color) -> void:
	# Housing rings.
	draw_circle(p, 150, Color("06080c"))
	draw_arc(p, 150, PI * 1.05, PI * 1.95, 40, Color(0.7, 0.8, 0.95, 0.5), 3.0)
	draw_circle(p, 132, Color("1a1e27"))
	for i in 72:  # Knurled focus ring.
		var a := TAU * float(i) / 72.0
		draw_line(p + Vector2.from_angle(a) * 122, p + Vector2.from_angle(a) * 131, Color(0, 0, 0, 0.7), 2.0)
	draw_circle(p, 118, Color("07090d"))
	draw_arc(p, 112, 0, TAU, 60, Color(e, 0.35), 2.0)
	# Glass with the iris glow behind it.
	draw_circle(p, 108, Color(e.darkened(0.85), 1.0))
	for i in 5:
		draw_circle(p, 90.0 - i * 14.0, Color(e, 0.07 + 0.03 * i))
	# Aperture blades: closing to a pinpoint when hostile.
	var open := lerpf(78.0, 14.0, clampf(alarm * 1.3, 0.0, 1.0)) + sin(_time * 3.0) * 2.0
	var blades := 9
	for i in blades:
		var a := TAU * float(i) / float(blades) + alarm * 0.6
		var p0 := p + Vector2.from_angle(a) * open
		var p1 := p + Vector2.from_angle(a + TAU / float(blades) * 1.2) * open
		var p2 := p + Vector2.from_angle(a + 0.6) * 112.0
		var p3 := p + Vector2.from_angle(a - 0.2) * 112.0
		draw_colored_polygon(PackedVector2Array([p0, p1, p2, p3]), Color("10131a"))
		draw_line(p0, p1, Color(e, 0.5), 1.5)
	# Pupil.
	var core := lerpf(open * 0.42, open * 1.4, alarm)
	draw_circle(p, core * 1.8, Color(e, 0.18))
	draw_circle(p, core, Color(e, 0.75))
	draw_circle(p, core * 0.45, Color(1, 0.95, 0.92, 0.95))
	# Glass reflections: a curved highlight and reflected city lights.
	draw_arc(p, 96, PI * 1.15, PI * 1.55, 24, Color(1, 1, 1, 0.35), 6.0)
	draw_arc(p, 84, PI * 1.2, PI * 1.4, 16, Color(1, 1, 1, 0.2), 3.0)
	for i in 6:
		var rp := p + Vector2(40 + i * 9, 40 - i * 7)
		draw_circle(rp, 3.0 - i * 0.3, Color(bokeh_colors[i % bokeh_colors.size()], 0.5))


func _draw_flare(p: Vector2, e: Color) -> void:
	if alarm <= 0.05:
		return
	var a := alarm
	for i in 4:
		var h := 3.0 + i * 5.0
		draw_rect(Rect2(p.x - size.x, p.y - h * 0.5, size.x * 2.0, h), Color(e, 0.06 * a))
	draw_rect(Rect2(p.x - size.x, p.y - 1.0, size.x * 2.0, 2.0), Color(1, 0.8, 0.75, 0.4 * a))
	for i in 3:
		var gp := p + Vector2((i - 1) * 260 + 130, -60 + i * 40)
		draw_circle(gp, 18 + i * 8, Color(e, 0.06 * a))


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 28:
		var a := TAU * float(k) / 28.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)
