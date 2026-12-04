class_name Guideway
extends Node2D
## The maglev guideway (District 12): the beam the train rides, at this
## node's y, and its pylons streaming past at `speed` so the train reads as
## moving. Visual only; between cars is a fall.

@export var x_range: Vector2 = Vector2(-3000.0, 40000.0)
## How fast the ground goes by, px/s. The finale brakes it to 0.
@export var speed: float = 1500.0
@export var pylon_step: float = 520.0
@export var body_color: Color = Color(0.03, 0.035, 0.045)
@export var rim_color: Color = Color(0.55, 0.85, 1.0, 0.5)

var _offset: float = 0.0


func _ready() -> void:
	z_index = -1


func _process(delta: float) -> void:
	_offset = fmod(_offset + speed * delta, pylon_step * 8.0)
	queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_2d()
	var cx := cam.get_screen_center_position().x - global_position.x if cam != null else 0.0
	var x0 := maxf(cx - 1100.0, x_range.x)
	var x1 := minf(cx + 1100.0, x_range.y)
	# The beam under the cars.
	draw_rect(Rect2(x0, 0.0, x1 - x0, 34.0), body_color)
	draw_line(Vector2(x0, 1.0), Vector2(x1, 1.0), rim_color, 1.5)
	draw_line(Vector2(x0, 30.0), Vector2(x1, 30.0), Color(rim_color, 0.2), 1.0)
	# Pylons and beam lights, sliding back.
	var start := floorf((x0 + _offset) / pylon_step) * pylon_step - _offset
	var x := start
	while x < x1 + pylon_step:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 26, 34), Vector2(x + 26, 34), Vector2(x + 40, 1800), Vector2(x - 40, 1800)]), body_color)
		draw_line(Vector2(x - 26, 34), Vector2(x - 40, 1800), Color(rim_color, 0.18), 1.0)
		draw_rect(Rect2(x - 3, 12, 6, 6), Color(1.0, 0.35, 0.25, 0.9))
		x += pylon_step
	# Light strips on the beam, faster: they sell the speed.
	var ls := 90.0
	x = floorf((x0 + _offset * 1.0) / ls) * ls - fmod(_offset, ls)
	while x < x1:
		draw_rect(Rect2(x, 22, 26, 3), Color(rim_color, 0.35))
		x += ls
