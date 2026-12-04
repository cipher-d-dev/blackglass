@tool
class_name RooftopBlock
extends Node2D
## Foreground building the player runs on. Draws the facade, the roof edge
## (rim-lit so the walkable surface always reads clearly) and seeded roof
## props. Collision is added separately in level scenes (Phase 3).
##
## Readability language:
##   cyan roof rim       = walkable surface edge
##   cyan chevron panel  = wall-runnable surface
##   red/orange          = danger only

@export var size: Vector2 = Vector2(420, 300):
	set(v): size = v; queue_redraw()
@export var seed_value: int = 1:
	set(v): seed_value = v; queue_redraw()
@export var body_color: Color = Color(0.014, 0.016, 0.022):
	set(v): body_color = v; queue_redraw()
@export var face_light: Color = Color(0.045, 0.05, 0.065):
	set(v): face_light = v; queue_redraw()
@export var rim_color: Color = Color(0.45, 0.88, 1.0, 0.9):
	set(v): rim_color = v; queue_redraw()
@export var accent_color: Color = Color(0.35, 0.85, 1.0, 1.0):
	set(v): accent_color = v; queue_redraw()
@export var warn_color: Color = Color(1.0, 0.33, 0.16, 1.0):
	set(v): warn_color = v; queue_redraw()

## building = facade with roof props; girder = steel truss walkway / rail span;
## data = a wireframe slab of light (The Grid, inside SENTINEL's network).
## archive = a pale scanned slab dissolving into points (The Archive).
@export_enum("building", "girder", "data", "archive") var style: int = 0:
	set(v): style = v; queue_redraw()

## Silhouette shape: building, railcar or container.
@export_enum("building", "railcar", "container") var kind: int = 0:
	set(v): kind = v; queue_redraw()

@export_group("Props")
@export var props: bool = true:
	set(v): props = v; queue_redraw()
@export var railing: bool = false:
	set(v): railing = v; queue_redraw()
@export var wall_run_panel: bool = false:
	set(v): wall_run_panel = v; queue_redraw()
## Which side the wall-run panel is on (true = left face).
@export var wall_run_left: bool = true:
	set(v): wall_run_left = v; queue_redraw()
@export var festival_banner: bool = false:
	set(v): festival_banner = v; queue_redraw()
@export var warning_light: bool = false:
	set(v): warning_light = v; queue_redraw()
@export var animate: bool = true
## Painted look: the play layer is a pure black silhouette with a chipped
## top edge and black rooftop clutter, against a light, hazy city.
@export var silhouette: bool = true:
	set(v): silhouette = v; queue_redraw()
@export var silhouette_color: Color = Color(0.016, 0.022, 0.032):
	set(v): silhouette_color = v; queue_redraw()
## The Undercity: sealed since 2031, the roofs have gone back to nature.
## Grass along the edge, small trees and moss vines replace the roof gear.
@export var overgrown: bool = false:
	set(v): overgrown = v; queue_redraw()
@export var moss_color: Color = Color(0.1, 0.24, 0.2):
	set(v): moss_color = v; queue_redraw()

var _time: float = 0.0
## Banners, warning lights and wall-run chevrons animate on this child, so
## the (heavy) static facade is drawn once and cached by the renderer.
var _anim: Node2D


