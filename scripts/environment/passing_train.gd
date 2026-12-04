class_name PassingTrain
extends Node2D
## An oncoming express on the far track (District 12): when Kael comes
## within `trigger` px it blasts past right to left, behind the cars and a
## little above their roofs, with lit windows, a headlight, a horn of wind
## and a camera shake. Fires once.

@export var trigger: float = 900.0
@export var length: float = 2600.0
@export var speed: float = 3600.0
@export var body_color: Color = Color(0.07, 0.06, 0.1)
@export var window_color: Color = Color(1.0, 0.85, 0.6)

var _x: float = NAN
var _done: bool = false


func _ready() -> void:
	z_index = -1


func _process(delta: float) -> void:
	if _done:
		return
	var level := _level()
	var p := level.player if level != null else null
	if is_nan(_x):
		if p != null and global_position.x - p.global_position.x < trigger:
			_x = 1500.0
			Audio.sfx(&"whoosh", null, 4.0)
			Audio.sfx(&"explosion", null, -16.0)
			var cam := get_viewport().get_camera_2d()
			if cam != null and cam.has_method(&"shake"):
				cam.call(&"shake", 4.0, 0.9)
		return
	_x -= speed * delta
	if _x + length < -2400.0:
		_done = true
		visible = false
	queue_redraw()


func _draw() -> void:
	if is_nan(_x):
		return
	# Nose (left), cars behind it.
	var top := -70.0
	var bottom := 40.0
	var nose := PackedVector2Array([Vector2(_x, bottom), Vector2(_x + 40, top + 18), Vector2(_x + 120, top), Vector2(_x + 120, bottom)])
	draw_colored_polygon(nose, body_color)
	draw_rect(Rect2(_x + 120, top, length - 120, bottom - top), body_color)
	draw_line(Vector2(_x + 40, top + 18), Vector2(_x + length, top), Color(1, 0.8, 0.6, 0.35), 1.5)
	# Headlight and its glare.
	draw_circle(Vector2(_x + 18, bottom - 22), 5.0, Color(1, 1, 0.9))
	draw_colored_polygon(PackedVector2Array([Vector2(_x + 18, bottom - 26), Vector2(_x - 420, bottom - 70), Vector2(_x - 420, bottom + 20)]), Color(1, 0.95, 0.8, 0.12))
	# Windows, smeared by speed.
	var wx := _x + 160.0
	while wx < _x + length - 60.0:
		if fmod(wx - _x, 420.0) > 40.0:
			draw_rect(Rect2(wx, top + 22, 70, 22), Color(window_color, 0.75))
			draw_rect(Rect2(wx + 70, top + 26, 60, 14), Color(window_color, 0.18))
		wx += 100.0
	# Speed lines trailing behind it.
	for i in 6:
		var y := top + 10.0 + i * 18.0
		draw_line(Vector2(_x + length, y), Vector2(_x + length + 300 + i * 40, y), Color(1, 1, 1, 0.08), 2.0)


func _level() -> Level:
	var n := get_parent()
	while n != null and not n is Level:
		n = n.get_parent()
	return n as Level
