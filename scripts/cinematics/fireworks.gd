@tool
class_name Fireworks
extends Node2D
## Festival fireworks: periodic radial bursts in gold / teal / white over an
## area. stop() lets the last bursts fade and launches no more.

@export var area: Rect2 = Rect2(0, 0, 1200, 300)
@export var interval: float = 0.55
@export var seed_value: int = 9

const COLORS: Array[Color] = [Color(1.0, 0.8, 0.45), Color(0.45, 0.92, 1.0), Color(1, 1, 1), Color(1.0, 0.55, 0.3)]

var _bursts: Array[Dictionary] = []
var _clock: float = 0.0
var _stopped: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = seed_value


func stop() -> void:
	_stopped = true


func _process(delta: float) -> void:
	_clock += delta
	if not _stopped and _clock >= interval:
		_clock = 0.0
		_bursts.append({
			"pos": area.position + Vector2(_rng.randf() * area.size.x, _rng.randf() * area.size.y),
			"color": COLORS[_rng.randi() % COLORS.size()],
			"age": 0.0,
			"size": _rng.randf_range(50.0, 110.0),
			"rays": _rng.randi_range(14, 22),
		})
	for b in _bursts:
		b.age = float(b.age) + delta
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return float(b.age) < 1.6)
	queue_redraw()


func _draw() -> void:
	for b in _bursts:
		var t := float(b.age) / 1.6
		var e := 1.0 - pow(1.0 - minf(t * 1.6, 1.0), 3.0)
		var r := float(b.size) * e
		var c: Color = b.color
		var a := 1.0 - t
		var p: Vector2 = b.pos + Vector2(0, t * t * 40.0)  # Sparks droop.
		draw_circle(p, r * 1.1, Color(c, 0.05 * a))
		var n := int(b.rays)
		for i in n:
			var ang := TAU * float(i) / float(n)
			var d := Vector2.from_angle(ang)
			draw_line(p + d * r * 0.55, p + d * r, Color(c, 0.85 * a), 2.0)
			draw_circle(p + d * r, 1.8, Color(c, a))
