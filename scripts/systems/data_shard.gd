@tool
class_name DataShard
extends Area2D
## Collectible fragment of BLACKGLASS evidence, placed on harder optional
## routes. Touch to collect. The Level counts them; the HUD shows the tally.

signal collected(shard: DataShard)

## Collected on an earlier run: drawn as a ghost; still counts for the
## rank, but pays no DATA.
var known: bool = false
var _time: float = 0.0
var _taken: bool = false
var _burst: float = 0.0
var _magnet: bool = false
var _player: Node2D
var _pull: float = 0.0
const MAGNET_RANGE := 190.0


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
		_magnet = Store.equipped("gear_shard_magnet")


func _physics_process(delta: float) -> void:
	# Shard Magnet: once Kael is close, the shard flies to him.
	if not _magnet or _taken or Engine.is_editor_hint():
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
		if _player == null:
			return
	var to := _player.global_position + Vector2(0, -46) - global_position
	if _pull > 0.0 or to.length() < MAGNET_RANGE:
		_pull += delta
		global_position += to.normalized() * minf(to.length(), (300.0 + 2400.0 * _pull) * delta)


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
	if known and not _taken:
		cyan = Color(0.45, 0.92, 1.0, 0.45)
	if _taken:
		# Quick expanding ring, then gone.
		var t := clampf(_burst / 0.45, 0.0, 1.0)
		Draw2D.arc(self, Vector2.ZERO, 10.0 + 50.0 * t, 0, TAU, 32, Color(cyan, 1.0 - t), 3.0 * (1.0 - t) + 0.5)
		return
	var bob := sin(_time * 2.6) * 4.0
	var spin := _time * 1.4
	var c := Vector2(0, bob)
	Draw2D.circle(self, c, 24.0, Color(cyan, 0.06))
	Draw2D.circle(self, c, 13.0, Color(cyan, 0.12))
	# A thin rotating glass diamond.
	var w := 8.0 * absf(cos(spin)) + 2.0
	var pts := PackedVector2Array([c + Vector2(0, -13), c + Vector2(w, 0), c + Vector2(0, 13), c + Vector2(-w, 0)])
	Draw2D.colored_polygon(self, pts, Color(0.75, 0.96, 1.0, 0.3 if known else 0.95))
	Draw2D.polyline(self, pts + PackedVector2Array([pts[0]]), cyan, 1.5)
