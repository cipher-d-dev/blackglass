class_name CrowdMemory
extends Node2D
## The festival crowd as SENTINEL remembers it: rows of grey people frozen
## mid-moment (looking up, phones raised, running), each face boxed in red
## with a match percentage. One figure has no box. That is Iris: SENTINEL
## never needed to identify her (foreshadowing; never explained).
## Origin = floor level at the left end.

@export var count: int = 14
@export var spacing: float = 46.0
@export var seed_value: int = 3
## Index of the unboxed figure (-1 = none).
@export var iris_index: int = 9
@export var ink: Color = Color(0.12, 0.12, 0.14)
@export var red: Color = Color(0.86, 0.12, 0.1)

var _time: float = 0.0
var _anim: Node2D
var _heads: Array[Vector2] = []


func _ready() -> void:
	_anim = Node2D.new()
	_anim.draw.connect(_draw_boxes)
	add_child(_anim)


func _process(delta: float) -> void:
	_time += delta
	if OnScreen.check(self, 200.0, Vector2(count * spacing, 120)):
		_anim.queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_heads.clear()
	for i in count:
		var x := i * spacing + rng.randf_range(-10, 10)
		var h := rng.randf_range(0.85, 1.1)
		var grey := rng.randf_range(0.45, 0.68)
		var c := Color(grey, grey, grey * 1.01)
		if i == iris_index:
			c = Color(0.3, 0.3, 0.32)
		var foot := Vector2(x, 0)
		var hip := foot + Vector2(0, -38 * h)
		var neck := hip + Vector2(rng.randf_range(-3, 3), -32 * h)
		var head := neck + Vector2(0, -10 * h)
		var pose := rng.randi_range(0, 2) if i != iris_index else 3
		# Legs.
		var stride := 9.0 if pose == 2 else 4.0
		draw_line(hip, foot + Vector2(-stride, 0), c, 6.0 * h, true)
		draw_line(hip, foot + Vector2(stride, 0), c, 6.0 * h, true)
		# Torso.
		draw_colored_polygon(PackedVector2Array([hip + Vector2(-8, 0) * h, neck + Vector2(-9, 0) * h, neck + Vector2(9, 0) * h, hip + Vector2(8, 0) * h]), c)
		# Arms by pose: 0 phone up, 1 pointing up, 2 running, 3 (Iris) hand to side.
		match pose:
			0:
				draw_line(neck, neck + Vector2(8, -18) * h, c, 4.0 * h, true)
				draw_rect(Rect2(neck + Vector2(5, -30) * h, Vector2(7, 11) * h), Color(1, 1, 1, 0.9))
			1:
				draw_line(neck, neck + Vector2(14, -22) * h, c, 4.0 * h, true)
			2:
				draw_line(neck, neck + Vector2(-14, 12) * h, c, 4.0 * h, true)
				draw_line(neck, neck + Vector2(12, 8) * h, c, 4.0 * h, true)
			3:
				draw_line(neck, neck + Vector2(-6, 22) * h, c, 4.0 * h, true)
				draw_line(neck, neck + Vector2(9, 14) * h, c, 4.0 * h, true)
		draw_circle(head, 8.0 * h, c)
		if i == iris_index:
			# Hair down to the shoulder, facing the viewer: the only one who is.
			draw_colored_polygon(PackedVector2Array([head + Vector2(-8, -4) * h, head + Vector2(8, -4) * h, head + Vector2(9, 12) * h, head + Vector2(-9, 12) * h]), c)
		_heads.append(head)
		# Scan slices through the body, like everything else here.
		for yy in range(int(head.y), 0, 6):
			if rng.randf() < 0.3:
				draw_line(Vector2(x - 10, yy), Vector2(x + 10, yy), Color(1, 1, 1, 0.25), 1.0)


func _draw_boxes() -> void:
	var f := CinematicUI.FONT_TYPE
	for i in _heads.size():
		if i == iris_index:
			continue
		var on := fmod(_time * 0.7 + i * 0.37, 3.0) < 2.6
		if not on:
			continue
		var hd: Vector2 = _heads[i]
		var r := Rect2(hd - Vector2(12, 12), Vector2(24, 24))
		var c := Color(red, 0.85)
		for corner in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
			var sx := 1.0 if corner.x == r.position.x else -1.0
			var sy := 1.0 if corner.y == r.position.y else -1.0
			_anim.draw_line(corner, corner + Vector2(sx * 7, 0), c, 1.5)
			_anim.draw_line(corner, corner + Vector2(0, sy * 7), c, 1.5)
		var pct := 90.0 + fmod(i * 7.3, 9.9)
		_anim.draw_string(f, r.position + Vector2(0, -4), "%.1f" % pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c)
