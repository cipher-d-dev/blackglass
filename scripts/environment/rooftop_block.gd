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

## building = facade with roof props; girder = steel truss walkway / rail span.
@export_enum("building", "girder") var style: int = 0:
	set(v): style = v; queue_redraw()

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
		_anim.queue_redraw()


func _draw() -> void:
	if style == 1:
		_draw_girder()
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
				draw_line(Vector2(x, 20), Vector2(x, depth), Color(line, 0.28), 1.0)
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
					draw_line(Vector2(win.position.x - 2, win.end.y + 2), Vector2(win.end.x + 2, win.end.y + 2), Color(line, 0.35 * a), 2.0)
					if lit and rng.randf() < 0.5:  # Blinds.
						for k in 3:
							draw_line(Vector2(win.position.x, win.position.y + 6 + k * 8), Vector2(win.end.x, win.position.y + 6 + k * 8), Color(0, 0, 0, 0.25 * a), 1.0)
					x += cw
				y += 58.0
		_: # Industrial: ribbed panels, pipes with brackets, a service ladder, vents.
			var y := 24.0
			while y < depth:
				draw_line(Vector2(0, y), Vector2(w, y), Color(line, 0.12 * fadeout.call(y)), 1.0)
				y += 16.0
			for k in rng.randi_range(1, 3):
				var px := rng.randf_range(20.0, w - 30.0)
				draw_rect(Rect2(px, 16, 7, depth - 16), Color(body_color.lightened(0.03), 0.9))
				draw_line(Vector2(px + 1, 16), Vector2(px + 1, depth), Color(line, 0.35), 1.0)
				var by := 60.0
				while by < depth:
					draw_rect(Rect2(px - 3, by, 13, 4), body_color.lightened(0.05))
					by += 120.0
			var lx := rng.randf_range(w * 0.6, w - 40.0)
			draw_line(Vector2(lx, 20), Vector2(lx, depth * 0.7), Color(line, 0.3), 1.5)
			draw_line(Vector2(lx + 16, 20), Vector2(lx + 16, depth * 0.7), Color(line, 0.3), 1.5)
			var ry := 30.0
			while ry < depth * 0.7:
				draw_line(Vector2(lx, ry), Vector2(lx + 16, ry), Color(line, 0.25), 1.0)
				ry += 12.0
			for k in rng.randi_range(1, 3):
				var vr := Rect2(rng.randf_range(20, w - 60), rng.randf_range(40, minf(300.0, depth - 40)), 34, 22)
				draw_rect(vr, Color(0, 0, 0, 0.3))
				for g in 4:
					draw_line(vr.position + Vector2(3, 4 + g * 5), vr.position + Vector2(31, 4 + g * 5), Color(line, 0.3), 1.0)
	# Facade-mounted AC units near the top on wide buildings.
	if w > 260.0:
		for k in rng.randi_range(0, 2):
			var u := Rect2(rng.randf_range(20, w - 60), rng.randf_range(60, 160), 36, 24)
			draw_rect(u, body_color.lightened(0.025))
			draw_arc(u.get_center(), 8.0, 0, TAU, 14, Color(line, 0.35), 1.0)
			draw_line(Vector2(u.position.x + 4, u.end.y), Vector2(u.position.x + 4, u.end.y + 10), Color(line, 0.25), 1.0)
	# Grime: faint vertical streaks under the cornice.
	for k in int(w / 70.0):
		var gx := rng.randf_range(0, w)
		draw_line(Vector2(gx, 20), Vector2(gx, rng.randf_range(60, 180)), Color(0, 0, 0, 0.12), rng.randf_range(2, 6))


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
	var px := 0.0 if wall_run_left else w - 10.0
	var strip := Rect2(px, 24, 10, minf(h - 40.0, 220.0))
	_anim.draw_rect(strip, Color(accent_color, 0.08))
	var chev_dir := -1.0 if wall_run_left else 1.0
	var y := strip.position.y + 8.0
	var idx := 0
	while y < strip.end.y - 8.0:
		var pulse := 0.35 + 0.45 * clampf(sin(_time * 4.0 - float(idx) * 0.6), 0.0, 1.0)
		var cx := strip.get_center().x
		_anim.draw_polyline(PackedVector2Array([
			Vector2(cx - 4 * chev_dir, y + 6), Vector2(cx + 3 * chev_dir, y), Vector2(cx - 4 * chev_dir, y - 6)]),
			Color(accent_color, pulse), 2.0)
		y += 18.0
		idx += 1
	_glow_line_anim(Vector2(px if wall_run_left else px + 10, strip.position.y),
		Vector2(px if wall_run_left else px + 10, strip.end.y), accent_color, 1.5)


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
