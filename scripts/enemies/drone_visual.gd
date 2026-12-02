@tool
class_name DroneVisual
extends Node2D
## SENTINEL security drone body + scanning spotlight. Visual only; behaviour
## comes in Phase 4. Red is reserved for threats, so the eye and the beam
## are the most saturated red in any scene.

@export var body_color: Color = Color(0.03, 0.035, 0.045)
@export var rim_color: Color = Color(0.5, 0.6, 0.7, 0.6)
@export var eye_color: Color = Color(1.0, 0.18, 0.12)
## Beam direction in degrees (0 = straight down, positive = toward +x).
@export var beam_angle: float = 20.0
@export var beam_length: float = 380.0
@export var beam_spread: float = 14.0
@export var beam_alpha: float = 0.16
@export var animate: bool = true

var _time: float = 0.0


func _process(delta: float) -> void:
	if animate:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var bob := Vector2(0, sin(_time * 2.4) * 3.0)
	var eye := Vector2(0, 6) + bob
	# Spotlight cone, drawn first so the body sits on top of it.
	var a := deg_to_rad(beam_angle + sin(_time * 0.9) * 6.0)
	var spread := deg_to_rad(beam_spread)
	var l := Vector2(sin(a - spread), cos(a - spread)) * beam_length
	var r := Vector2(sin(a + spread), cos(a + spread)) * beam_length
	var clear := Color(eye_color, 0.0)
	draw_polygon(PackedVector2Array([eye, eye + l, eye + r]),
		PackedColorArray([Color(eye_color, beam_alpha), clear, clear]))
	draw_polygon(PackedVector2Array([eye, eye + l * 0.55, eye + r * 0.55]),
		PackedColorArray([Color(eye_color, beam_alpha * 0.8), clear, clear]))

	# Body: angular hull with two rotor pods.
	var hull := PackedVector2Array([
		Vector2(-22, -4), Vector2(-12, -12), Vector2(12, -12), Vector2(22, -4),
		Vector2(14, 8), Vector2(-14, 8)])
	for i in hull.size():
		hull[i] += bob
	draw_colored_polygon(hull, body_color)
	draw_polyline(PackedVector2Array([hull[0], hull[1], hull[2], hull[3]]), rim_color, 1.2)
	for sx in [-30.0, 30.0]:
		var pod := Vector2(sx, -10) + bob
		draw_line(Vector2(sx * 0.6, -6) + bob, pod, body_color, 3.0)
		draw_rect(Rect2(pod - Vector2(6, 3), Vector2(12, 6)), body_color)
		# Blurred rotor disc.
		var spin := 0.5 + 0.5 * sin(_time * 40.0 + sx)
		draw_line(pod + Vector2(-14, -4), pod + Vector2(14, -4), Color(rim_color, 0.15 + 0.2 * spin), 2.0)

	# Eye: hot core with halo.
	var flick := 0.85 + 0.15 * sin(_time * 9.0)
	draw_circle(eye, 14.0, Color(eye_color, 0.10 * flick))
	draw_circle(eye, 7.0, Color(eye_color, 0.28 * flick))
	draw_circle(eye, 3.2, Color(1.0, 0.75, 0.7, flick))
