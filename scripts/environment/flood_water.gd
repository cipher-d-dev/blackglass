class_name FloodWater
extends Node2D
## The Undercity's floodwater (District 11): one dark sheet across the whole
## district at this node's y, drawn in front of the buildings so their bases
## sink into it, with a slow shine moving on the surface near the camera.
## Purely visual: the level's kill_y sits just under the surface.

@export var x_range: Vector2 = Vector2(-3000.0, 40000.0)
@export var depth: float = 2600.0
@export var water_color: Color = Color(0.03, 0.11, 0.13, 0.9)
@export var shine_color: Color = Color(0.45, 0.85, 0.9, 0.55)

var _surface: Node2D
var _t: float = 0.0


func _ready() -> void:
	z_index = 3
	_surface = Node2D.new()
	_surface.draw.connect(_draw_surface)
	add_child(_surface)


func _process(delta: float) -> void:
	_t += delta
	_surface.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(x_range.x, 0.0, x_range.y - x_range.x, depth), water_color)
	# A faint lighter band just under the surface.
	draw_rect(Rect2(x_range.x, 0.0, x_range.y - x_range.x, 40.0), Color(0.12, 0.32, 0.36, 0.45))


func _draw_surface() -> void:
	var cam := get_viewport().get_camera_2d()
	var cx := cam.get_screen_center_position().x - global_position.x if cam != null else 0.0
	var x0 := cx - 1100.0
	var x1 := cx + 1100.0
	_surface.draw_line(Vector2(x0, 0.0), Vector2(x1, 0.0), Color(shine_color, 0.45), 2.0)
	# Shine dashes drifting along the surface and just below it.
	var step := 70.0
	var start := floorf(x0 / step) * step
	var x := start
	while x < x1:
		var k := int(x / step)
		var ph := float((k * 7919) % 97) / 97.0
		var drift := fmod(_t * (14.0 + ph * 10.0) + ph * step, step)
		var y := 6.0 + ph * 34.0
		var a := 0.25 + 0.35 * (0.5 + 0.5 * sin(_t * 1.7 + ph * TAU))
		var w := 18.0 + ph * 34.0
		_surface.draw_line(Vector2(x + drift, y), Vector2(x + drift + w, y), Color(shine_color, shine_color.a * a * (1.0 - y / 50.0)), 2.0)
		x += step
