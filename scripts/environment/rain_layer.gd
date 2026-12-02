@tool
class_name RainLayer
extends Node2D
## Cheap screen-space rain: a fixed pool of streaks scrolled by time and
## drawn with a single draw_multiline call. No particles or textures.

@export var area: Vector2 = Vector2(1400, 800)
@export var count: int = 140
@export var speed: float = 900.0
@export var wind: float = -0.22  # Horizontal slant as a fraction of fall speed.
@export var length_range: Vector2 = Vector2(10, 26)
@export var color: Color = Color(0.6, 0.8, 0.95, 0.16)
@export var seed_value: int = 3
@export var animate: bool = true

var _time: float = 0.0
var _x0 := PackedFloat32Array()
var _y0 := PackedFloat32Array()
var _spd := PackedFloat32Array()
var _len := PackedFloat32Array()
var _pts := PackedVector2Array()


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		_x0.append(rng.randf() * area.x)
		_y0.append(rng.randf() * area.y)
		_spd.append(speed * rng.randf_range(0.8, 1.2))
		_len.append(rng.randf_range(length_range.x, length_range.y))
	_pts.resize(count * 2)


func _process(delta: float) -> void:
	if animate:
		_time += delta
		queue_redraw()


func _draw() -> void:
	if _x0.size() != count:
		return
	var dir := Vector2(wind, 1.0).normalized()
	for i in count:
		var travel := _time * _spd[i]
		var p := Vector2(fposmod(_x0[i] + travel * wind, area.x), fposmod(_y0[i] + travel, area.y))
		_pts[i * 2] = p
		_pts[i * 2 + 1] = p + dir * _len[i]
	draw_multiline(_pts, color, 1.0)
