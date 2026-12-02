@tool
class_name RoomInterior
extends Node2D
## Inside of a high-floor server room, drawn behind the player: back wall,
## server racks with blinking status lights, a toppled rack, cyan monitor
## glow, sparks and a pulsing red alarm. Decorative only.

@export var size: Vector2 = Vector2(480, 240):
	set(v): size = v; queue_redraw()
@export var seed_value: int = 3

var _time: float = 0.0
var _clock: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	if _clock >= 1.0 / 15.0 and (Engine.is_editor_hint() or OnScreen.check(self, 600.0)):
		_clock = 0.0
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Back wall with a cool-to-warm gradient (screens left, fire outside right).
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color(0.04, 0.06, 0.09), Color(0.09, 0.05, 0.05), Color(0.12, 0.06, 0.05), Color(0.03, 0.05, 0.07)]))
	for x in range(0, int(w), 60):
		draw_line(Vector2(x, 0), Vector2(x, h), Color(0.1, 0.13, 0.17, 0.5), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# Server racks.
	var x := 24.0
	var i := 0
	while x < w - 120.0:
		var rw := 46.0
		var rh := h * rng.randf_range(0.7, 0.88)
		var r := Rect2(x, h - rh, rw, rh)
		draw_rect(r, Color(0.025, 0.03, 0.04))
		draw_rect(r, Color(0.3, 0.6, 0.75, 0.25), false, 1.0)
		for k in int(rh / 10.0):
			var on := sin(_time * rng.randf_range(2.0, 9.0) + float(k + i * 7)) > 0.2
			var c := Color(0.45, 0.92, 1.0) if rng.randf() < 0.8 else Color(1.0, 0.4, 0.25)
			if on:
				draw_rect(Rect2(x + 6 + float(k % 3) * 12, h - rh + 6 + float(k) * 10, 6, 2), Color(c, 0.85))
		x += rw + rng.randf_range(14.0, 30.0)
		i += 1
	# A toppled rack on the floor.
	draw_colored_polygon(PackedVector2Array([Vector2(w - 170, h), Vector2(w - 150, h - 34), Vector2(w - 60, h - 20), Vector2(w - 70, h)]), Color(0.03, 0.035, 0.045))
	# Monitor glow.
	var mon := Rect2(w * 0.38, h * 0.3, 70, 40)
	draw_rect(mon.grow(14), Color(0.45, 0.9, 1.0, 0.06 + 0.03 * sin(_time * 5.0)))
	draw_rect(mon, Color(0.12, 0.3, 0.38))
	for k in 4:
		draw_line(mon.position + Vector2(8, 9 + k * 8), mon.position + Vector2(8 + rng.randf_range(20, 55), 9 + k * 8), Color(0.5, 0.95, 1.0, 0.7), 2.0)
	# Pulsing alarm light near the ceiling.
	var alarm := 0.5 + 0.5 * sin(_time * 6.0)
	draw_circle(Vector2(w * 0.7, 12), 60.0, Color(1.0, 0.25, 0.15, 0.06 * alarm))
	draw_circle(Vector2(w * 0.7, 12), 5.0, Color(1.0, 0.3, 0.2, 0.5 + 0.5 * alarm))
	# Sparks from the toppled rack.
	if fmod(_time, 1.7) < 0.25:
		for k in 5:
			var p := Vector2(w - 150 + float(k) * 6, h - 30)
			draw_line(p, p + Vector2(float(k) * 3 - 6, -14 - float(k) * 3), Color(1.0, 0.8, 0.5, 0.8), 1.5)