func _ready() -> void:
	_anim = Node2D.new()
	_anim.name = "Anim"
	_anim.draw.connect(_draw_anim)
	add_child(_anim, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	if animate and _anim != null and (festival_banner or warning_light or wall_run_panel):
		_time += delta
		if Engine.is_editor_hint() or OnScreen.check(self, 300.0, size):
			_anim.queue_redraw()


func _draw() -> void:
	if style == 1:
		_draw_girder()
		return
	if style == 2:
		_draw_data()
		return
	if style == 3:
		_draw_archive()
		return
	if silhouette:
		if kind == 1:
			_draw_railcar()
		elif kind == 2:
			_draw_container()
		else:
			_draw_silhouette()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := size.x
	var h := size.y

	# Facade: lighter near the roof (sky bounce), falling into darkness.
	var dark := body_color
	draw_polygon(
		PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([face_light, face_light, dark, dark]))
	_draw_facade(rng, w, h)

	# Roof lip: cornice band, overhanging slab and the walkable rim.
	draw_rect(Rect2(0, 6, w, 8), face_light.lightened(0.04))
	draw_rect(Rect2(-4, -6, w + 8, 12), body_color.lightened(0.02))
	_glow_line(Vector2(-4, -6), Vector2(w + 4, -6), rim_color, 2.0)
	draw_rect(Rect2(0, 14, w, 6), Color(0, 0, 0, 0.35))

	if props:
		_draw_props(rng, w)
	if railing:
		_draw_railing(w)
	if warning_light:
		draw_rect(Rect2(w - 17, -22, 2, 16), body_color)


func _draw_anim() -> void:
	var w := size.x
	var h := size.y
	if style == 1:
		if warning_light:
			var on := fmod(_time, 1.2) < 0.6
			for px in [10.0, w - 10.0]:
				var p := Vector2(px, -5)
				if on:
					_anim.draw_circle(p, 10.0, Color(warn_color, 0.18))
				_anim.draw_circle(p, 3.0, warn_color if on else warn_color.darkened(0.6))
		return
	if wall_run_panel:
		_draw_wall_run_panel(w, h)
	if festival_banner:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value + 7
		_draw_banner(rng, w, h)
	if warning_light:
		var on := fmod(_time, 1.2) < 0.6
		var p := Vector2(w - 16, -22)
		if on:
			_anim.draw_circle(p, 18.0, Color(warn_color, 0.12))
			_anim.draw_circle(p, 8.0, Color(warn_color, 0.25))
		_anim.draw_circle(p, 3.5, warn_color if on else warn_color.darkened(0.6))


## Seeded facade: glass curtain wall, concrete with windows, or industrial.
## Detail fades with depth and stays low-contrast so the walkable rim and
## the runner always read first.
func _draw_facade(rng: RandomNumberGenerator, w: float, h: float) -> void:
	var depth := minf(h, 760.0)
	var line := face_light.lightened(0.07)
	var lit_cool := Color(accent_color, 0.16)
	var lit_warm := Color(1.0, 0.72, 0.42, 0.16)
	var kind := seed_value % 3
	var fadeout := func(y: float) -> float: return clampf(1.0 - y / depth, 0.0, 1.0)
	match kind:
		0: # Glass curtain wall: mullions, floor bands, reflection streak, lit offices.
			var col := rng.randf_range(34.0, 46.0)
			var x := col * 0.5
			while x < w:
				_vline(x, 20, depth, Color(line, 0.28), 1.0)
				x += col
			var y := 30.0
			while y < depth:
				var a: float = fadeout.call(y)
				draw_rect(Rect2(0, y, w, 5), Color(body_color, 0.6 * a + 0.2))
				var cx := col * 0.5
				while cx < w - col:
					if rng.randf() < 0.07:
						draw_rect(Rect2(cx + 2, y + 7, col - 4, 40), Color(lit_warm if rng.randf() < 0.5 else lit_cool, 0.08 * a))
					cx += col
				y += 52.0
			draw_colored_polygon(PackedVector2Array([Vector2(w * 0.15, 20), Vector2(w * 0.32, 20), Vector2(w * 0.05, depth), Vector2(-w * 0.12, depth)]), Color(1, 1, 1, 0.025))
		1: # Concrete with recessed windows and sills.
			var cw := rng.randf_range(38.0, 50.0)
			var y := 34.0
			while y < depth:
				var a: float = fadeout.call(y)
				var x := 14.0
				while x < w - cw:
					var win := Rect2(x, y, cw - 22, 22)
					var lit := rng.randf() < 0.05
					draw_rect(win, Color(lit_warm, 0.1 * a) if lit else Color(0.0, 0.0, 0.0, 0.2 * a))
					_hline(win.position.x - 2, win.end.x + 2, win.end.y + 2, Color(line, 0.35 * a), 2.0)
					if lit and rng.randf() < 0.5:  # Blinds.
						for k in 3:
							_hline(win.position.x, win.end.x, win.position.y + 6 + k * 8, Color(0, 0, 0, 0.25 * a), 1.0)
					x += cw
				y += 58.0
		_: # Industrial: ribbed panels, pipes with brackets, a service ladder, vents.
			var y := 24.0
			while y < depth:
				_hline(0, w, y, Color(line, 0.12 * fadeout.call(y)), 1.0)
				y += 16.0
			for k in rng.randi_range(1, 3):
				var px := rng.randf_range(20.0, w - 30.0)
				draw_rect(Rect2(px, 16, 7, depth - 16), Color(body_color.lightened(0.03), 0.9))
				_vline(px + 1, 16, depth, Color(line, 0.35), 1.0)
				var by := 60.0
				while by < depth:
					draw_rect(Rect2(px - 3, by, 13, 4), body_color.lightened(0.05))
					by += 120.0
			var lx := rng.randf_range(w * 0.6, w - 40.0)
			_vline(lx, 20, depth * 0.7, Color(line, 0.3), 1.5)
			_vline(lx + 16, 20, depth * 0.7, Color(line, 0.3), 1.5)
			var ry := 30.0
			while ry < depth * 0.7:
				_hline(lx, lx + 16, ry, Color(line, 0.25), 1.0)
				ry += 12.0
			for k in rng.randi_range(1, 3):
				var vr := Rect2(rng.randf_range(20, w - 60), rng.randf_range(40, minf(300.0, depth - 40)), 34, 22)
				draw_rect(vr, Color(0, 0, 0, 0.3))
				for g in 4:
					_hline(vr.position.x + 3, vr.position.x + 31, vr.position.y + 4 + g * 5, Color(line, 0.3), 1.0)
	# Facade-mounted AC units near the top on wide buildings.
	if w > 260.0:
		for k in rng.randi_range(0, 2):
			var u := Rect2(rng.randf_range(20, w - 60), rng.randf_range(60, 160), 36, 24)
			draw_rect(u, body_color.lightened(0.025))
			_vline(u.position.x + 4, u.end.y, u.end.y + 10, Color(line, 0.25), 1.0)
	# Grime: faint vertical streaks under the cornice.
	for k in int(w / 70.0):
		var gx := rng.randf_range(0, w)
		_vline(gx, 20, rng.randf_range(60, 180), Color(0, 0, 0, 0.12), rng.randf_range(2, 6))



func _hline(x0: float, x1: float, y: float, c: Color, width: float) -> void:
	draw_rect(Rect2(x0, y - width * 0.5, x1 - x0, width), c)


func _vline(x: float, y0: float, y1: float, c: Color, width: float) -> void:
	draw_rect(Rect2(x - width * 0.5, y0, width, y1 - y0), c)

func _draw_props(rng: RandomNumberGenerator, w: float) -> void:
	var x := rng.randf_range(20.0, 60.0)
	while x < w - 40.0:
		match rng.randi_range(0, 3):
			0: # HVAC unit with fan grille.
				var uw := rng.randf_range(34, 52)
				var uh := uw * 0.55
				var r := Rect2(x, -6 - uh, uw, uh)
				draw_rect(r, body_color.lightened(0.015))
				draw_line(r.position, Vector2(r.end.x, r.position.y), Color(rim_color, 0.35), 1.0)
				draw_arc(r.get_center(), uh * 0.32, 0, TAU, 18, Color(rim_color, 0.18), 1.0)
				x += uw + rng.randf_range(20, 60)
			1: # Vent stack.
				var vh := rng.randf_range(18, 34)
				draw_rect(Rect2(x, -6 - vh, 8, vh), body_color.lightened(0.02))
				draw_rect(Rect2(x - 3, -6 - vh, 14, 4), body_color.lightened(0.03))
				x += rng.randf_range(40, 80)
			2: # Low pipe run.
				var pw := rng.randf_range(50, 100)
				draw_rect(Rect2(x, -12, pw, 5), body_color.lightened(0.02))
				draw_rect(Rect2(x, -12, 4, 6), body_color.lightened(0.04))
				x += pw + rng.randf_range(20, 50)
			_: # Satellite dish / antenna.
				var ah := rng.randf_range(26, 48)
				draw_line(Vector2(x, -6), Vector2(x, -6 - ah), body_color.lightened(0.05), 2.0)
				draw_arc(Vector2(x + 6, -6 - ah * 0.7), 9.0, PI * 0.6, PI * 1.4, 10, body_color.lightened(0.06), 3.0)
				x += rng.randf_range(40, 70)


func _draw_railing(w: float) -> void:
	var c := body_color.lightened(0.06)
	draw_line(Vector2(0, -34), Vector2(w, -34), c, 2.0)
	draw_line(Vector2(0, -20), Vector2(w, -20), c, 1.0)
	for x in range(0, int(w), 28):
		draw_line(Vector2(x, -6), Vector2(x, -34), c, 2.0)


func _draw_wall_run_panel(w: float, h: float) -> void:
	# Cyan chevron strip down one face: "you can run on this".
	var ac := accent_color
	var px := 0.0 if wall_run_left else w - 10.0
	var strip := Rect2(px, 24, 10, minf(h - 40.0, 220.0))
	_anim.draw_rect(strip, Color(ac, 0.08))
	var chev_dir := -1.0 if wall_run_left else 1.0
	var y := strip.position.y + 8.0
	var idx := 0
	while y < strip.end.y - 8.0:
		var pulse := 0.35 + 0.45 * clampf(sin(_time * 4.0 - float(idx) * 0.6), 0.0, 1.0)
		var cx := strip.get_center().x
		_anim.draw_polyline(PackedVector2Array([
			Vector2(cx - 4 * chev_dir, y + 6), Vector2(cx + 3 * chev_dir, y), Vector2(cx - 4 * chev_dir, y - 6)]),
			Color(ac, pulse), 2.0)
		y += 18.0
		idx += 1
	_glow_line_anim(Vector2(px if wall_run_left else px + 10, strip.position.y),
		Vector2(px if wall_run_left else px + 10, strip.end.y), ac, 1.5)


func _draw_banner(rng: RandomNumberGenerator, w: float, h: float) -> void:
	# Unity Festival banner hanging off the facade, one corner torn loose.
	var bx := w * rng.randf_range(0.35, 0.6)
	var bw := 46.0
	var bh := minf(h * 0.6, 170.0)
	var sway := sin(_time * 1.4) * 3.0
	var gold := Color(0.95, 0.68, 0.28, 0.9)
	var deep := Color(0.1, 0.32, 0.38, 0.95)
	var pts := PackedVector2Array([
		Vector2(bx, 14), Vector2(bx + bw, 14),
		Vector2(bx + bw + sway, 14 + bh * 0.72),
		Vector2(bx + bw * 0.55 + sway * 1.4, 14 + bh * 0.62),  # torn edge
		Vector2(bx + sway, 14 + bh)])
	_anim.draw_colored_polygon(pts, deep)
	# Gold stripes and a ring emblem.
	_anim.draw_line(Vector2(bx + 6, 22), Vector2(bx + 6 + sway * 0.8, 14 + bh * 0.9), gold, 2.0)
	_anim.draw_line(Vector2(bx + bw - 6, 22), Vector2(bx + bw - 6 + sway, 14 + bh * 0.66), gold, 2.0)
	_anim.draw_arc(Vector2(bx + bw * 0.5 + sway * 0.3, 14 + bh * 0.3), 11.0, 0, TAU, 24, gold, 2.0)
	_anim.draw_arc(Vector2(bx + bw * 0.5 + sway * 0.3, 14 + bh * 0.3), 5.0, 0, TAU, 16, gold, 1.5)
	_anim.draw_rect(Rect2(bx - 4, 10, bw + 8, 5), body_color.lightened(0.05))


func _draw_girder() -> void:
	# Steel truss: top and bottom chords with diagonal bracing.
	var w := size.x
	var h := size.y
	var steel := body_color.lightened(0.03)
	draw_rect(Rect2(0, 0, w, h), Color(body_color, 0.55))
	draw_rect(Rect2(0, 0, w, 5), steel)
	draw_rect(Rect2(0, h - 4, w, 4), steel)
	var bay := clampf(h * 1.2, 18.0, 46.0)
	var x := 0.0
	var up := true
	while x < w - 1.0:
		var nx := minf(x + bay, w)
		draw_line(Vector2(x, h - 2 if up else 3), Vector2(nx, 3 if up else h - 2), steel, 2.5)
		draw_line(Vector2(x, 3), Vector2(x, h - 2), steel, 2.0)
		x = nx
		up = not up
	draw_line(Vector2(w, 3), Vector2(w, h - 2), steel, 2.0)
	_glow_line(Vector2(0, 0), Vector2(w, 0), rim_color, 1.5)


func _glow_line_anim(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	_anim.draw_line(a, b, Color(color, color.a * 0.12), width + 8.0)
	_anim.draw_line(a, b, Color(color, color.a * 0.25), width + 3.0)
	_anim.draw_line(a, b, color, width)


func _glow_line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	draw_line(a, b, Color(color, color.a * 0.12), width + 8.0)
	draw_line(a, b, Color(color, color.a * 0.25), width + 3.0)
	draw_line(a, b, color, width)


# --- Silhouette (painted look) ----------------------------------------------

func _draw_silhouette() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := size.x
	var h := size.y
	var c := silhouette_color
	# Body with a chipped, slightly uneven top edge.
	var pts := PackedVector2Array([Vector2(0, h), Vector2(0, 0)])
	var x := 0.0
	while x < w:
		x = minf(x + rng.randf_range(5.0, 16.0), w)
		var dy := 0.0
		if rng.randf() < 0.22:
			dy = rng.randf_range(1.0, 3.5)
		pts.append(Vector2(x, dy))
	pts.append(Vector2(w, h))
	draw_colored_polygon(pts, c)
	# A faint cool edge: the walkable surface still reads at speed.
	draw_line(Vector2(0, 0.5), Vector2(w, 0.5), Color(rim_color, 0.28), 1.0)
	if overgrown:
		_draw_overgrowth(rng, w, h, c)
	elif props:
		_silhouette_props(rng, w, c)
	if railing:
		_silhouette_fence(0.0, w, c)


## Rail car: rounded roof, a dim window band, doors, roof gear, couplers
## and the bogies (drawn in the bottom 22 px of the block, so the car sits
## on whatever is under it).
func _draw_railcar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := size.x
	var h := size.y
	var c := silhouette_color
	var body_h := h - 22.0
	var pts := PackedVector2Array([Vector2(0, body_h), Vector2(0, 10)])
	for k in 5:
		var a := PI * 0.5 * float(k) / 4.0
		pts.append(Vector2(10.0 - cos(a) * 10.0, 10.0 - sin(a) * 10.0))
	for k in 5:
		var a := PI * 0.5 * float(k) / 4.0
		pts.append(Vector2(w - 10.0 + sin(a) * 10.0, 10.0 - cos(a) * 10.0))
	pts.append(Vector2(w, body_h))
	draw_colored_polygon(pts, c)
	draw_line(Vector2(4, 0.5), Vector2(w - 4, 0.5), Color(rim_color, 0.28), 1.0)
	# Window band and doors: a dim interior, mostly dark, a few lit.
	var band_y := body_h * 0.3
	var band_h := body_h * 0.28
	var x := 18.0
	while x < w - 40.0:
		var ww := rng.randf_range(30.0, 46.0)
		var lit := rng.randf() < 0.25
		draw_rect(Rect2(x, band_y, ww, band_h), Color(0.12, 0.16, 0.22) if lit else Color(0.05, 0.07, 0.1))
		x += ww + 8.0
	for dx in [w * 0.3, w * 0.7]:
		draw_rect(Rect2(dx - 14.0, band_y - 4.0, 28.0, body_h - band_y - 2.0), Color(0.03, 0.04, 0.06))
		draw_line(Vector2(dx, band_y - 4.0), Vector2(dx, body_h - 2.0), c, 2.0)
	draw_line(Vector2(0, body_h - 8.0), Vector2(w, body_h - 8.0), Color(rim_color, 0.12), 1.0)
	# Roof gear: a pantograph or AC housings.
	if props:
		draw_rect(Rect2(w * 0.2, -10.0, w * 0.18, 10.0), c)
		draw_rect(Rect2(w * 0.62, -8.0, w * 0.14, 8.0), c)
	# Couplers and bogies.
	draw_rect(Rect2(-8.0, body_h - 14.0, w + 16.0, 6.0), c)
	for bx in [w * 0.16, w * 0.84]:
		draw_rect(Rect2(bx - 34.0, body_h, 68.0, 8.0), c)
		for wx in [bx - 20.0, bx + 20.0]:
			draw_circle(Vector2(wx, h - 9.0), 9.0, c)
			draw_circle(Vector2(wx, h - 9.0), 3.0, Color(0.08, 0.1, 0.13))


## Shipping container: corrugated sides, end doors with lock bars and a
## stencilled code.
func _draw_container() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := size.x
	var h := size.y
	var c := silhouette_color
	draw_rect(Rect2(0, 0, w, h), c)
	draw_line(Vector2(0, 0.5), Vector2(w, 0.5), Color(rim_color, 0.28), 1.0)
	var rib := Color(c.lightened(0.05), 1.0)
	var x := 10.0
	while x < w - 6.0:
		draw_line(Vector2(x, 6.0), Vector2(x, h - 6.0), rib, 2.0)
		x += 9.0
	draw_rect(Rect2(0, 0, w, 5.0), c.lightened(0.03))
	draw_rect(Rect2(0, h - 5.0, w, 5.0), c.lightened(0.03))
	for cx in [0.0, w - 6.0]:
		draw_rect(Rect2(cx, 0, 6.0, h), c.lightened(0.04))
	var code := "BGX %04d" % rng.randi_range(1000, 9999)
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(14.0, 22.0), code, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.4, 0.5, 0.6, 0.35))


