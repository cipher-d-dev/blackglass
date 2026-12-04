@tool
class_name StringLights
extends Node2D
## Festival string lights sagging between two points; some bulbs are dead,
## a few flicker. Decorative. `end_point` is relative to this node.

@export var end_point: Vector2 = Vector2(300, 0):
	set(v): end_point = v; queue_redraw()
@export var sag: float = 40.0:
	set(v): sag = v; queue_redraw()
@export var bulb_spacing: float = 22.0:
	set(v): bulb_spacing = v; queue_redraw()
@export var seed_value: int = 1:
	set(v): seed_value = v; queue_redraw()
## Fraction of bulbs still working after the attack.
@export_range(0.0, 1.0) var alive_ratio: float = 0.55:
	set(v): alive_ratio = v; queue_redraw()

const COLORS: Array[Color] = [Color(1.0, 0.78, 0.4), Color(0.45, 0.88, 1.0), Color(1.0, 0.6, 0.35)]

var _time: float = 0.0
var _clock: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	if _clock >= 0.1 and (Engine.is_editor_hint() or OnScreen.check(self, 700.0)):
		_clock = 0.0
		queue_redraw()


func _point(t: float) -> Vector2:
	var p := Vector2.ZERO.lerp(end_point, t)
	p.y += sag * 4.0 * t * (1.0 - t)
	return p


func _draw() -> void:
	var length := end_point.length()
	var segs := maxi(8, int(length / 12.0))
	var wire := PackedVector2Array()
	for i in segs + 1:
		wire.append(_point(float(i) / float(segs)))
	Draw2D.polyline(self, wire, Color(0.05, 0.055, 0.07), 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var count := maxi(2, int(length / bulb_spacing))
	for i in count:
		var t := (float(i) + 0.5) / float(count)
		var p := _point(t) + Vector2(0, 4)
		var alive := rng.randf() < alive_ratio
		var c := COLORS[rng.randi() % COLORS.size()]
		var flickers := rng.randf() < 0.15
		if not alive:
			Draw2D.circle(self, p, 2.5, Color(0.08, 0.08, 0.1))
			continue
		var a := 1.0
		if flickers:
			a = 0.25 if fmod(_time * 7.0 + float(i), 2.0) < 0.4 else 1.0
		Draw2D.circle(self, p, 9.0, Color(c, 0.08 * a))
		Draw2D.circle(self, p, 2.8, Color(c, 0.95 * a))
