@tool
class_name DroneVisual
extends Node2D
## SENTINEL security drone body + scanning spotlight. Purely visual: the
## SentinelDrone script drives the beam and state flags. Red is reserved for
## threats, so the eye and the beam are the most saturated red in any scene.

@export var body_color: Color = Color(0.03, 0.035, 0.045)
@export var rim_color: Color = Color(0.5, 0.6, 0.7, 0.6)
@export var eye_color: Color = Color(1.0, 0.18, 0.12)
## Beam direction in degrees (0 = straight down, positive = toward +x).
@export var beam_angle: float = 20.0
@export var beam_length: float = 380.0
@export var beam_spread: float = 14.0
@export var beam_alpha: float = 0.16
@export var beam_enabled: bool = true
## Decorative drones sway their beam on their own; driven drones don't.
@export var auto_sweep: bool = true
@export var animate: bool = true
## Larger body, for the chase hunter.
@export var heavy: bool = false

## 0 = searching, 1 = locked on (beam narrows and brightens).
var alert: float = 0.0
var stunned: bool = false
var disabled: bool = false
## Telegraph line to where a shot is about to go (local space), or zero.
var aim_line: Vector2 = Vector2.ZERO
var aim_strength: float = 0.0

var _time: float = 0.0


func _process(delta: float) -> void:
	if animate:
		_time += delta
		if Engine.is_editor_hint() or OnScreen.check(self, 700.0):
			queue_redraw()


func _draw() -> void:
	var bob := Vector2(0, sin(_time * 2.4) * 3.0) if not stunned else Vector2(sin(_time * 40.0) * 2.0, 0)
	var size := 1.35 if heavy else 1.0
	var eye := Vector2(0, 6 * size) + bob

	# Spotlight cone, drawn first so the body sits on top of it.
	if beam_enabled and not stunned and not disabled:
		var sweep := sin(_time * 0.9) * 6.0 if auto_sweep else 0.0
		var a := deg_to_rad(beam_angle + sweep)
		var spread := deg_to_rad(lerpf(beam_spread, beam_spread * 0.45, alert))
		var alpha := lerpf(beam_alpha, beam_alpha * 2.2, alert)
		var l := Vector2(sin(a - spread), cos(a - spread)) * beam_length
		var r := Vector2(sin(a + spread), cos(a + spread)) * beam_length
		var clear := Color(eye_color, 0.0)
		draw_polygon(PackedVector2Array([eye, eye + l, eye + r]),
			PackedColorArray([Color(eye_color, alpha), clear, clear]))
		draw_polygon(PackedVector2Array([eye, eye + l * 0.55, eye + r * 0.55]),
			PackedColorArray([Color(eye_color, alpha * 0.8), clear, clear]))

	# Shot telegraph: a thin line that thickens as the shot charges.
	if aim_strength > 0.0 and not stunned:
		draw_line(eye, eye + aim_line, Color(eye_color, 0.25 + 0.6 * aim_strength), 1.0 + 3.0 * aim_strength)

	# Body: angular hull with two rotor pods.
	var hull := PackedVector2Array([
		Vector2(-22, -4), Vector2(-12, -12), Vector2(12, -12), Vector2(22, -4),
		Vector2(14, 8), Vector2(-14, 8)])
	for i in hull.size():
		hull[i] = hull[i] * size + bob
	draw_colored_polygon(hull, body_color)
	draw_polyline(PackedVector2Array([hull[0], hull[1], hull[2], hull[3]]), rim_color, 1.2)
	for sx in [-30.0 * size, 30.0 * size]:
		var pod := Vector2(sx, -10 * size) + bob
		draw_line(Vector2(sx * 0.6, -6) + bob, pod, body_color, 3.0)
		draw_rect(Rect2(pod - Vector2(6, 3) * size, Vector2(12, 6) * size), body_color)
		var spin := 0.5 + 0.5 * sin(_time * 40.0 + sx)
		if stunned or disabled:
			spin = 0.1
		draw_line(pod + Vector2(-14, -4) * size, pod + Vector2(14, -4) * size, Color(rim_color, 0.15 + 0.2 * spin), 2.0)

	# Eye: hot core with halo; dark and sparking when stunned.
	if stunned or disabled:
		draw_circle(eye, 3.2 * size, Color(0.25, 0.08, 0.06))
		if fmod(_time * 7.0, 1.0) < 0.35:
			var sp := Vector2(sin(_time * 31.0), cos(_time * 17.0)) * 14.0 * size
			draw_line(eye + sp, eye + sp * 1.5 + Vector2(4, -3), Color(0.55, 0.9, 1.0, 0.9), 2.0)
			draw_line(eye - sp * 0.6, eye - sp * 0.9 + Vector2(-3, 4), Color(0.55, 0.9, 1.0, 0.7), 1.5)
		return
	var flick := 0.85 + 0.15 * sin(_time * 9.0)
	var glow := 1.0 + alert * 0.6
	draw_circle(eye, 14.0 * size * glow, Color(eye_color, 0.10 * flick))
	draw_circle(eye, 7.0 * size, Color(eye_color, 0.28 * flick * glow))
	draw_circle(eye, 3.2 * size, Color(1.0, 0.75, 0.7, flick))