func _silhouette_props(rng: RandomNumberGenerator, w: float, c: Color) -> void:
	var fan := Color(0.09, 0.14, 0.2)
	var x := rng.randf_range(24.0, 90.0)
	while x < w - 60.0:
		match rng.randi_range(0, 5):
			0, 1: # Fan unit: black box, fan discs showing a dim inside.
				var n := rng.randi_range(1, 3)
				var uh := rng.randf_range(34.0, 46.0)
				var uw := uh * 1.05
				for k in n:
					var r := Rect2(x + k * (uw + 2.0), -uh - 6.0, uw, uh)
					draw_rect(r, c)
					var cc := r.get_center()
					draw_circle(cc, uh * 0.36, fan)
					for b in 3:
						var a := float(b) * TAU / 3.0 + float(seed_value)
						draw_colored_polygon(PackedVector2Array([cc, cc + Vector2(cos(a), sin(a)) * uh * 0.36,
							cc + Vector2(cos(a + 0.7), sin(a + 0.7)) * uh * 0.3]), c)
					draw_circle(cc, uh * 0.07, c)
				draw_rect(Rect2(x - 4.0, -8.0, n * (uw + 2.0) + 6.0, 8.0), c)  # Skid.
				x += n * (uw + 2.0) + rng.randf_range(60.0, 140.0)
			2: # Vent stacks.
				for k in rng.randi_range(1, 3):
					var vh := rng.randf_range(22.0, 46.0)
					draw_rect(Rect2(x + k * 16.0, -vh, 9.0, vh), c)
					draw_rect(Rect2(x + k * 16.0 - 3.0, -vh, 15.0, 5.0), c)
				x += rng.randf_range(80.0, 150.0)
			3: # Barrels / crates.
				for k in rng.randi_range(1, 2):
					draw_rect(Rect2(x + k * 30.0, -40.0, 26.0, 40.0), c)
					draw_line(Vector2(x + k * 30.0, -27.0), Vector2(x + k * 30.0 + 26.0, -27.0), fan, 1.0)
					draw_line(Vector2(x + k * 30.0, -13.0), Vector2(x + k * 30.0 + 26.0, -13.0), fan, 1.0)
				x += rng.randf_range(90.0, 160.0)
			4: # Satellite dish.
				var cc := Vector2(x + 14.0, -34.0)
				draw_line(Vector2(x + 14.0, 0), cc, c, 3.0)
				var dish := PackedVector2Array()
				for k in 13:
					var a := -PI * 0.5 + PI * float(k) / 12.0
					dish.append(cc + Vector2(cos(a) * 9.0, sin(a) * 20.0))
				draw_colored_polygon(dish, c)
				x += rng.randf_range(70.0, 130.0)
			_: # Water tower on a braced stand (wide roofs only).
				if w > 500.0 and x < w - 120.0:
					var leg := rng.randf_range(70.0, 100.0)
					var tw := 70.0
					var tr := Rect2(x, -leg - 70.0, tw, 70.0)
					draw_rect(tr, c)
					draw_rect(Rect2(x - 4.0, tr.position.y, tw + 8.0, 6.0), c)
					draw_rect(Rect2(x - 4.0, tr.end.y - 4.0, tw + 8.0, 6.0), c)
					for lx in [x + 4.0, x + tw - 8.0]:
						draw_rect(Rect2(lx, -leg, 5.0, leg), c)
					var y := -leg
					while y < -10.0:
						draw_line(Vector2(x + 6.0, y), Vector2(x + tw - 6.0, y + 30.0), c, 3.0)
						draw_line(Vector2(x + tw - 6.0, y), Vector2(x + 6.0, y + 30.0), c, 3.0)
						y += 30.0
					x += tw + rng.randf_range(80.0, 160.0)
				else:
					x += 60.0


