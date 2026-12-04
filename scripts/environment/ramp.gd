@tool
class_name Ramp
extends StaticBody2D
## A steel launch ramp bolted onto a roof or road deck. Origin = its low end
## on the surface; it rises to the right over `length` by `rise` (or falls,
## if `rise` is negative it is a landing slope instead). Solid world (layer 1).

@export var length: float = 260.0:
	set(v): length = v; _rebuild()
@export var rise: float = 90.0:
	set(v): rise = v; _rebuild()
@export var color: Color = Color(0.06, 0.06, 0.08):
	set(v): color = v; queue_redraw()
@export var rim_color: Color = Color(1.0, 0.72, 0.25, 0.85):
	set(v): rim_color = v; queue_redraw()

var _shape: CollisionPolygon2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_rebuild()


func _points() -> PackedVector2Array:
	if rise >= 0.0:
		return PackedVector2Array([Vector2(0, 0), Vector2(length, -rise), Vector2(length, 0)])
	return PackedVector2Array([Vector2(0, 0), Vector2(0, rise), Vector2(length, 0)])


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionPolygon2D.new()
		add_child(_shape)
	_shape.polygon = _points()
	queue_redraw()


func _draw() -> void:
	var p := _points()
	Draw2D.colored_polygon(self, p, color)
	var top_a := p[0] if rise >= 0.0 else p[1]
	var top_b := p[1] if rise >= 0.0 else p[2]
	# Trusses under the deck.
	var n := int(length / 60.0)
	for i in range(1, n + 1):
		var t := float(i) / float(n + 1)
		var top := top_a.lerp(top_b, t)
		Draw2D.line(self, Vector2(top.x, 0), top, Color(rim_color, 0.12), 2.0)
		if i < n:
			Draw2D.line(self, Vector2(top.x, 0), top_a.lerp(top_b, float(i + 1) / float(n + 1)), Color(rim_color, 0.08), 1.5)
	# Deck lip and hazard chevrons along it.
	Draw2D.line(self, top_a, top_b, rim_color, 3.0, true)
	var dir := (top_b - top_a).normalized()
	var nrm := Vector2(dir.y, -dir.x) * -1.0
	var steps := int(top_a.distance_to(top_b) / 38.0)
	for i in steps:
		var c := top_a + dir * (19.0 + 38.0 * i) + nrm * 7.0
		Draw2D.polyline(self, PackedVector2Array([c - dir * 6.0 + nrm * 4.0, c + dir * 2.0, c - dir * 6.0 - nrm * 4.0]),
			Color(rim_color, 0.55), 2.0)
