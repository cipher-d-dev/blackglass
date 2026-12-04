@tool
class_name SkyBackdrop
extends Node2D
## Night sky behind the city: layered gradient, emergency glow on the horizon,
## smoke plumes rising from the attacked district and sweeping searchlights.
## Drawn procedurally (no textures) so it stays sharp at any resolution.

@export var size: Vector2 = Vector2(1280, 720):
	set(v): size = v; queue_redraw()
@export var zenith_color: Color = Color(0.02, 0.025, 0.045):
	set(v): zenith_color = v; queue_redraw()
@export var mid_color: Color = Color(0.05, 0.065, 0.1):
	set(v): mid_color = v; queue_redraw()
@export var horizon_color: Color = Color(0.16, 0.1, 0.11):
	set(v): horizon_color = v; queue_redraw()
## Emergency glow from the burning festival district.
@export var glow_color: Color = Color(1.0, 0.36, 0.16, 0.55):
	set(v): glow_color = v; queue_redraw()
@export_range(0.0, 1.0) var glow_center_x: float = 0.68:
	set(v): glow_center_x = v; queue_redraw()
@export_range(0.0, 1.0) var horizon_y: float = 0.72:
	set(v): horizon_y = v; queue_redraw()
@export var smoke_color: Color = Color(0.035, 0.035, 0.05, 0.85):
	set(v): smoke_color = v; queue_redraw()
@export var searchlight_color: Color = Color(0.55, 0.85, 1.0, 0.10):
	set(v): searchlight_color = v; queue_redraw()
@export var searchlight_count: int = 3:
	set(v): searchlight_count = v; queue_redraw()
@export var animate: bool = true
@export var seed_value: int = 7:
	set(v): seed_value = v; queue_redraw()

var _time: float = 0.0
var _clock: float = 0.0


func _process(delta: float) -> void:
	if animate:
		_time += delta
		_clock += delta
		if _clock >= 1.0 / 15.0:  # Smoke and searchlights move slowly.
			_clock = 0.0
			queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var hy := h * horizon_y
	# Sky gradient in two bands: zenith -> mid -> horizon.
	_vgrad(Rect2(0, 0, w, hy * 0.55), zenith_color, mid_color)
	_vgrad(Rect2(0, hy * 0.55, w, hy * 0.45), mid_color, horizon_color)
	_vgrad(Rect2(0, hy, w, h - hy), horizon_color, horizon_color.darkened(0.3))

	# Emergency glow: stacked soft ellipses rising from the horizon.
	var gx := w * glow_center_x
	for i in 6:
		var t := float(i) / 5.0
		var rx := lerpf(w * 0.55, w * 0.06, t)
		var ry := lerpf(h * 0.42, h * 0.04, t)
		var c := glow_color
		c.a = glow_color.a * 0.3 * (0.4 + t)
		_ellipse(Vector2(gx, hy), Vector2(rx, ry), c)

	# Smoke plumes: chains of soft puffs drifting with the wind.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for p in 3:
		var base := Vector2(gx + rng.randf_range(-w * 0.12, w * 0.12), hy)
		var drift := rng.randf_range(0.25, 0.55)
		var puffs := 12
		for i in puffs:
			var t := float(i) / float(puffs - 1)
			var y := base.y - t * h * rng.randf_range(0.55, 0.7)
			var sway := sin(t * 5.0 + _time * 0.15 + float(p)) * 18.0
			var x := base.x - t * t * w * drift + sway
			var r := lerpf(18.0, 110.0, t) * rng.randf_range(0.85, 1.15)
			var c := smoke_color
			# Underside of the smoke catches the fire glow near the horizon.
			c = c.lerp(glow_color.darkened(0.45), clampf(1.0 - t * 2.2, 0.0, 1.0) * 0.6)
			c.a = smoke_color.a * (1.0 - t * 0.85) * 0.5
			Draw2D.circle(self, Vector2(x, y), r, c)

	# Searchlights: long tapered beams from the city, slowly sweeping.
	for i in searchlight_count:
		var origin := Vector2(w * (0.12 + 0.34 * float(i)) + rng.randf_range(-40, 40), hy + 10)
		var ang := deg_to_rad(-90.0 + sin(_time * 0.25 + float(i) * 2.1) * 24.0 + rng.randf_range(-12, 12))
		var length := h * 1.1
		var spread := deg_to_rad(2.2)
		var tip_a := origin + Vector2.from_angle(ang - spread) * length
		var tip_b := origin + Vector2.from_angle(ang + spread) * length
		var faint := searchlight_color
		faint.a = 0.0
		Draw2D.polygon(self, PackedVector2Array([origin, tip_a, tip_b]),
			PackedColorArray([searchlight_color, faint, faint]))


func _vgrad(r: Rect2, top: Color, bottom: Color) -> void:
	Draw2D.polygon(self, 
		PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * float(i) / 40.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	Draw2D.colored_polygon(self, pts, color)