func _silhouette_fence(x0: float, x1: float, c: Color) -> void:
	var fh := 64.0
	var mesh := Color(c, 0.5)
	draw_line(Vector2(x0, -fh), Vector2(x1, -fh), c, 3.0)
	var x := x0
	while x <= x1:
		draw_rect(Rect2(x - 2.0, -fh, 4.0, fh), c)
		x += 120.0
	# Chain-link: diagonal lattice.
	var step := 9.0
	var d := x0 - fh
	while d < x1:
		var a := Vector2(maxf(d, x0), -fh + maxf(0.0, x0 - d))
		var b := Vector2(minf(d + fh, x1), -fh + minf(fh, x1 - d))
		draw_line(a, b, mesh, 1.0)
		var a2 := Vector2(maxf(d, x0), maxf(0.0, x0 - d) * -1.0)
		var b2 := Vector2(minf(d + fh, x1), -minf(fh, x1 - d))
		draw_line(a2, b2, mesh, 1.0)
		d += step


## The Grid: a translucent slab with a wireframe lattice that fades with
## depth, seeded lit cells, and hard glowing edges. Cyan top (walkable),
## magenta sides, so the floor always reads first.
func _draw_data() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := size.x
	var h := size.y
	var cyan := Color(0.35, 0.95, 1.0)
	var mag := Color(1.0, 0.3, 0.85)
	var deep := Color(0.02, 0.03, 0.09, 0.9)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color(0.06, 0.1, 0.22, 0.92), Color(0.06, 0.1, 0.22, 0.92), deep, deep]))
	var cell := 40.0
	var fade_h := minf(h, 600.0)
	var x := cell
	while x < w - 1.0:
		draw_line(Vector2(x, 0), Vector2(x, fade_h), Color(cyan, 0.07), 1.0)
		x += cell
	var y := cell
	while y < fade_h:
		var a := 0.1 * (1.0 - y / fade_h)
		draw_line(Vector2(0, y), Vector2(w, y), Color(cyan, a), 1.0)
		y += cell
	# Lit cells: data in transit.
	for i in int(w * minf(h, 400.0) / 9000.0):
		var cx := floorf(rng.randf_range(0.0, w / cell)) * cell
		var cy := floorf(rng.randf_range(0.0, minf(h, 400.0) / cell)) * cell
		if cx + cell > w:
			continue
		var c := cyan if rng.randf() < 0.7 else mag
		draw_rect(Rect2(cx + 3, cy + 3, cell - 6, cell - 6), Color(c, rng.randf_range(0.05, 0.18)))
	# Edges.
	for sx in [0.0, w]:
		draw_line(Vector2(sx, 0), Vector2(sx, fade_h), Color(mag, 0.55), 2.0)
		draw_line(Vector2(sx, 0), Vector2(sx, fade_h), Color(mag, 0.12), 8.0)
	_glow_line(Vector2(0, 0), Vector2(w, 0), cyan, 3.0)
	draw_line(Vector2(0, 0), Vector2(w, 0), Color(1, 1, 1, 0.8), 1.0)


