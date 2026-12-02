@tool
class_name Explosion
extends Node2D
## A building-scale blast: hot core, expanding fireball, debris streaks and
## rising smoke that lingers. Call detonate().

@export var scale_factor: float = 1.0

var _age: float = -1.0
var _rng := RandomNumberGenerator.new()
var _debris: Array[Vector2] = []


func _ready() -> void:
	_rng.seed = 77
	for i in 26:
		_debris.append(Vector2.from_angle(_rng.randf_range(-PI, 0.2)) * _rng.randf_range(120.0, 340.0))


func detonate() -> void:
	_age = 0.0


func _process(delta: float) -> void:
	if _age >= 0.0:
		_age += delta
		queue_redraw()


func _draw() -> void:
	if _age < 0.0:
		return
	var s := scale_factor
	var t := _age
	# Smoke column: grows and lingers.
	for i in 14:
		var k := float(i) / 13.0
		var rise := minf(t * 60.0, 260.0) * k
		var r := (30.0 + 70.0 * k) * minf(t * 0.8, 1.0) * s
		var c := Color(0.05, 0.045, 0.055, 0.55 * minf(t, 1.0))
		draw_circle(Vector2(sin(k * 5.0 + t * 0.4) * 20.0, -rise * s), r, c)
	# Fireball: a cluster of offset, churning blobs, not a clean disc.
	var f := clampf(t / 0.6, 0.0, 1.0)
	var fade := clampf(1.0 - (t - 0.5) / 2.5, 0.2, 1.0)
	var grow := (0.3 + 0.7 * f) * s
	for i in 9:
		var a := float(i) * 2.399 + t * 0.6
		var off := Vector2(cos(a), sin(a) * 0.7 - 0.25) * (40.0 + 25.0 * sin(t * 3.0 + float(i))) * grow
		var r := (55.0 + 20.0 * sin(float(i) * 1.7 + t * 4.0)) * grow
		draw_circle(off, r * 1.5, Color(0.9, 0.3, 0.1, 0.16 * fade))
		draw_circle(off, r, Color(1.0, 0.5 + 0.08 * sin(float(i)), 0.18, 0.4 * fade))
	for i in 5:
		var a2 := float(i) * 1.9 - t
		var off2 := Vector2(cos(a2), sin(a2) * 0.6) * 22.0 * grow
		draw_circle(off2, 26.0 * grow, Color(1.0, 0.85, 0.55, 0.75 * fade * clampf(1.4 - t, 0.0, 1.0)))
	# Initial white-hot core, gone quickly.
	if t < 0.5:
		draw_circle(Vector2.ZERO, 60.0 * s * (1.0 - t * 2.0), Color(1, 0.97, 0.9, 1.0 - t * 2.0))
	# Debris streaks in the first second.
	if t < 1.2:
		for d in _debris:
			var p := d * s * minf(t * 1.6, 1.0) + Vector2(0, 300.0 * t * t)
			draw_line(p, p - d.normalized() * 14.0, Color(1.0, 0.7, 0.4, 1.0 - t / 1.2), 2.0)
