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
	Draw2D.polygon(self, PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color(0.04, 0.06, 0.09), Color(0.09, 0.05, 0.05), Color(0.12, 0.06, 0.05), Color(0.03, 0.05, 0.07)]))
	for x in range(0, int(w), 60):
		Draw2D.line(self, Vector2(x, 0), Vector2(x, h), Color(0.1, 0.13, 0.17, 0.5), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# Far row of racks (depth): darker, shorter, tiny lights.
	var fx := 8.0
	while fx < w - 60.0:
		var fh := h * 0.62
		Draw2D.rect(self, Rect2(fx, h - fh - 18.0, 30, fh), Color(0.035, 0.045, 0.06))
		for k in int(fh / 9.0):
			if sin(_time * (3.0 + float(k % 5)) + fx * 0.3 + float(k)) > 0.4:
				Draw2D.rect(self, Rect2(fx + 4 + float(k % 2) * 14, h - fh - 14.0 + float(k) * 9.0, 3, 1.5), Color(0.45, 0.92, 1.0, 0.45))
		fx += 38.0
	# Ceiling: cable tray, light panels (one flickering), loose cables.
	Draw2D.rect(self, Rect2(0, 10, w, 8), Color(0.07, 0.08, 0.1))
	for k in int(w / 14.0):
		Draw2D.line(self, Vector2(float(k) * 14.0, 10), Vector2(float(k) * 14.0 + 6, 18), Color(0.12, 0.13, 0.16), 1.0)
	for k in 3:
		var lx := w * (0.15 + 0.3 * float(k))
		var on := 1.0 if k != 1 else (1.0 if sin(_time * 23.0) > 0.3 and fmod(_time, 2.3) > 0.4 else 0.15)
		Draw2D.rect(self, Rect2(lx, 20, 70, 4), Color(0.85, 0.95, 1.0, 0.75 * on))
		Draw2D.polygon(self, PackedVector2Array([Vector2(lx, 24), Vector2(lx + 70, 24), Vector2(lx + 110, h), Vector2(lx - 40, h)]),
			PackedColorArray([Color(0.7, 0.9, 1.0, 0.08 * on), Color(0.7, 0.9, 1.0, 0.08 * on), Color(0.7, 0.9, 1.0, 0.0), Color(0.7, 0.9, 1.0, 0.0)]))
	for k in 3:
		var cx := w * 0.55 + float(k) * 10.0
		var pts := PackedVector2Array()
		for q in 8:
			var f := float(q) / 7.0
			pts.append(Vector2(cx + sin(f * 3.0 + float(k) + _time * 0.8) * 6.0 * f, 18.0 + f * (40.0 + 14.0 * float(k))))
		Draw2D.polyline(self, pts, Color(0.02, 0.02, 0.03), 2.0)
	# Warm fire light spilling in from the window (right side).
	Draw2D.polygon(self, PackedVector2Array([Vector2(w, 0), Vector2(w, h), Vector2(w * 0.35, h), Vector2(w * 0.7, 0)]),
		PackedColorArray([Color(1.0, 0.5, 0.25, 0.14), Color(1.0, 0.5, 0.25, 0.2), Color(1.0, 0.5, 0.25, 0.0), Color(1.0, 0.5, 0.25, 0.0)]))
	# Server racks.
	var x := 24.0
	var i := 0
	while x < w - 120.0:
		var rw := 46.0
		var rh := h * rng.randf_range(0.7, 0.88)
		var r := Rect2(x, h - rh, rw, rh)
		Draw2D.rect(self, r, Color(0.025, 0.03, 0.04))
		Draw2D.rect(self, r, Color(0.3, 0.6, 0.75, 0.25), false, 1.0)
		for k in int(rh / 10.0):
			var on := sin(_time * rng.randf_range(2.0, 9.0) + float(k + i * 7)) > 0.2
			var c := Color(0.45, 0.92, 1.0) if rng.randf() < 0.8 else Color(1.0, 0.4, 0.25)
			if on:
				Draw2D.rect(self, Rect2(x + 6 + float(k % 3) * 12, h - rh + 6 + float(k) * 10, 6, 2), Color(c, 0.85))
		x += rw + rng.randf_range(14.0, 30.0)
		i += 1
	# Glossy floor strip with reflections of the lights.
	Draw2D.rect(self, Rect2(0, h - 6, w, 6), Color(0.08, 0.09, 0.11))
	Draw2D.rect(self, Rect2(w * 0.55, h - 6, w * 0.45, 6), Color(1.0, 0.5, 0.25, 0.25))
	# Dust in the light.
	for k in 14:
		var dp := Vector2(fposmod(float(k) * 61.0 + _time * 6.0, w), fposmod(float(k) * 37.0 - _time * 4.0, h))
		Draw2D.circle(self, dp, 1.0, Color(1.0, 0.8, 0.6, 0.35))
	# A toppled rack on the floor.
	Draw2D.colored_polygon(self, PackedVector2Array([Vector2(w - 170, h), Vector2(w - 150, h - 34), Vector2(w - 60, h - 20), Vector2(w - 70, h)]), Color(0.03, 0.035, 0.045))
	# Monitor glow.
	var mon := Rect2(w * 0.38, h * 0.3, 70, 40)
	Draw2D.rect(self, mon.grow(14), Color(0.45, 0.9, 1.0, 0.06 + 0.03 * sin(_time * 5.0)))
	Draw2D.rect(self, mon, Color(0.12, 0.3, 0.38))
	draw_string(ThemeDB.fallback_font, mon.position + Vector2(5, 11), "BLACKGLASS", HORIZONTAL_ALIGNMENT_LEFT, 64, 8, Color(0.6, 1.0, 1.0, 0.9))
	for k in 3:
		Draw2D.line(self, mon.position + Vector2(6, 18 + k * 7), mon.position + Vector2(6 + rng.randf_range(20, 55), 18 + k * 7), Color(0.5, 0.95, 1.0, 0.6), 2.0)
	# Pulsing alarm light near the ceiling.
	var alarm := 0.5 + 0.5 * sin(_time * 6.0)
	Draw2D.circle(self, Vector2(w * 0.7, 12), 60.0, Color(1.0, 0.25, 0.15, 0.06 * alarm))
	Draw2D.circle(self, Vector2(w * 0.7, 12), 5.0, Color(1.0, 0.3, 0.2, 0.5 + 0.5 * alarm))
	# Sparks from the toppled rack.
	if fmod(_time, 1.7) < 0.25:
		for k in 5:
			var p := Vector2(w - 150 + float(k) * 6, h - 30)
			Draw2D.line(self, p, p + Vector2(float(k) * 3 - 6, -14 - float(k) * 3), Color(1.0, 0.8, 0.5, 0.8), 1.5)