## The Archive: the play layer is solid black, like every other world (the
## runner reads against the light memory-city behind, never against the
## floor). What makes it the Archive is the underside: the black mass breaks
## into scan slices and then points, as if it is still being written.
func _draw_archive() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := size.x
	var h := size.y
	var black := Color(0.035, 0.035, 0.045)
	var solid := minf(h, rng.randf_range(300.0, 460.0))
	var fade := minf(h, solid + 220.0)
	draw_rect(Rect2(0, 0, w, solid), black)
	# Slices under the solid mass, thinning and breaking up.
	var y := solid
	while y < fade:
		var k := (y - solid) / maxf(fade - solid, 1.0)
		var a := 0.0
		while a < w:
			var run := rng.randf_range(8.0, 70.0) * (1.0 - k * 0.6)
			var e := minf(a + run, w)
			if rng.randf() > 0.1 + k * 0.7:
				draw_line(Vector2(a, y), Vector2(e, y), Color(black, 1.0 - k * 0.5), 3.0 - k * 2.0)
			a = e + rng.randf_range(0.0, 6.0 + k * 50.0)
		y += 4.0 + k * 7.0
	# Points falling away.
	for i in int(w * 0.3):
		var py := fade + absf(rng.randfn(0.0, 55.0))
		if py < h:
			var sz := rng.randf_range(1.5, 3.5)
			draw_rect(Rect2(rng.randf() * w, py, sz, sz), Color(black, 0.9 * (1.0 - (py - fade) / 170.0)))
	# Bites of void out of the lower solid face, stepped like unloaded tiles.
	for i in int(w / 220.0):
		var cx := rng.randf_range(0.0, w - 40.0)
		var cw := rng.randf_range(18.0, 60.0)
		var ch := rng.randf_range(16.0, 70.0)
		draw_rect(Rect2(cx, solid - ch, cw, ch), Color(0.9, 0.895, 0.885))
		draw_rect(Rect2(cx + cw * 0.3, solid - ch - 12.0, cw * 0.4, 12.0), Color(0.9, 0.895, 0.885))
	# A faint rim along the top so edges read, and scan index ticks.
	draw_line(Vector2(0, 1), Vector2(w, 1), Color(1, 1, 1, 0.16), 1.0)
	var mx := 24.0
	while mx < w - 24.0:
		draw_line(Vector2(mx, 6), Vector2(mx, 11), Color(1, 1, 1, 0.07), 1.0)
		mx += 48.0


