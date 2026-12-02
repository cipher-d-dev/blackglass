@tool
class_name DataShard
extends Area2D
## Collectible fragment of BLACKGLASS evidence, placed on harder optional
## routes. Touch to collect. The Level counts them; the HUD shows the tally.

signal collected(shard: DataShard)

var _time: float = 0.0
var _taken: bool = false
var _burst: float = 0.0


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	if get_node_or_null(^"Shape") == null:
		var cs := CollisionShape2D.new()
		cs.name = "Shape"
		var circle := CircleShape2D.new()
		circle.radius = 26.0
		cs.shape = circle
		add_child(cs, false, Node.INTERNAL_MODE_FRONT)
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	if _taken:
		_burst += delta
		if _burst > 0.45:
			queue_free()
	if _taken or Engine.is_editor_hint() or OnScreen.check(self, 200.0):
		queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _taken or not body is PlayerController:
		return
	_taken = true
	Audio.sfx(&"shard")
	set_deferred(&"monitoring", false)
	collected.emit(self)


func _draw() -> void:
	var cyan := Color(0.45, 0.92, 1.0)
	if _taken:
		# Quick expanding ring, then gone.
		var t := clampf(_burst / 0.45, 0.0, 1.0)
		draw_arc(Vector2.ZERO, 10.0 + 50.0 * t, 0, TAU, 32, Color(cyan, 1.0 - t), 3.0 * (1.0 - t) + 0.5)
		return
	var bob := sin(_time * 2.6) * 4.0
	var spin := _time * 1.4
	var c := Vector2(0, bob)
	draw_circle(c, 24.0, Color(cyan, 0.06))
	draw_circle(c, 13.0, Color(cyan, 0.12))
	# A thin rotating glass diamond.
	var w := 8.0 * absf(cos(spin)) + 2.0
	var pts := PackedVector2Array([c + Vector2(0, -13), c + Vector2(w, 0), c + Vector2(0, 13), c + Vector2(-w, 0)])
	draw_colored_polygon(pts, Color(0.75, 0.96, 1.0, 0.95))
	draw_polyline(pts + PackedVector2Array([pts[0]]), cyan, 1.5)
