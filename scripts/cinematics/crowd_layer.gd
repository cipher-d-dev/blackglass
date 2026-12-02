@tool
class_name CrowdLayer
extends Node2D
## A street crowd of simple silhouettes. Calm: idle sway, a few arms raised
## at the fireworks. panic(): everyone scatters left and right and thins out.

@export var width: float = 1200.0
@export var count: int = 70
@export var color: Color = Color(0.03, 0.035, 0.05)
@export var rim: Color = Color(1.0, 0.7, 0.4, 0.35)
@export var seed_value: int = 5

var _people: Array[Dictionary] = []
var _panic: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		_people.append({
			"x": rng.randf() * width,
			"h": rng.randf_range(30.0, 44.0),
			"phase": rng.randf() * TAU,
			"cheer": rng.randf() < 0.25,
			"dir": -1.0 if rng.randf() < 0.5 else 1.0,
			"speed": rng.randf_range(120.0, 260.0),
			"depth": rng.randf_range(0.0, 14.0),
		})


func panic() -> void:
	_panic = 0.001


func _process(delta: float) -> void:
	_time += delta
	if _panic > 0.0:
		_panic += delta
		for p in _people:
			p.x += float(p.dir) * float(p.speed) * delta
	queue_redraw()


func _draw() -> void:
	for p in _people:
		var x: float = p.x
		var h: float = p.h
		var y: float = p.depth
		var a := 1.0
		if _panic > 0.0:
			a = clampf(1.0 - (_panic - 0.8) / 1.5, 0.0, 1.0)
			if x < -60.0 or x > width + 60.0:
				continue
		var sway := sin(_time * 2.0 + float(p.phase)) * 1.5
		var run_bob := absf(sin(_time * 14.0 + float(p.phase))) * 4.0 if _panic > 0.0 else 0.0
		var base := Vector2(x + sway, y - run_bob)
		var c := Color(color, a)
		# Rim from the festival / fire glow behind.
		draw_rect(Rect2(base + Vector2(-5.5, -h), Vector2(11, h * 0.62)), Color(rim, rim.a * a))
		draw_rect(Rect2(base + Vector2(-5, -h + 1), Vector2(10, h * 0.62)), c)
		draw_rect(Rect2(base + Vector2(-4, -h * 0.4), Vector2(3.5, h * 0.4)), c)
		draw_rect(Rect2(base + Vector2(0.5, -h * 0.4), Vector2(3.5, h * 0.4)), c)
		draw_circle(base + Vector2(0, -h - 4), 5.0, c)
		if bool(p.cheer) and _panic <= 0.0:
			var arm := -h * 0.9 - 10.0 - absf(sin(_time * 3.0 + float(p.phase))) * 4.0
			draw_line(base + Vector2(4, -h * 0.9), base + Vector2(8, arm), c, 2.5)