## Grass, trees and vines (overgrown). Static: drawn once and cached.
func _draw_overgrowth(rng: RandomNumberGenerator, w: float, h: float, c: Color) -> void:
	# Vines down the face first, so the roof growth sits on top of them.
	var vx := rng.randf_range(10.0, 60.0)
	while vx < w - 6.0:
		var vl := rng.randf_range(40.0, minf(260.0, h * 0.6))
		var pts := PackedVector2Array()
		var sway := rng.randf_range(4.0, 10.0)
		var ph := rng.randf() * TAU
		var y := 0.0
		while y <= vl:
			pts.append(Vector2(vx + sin(y * 0.03 + ph) * sway, y))
			y += 12.0
		draw_polyline(pts, Color(moss_color, 0.75), rng.randf_range(1.5, 3.0))
		# Leaves along the vine.
		for k in range(1, pts.size(), 2):
			var lp := pts[k]
			var side := -1.0 if k % 4 == 1 else 1.0
			draw_colored_polygon(PackedVector2Array([lp, lp + Vector2(side * 7.0, -3.0), lp + Vector2(side * 4.0, 4.0)]),
				Color(moss_color.lightened(0.08), 0.8))
		vx += rng.randf_range(30.0, 110.0)
	# Moss stain under the lip.
	draw_rect(Rect2(0, 1, w, 5), Color(moss_color, 0.5))
	# One jagged grass strip along the whole roof edge (one polygon).
	var g := PackedVector2Array([Vector2(w, 2), Vector2(0, 2)])
	var x := 0.0
	while x < w:
		var bw := rng.randf_range(3.0, 7.0)
		var bh := rng.randf_range(4.0, 14.0) * (1.6 if rng.randf() < 0.12 else 1.0)
		g.append(Vector2(minf(x + bw * 0.5 + rng.randf_range(-2.0, 2.0), w), -bh))
		x = minf(x + bw, w)
		g.append(Vector2(x, -rng.randf_range(0.0, 2.0)))
	draw_colored_polygon(g, c)
	# Grass tips catching the light.
	x = rng.randf_range(0.0, 30.0)
	while x < w:
		var th := rng.randf_range(5.0, 12.0)
		draw_line(Vector2(x, 0), Vector2(x + rng.randf_range(-3.0, 3.0), -th), Color(moss_color.lightened(0.25), 0.55), 1.0)
		x += rng.randf_range(10.0, 40.0)
	# Small trees and bushes grown out of the roof.
	var tx := rng.randf_range(60.0, 260.0)
	while tx < w - 60.0:
		if rng.randf() < 0.55:
			var th := rng.randf_range(50.0, 110.0)
			var lean := rng.randf_range(-14.0, 14.0)
			var top := Vector2(tx + lean, -th)
			draw_colored_polygon(PackedVector2Array([Vector2(tx - 4, 0), Vector2(tx + 4, 0), top + Vector2(2, 0), top - Vector2(2, 0)]), c)
			var r := rng.randf_range(20.0, 34.0)
			for k in 5:
				var o := Vector2(rng.randf_range(-r, r), rng.randf_range(-r * 0.6, r * 0.3))
				draw_circle(top + o, r * rng.randf_range(0.45, 0.75), c)
			draw_arc(top + Vector2(-r * 0.2, -r * 0.35), r * 0.6, PI * 1.05, PI * 1.6, 8, Color(moss_color.lightened(0.2), 0.6), 1.5)
		else:
			var bpos := Vector2(tx, 0)
			for k in 3:
				draw_circle(bpos + Vector2(k * 9.0 - 9.0, -8.0 - (k % 2) * 4.0), rng.randf_range(8.0, 12.0), c)
		tx += rng.randf_range(260.0, 520.0)
