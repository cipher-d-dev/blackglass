@tool
class_name RainLayer
extends Node2D
## Cheap screen-space rain: a fixed pool of streaks scrolled by time.
## No particles or textures, so it costs almost nothing on mobile.

@export var area: Vector2 = Vector2(1400, 800)
@export var count: int = 140
@export var speed: float = 900.0
@export var wind: float = -0.22  # Horizontal slant as a fraction of fall speed.
@export var length_range: Vector2 = Vector2(10, 26)
@export var color: Color = Color(0.6, 0.8, 0.95, 0.16)
@export var seed_value: int = 3
@export var animate: bool = true

var _time: float = 0.0


func _process(delta: float) -> void:
	if animate:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var dir := Vector2(wind, 1.0).normalized()
	for i in count:
		var x0 := rng.randf() * area.x
		var y0 := rng.randf() * area.y
		var spd := speed * rng.randf_range(0.8, 1.2)
		var l := rng.randf_range(length_range.x, length_range.y)
		var a := color.a * rng.randf_range(0.4, 1.0)
		var travel := _time * spd
		var y := fposmod(y0 + travel, area.y)
		var x := fposmod(x0 + travel * wind, area.x)
		draw_line(Vector2(x, y), Vector2(x, y) + dir * l, Color(color, a), 1.0)
