@tool
class_name GlassPane
extends StaticBody2D
## A floor-to-ceiling window that shatters when the player runs into it:
## collision drops, shards fly with gravity and spin, a flash, a short
## slow-motion beat and camera shake. Origin = top-left of the pane.

signal shattered

@export var size: Vector2 = Vector2(12, 240):
	set(v): size = v; _sync(); queue_redraw()
@export var tint: Color = Color(0.55, 0.85, 1.0, 0.22)
@export var slow_motion: bool = true

var broken: bool = false
var _shards: Array[Dictionary] = []
var _time: float = 0.0
var _flash: float = 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_sync()
	if Engine.is_editor_hint():
		return
	var sensor := Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size + Vector2(40, 0)
	cs.shape = r
	cs.position = size * 0.5
	sensor.add_child(cs)
	add_child(sensor)
	sensor.body_entered.connect(func(b: Node2D) -> void:
		if b is PlayerController:
			shatter((b as PlayerController).velocity))


func _sync() -> void:
	if not is_inside_tree():
		return
	var cs := get_node_or_null(^"Collision") as CollisionShape2D
	if cs == null:
		cs = CollisionShape2D.new()
		cs.name = "Collision"
		add_child(cs, false, Node.INTERNAL_MODE_FRONT)
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = size * 0.5


func shatter(impact: Vector2 = Vector2(400, 0)) -> void:
	if broken:
		return
	broken = true
	var cs := get_node_or_null(^"Collision") as CollisionShape2D
	if cs != null:
		cs.set_deferred(&"disabled", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var dir := signf(impact.x) if impact.x != 0.0 else 1.0
	for i in 46:
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var spd := rng.randf_range(160.0, 560.0) + absf(impact.x) * 0.5
		var ang := rng.randf_range(-0.9, 0.5)
		_shards.append({
			"pos": p,
			"vel": Vector2(cos(ang) * spd * dir, sin(ang) * spd - rng.randf_range(0, 120)),
			"rot": rng.randf() * TAU,
			"spin": rng.randf_range(-14.0, 14.0),
			"size": rng.randf_range(4.0, 13.0),
			"age": 0.0,
		})
	_flash = 1.0
	if not Engine.is_editor_hint():
		Audio.sfx(&"glass", global_position + size * 0.5)
	shattered.emit()
	if not Engine.is_editor_hint() and slow_motion:
		_slow_mo()
	_shake()


func _slow_mo() -> void:
	Engine.time_scale = 0.35
	var tw := get_tree().create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_interval(0.22)
	tw.tween_method(func(v: float) -> void: Engine.time_scale = v, 0.35, GameSettings.pace(), 0.25)


func _shake() -> void:
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam != null and cam.has_method(&"shake"):
		cam.call(&"shake", 10.0, 0.35)


func _physics_process(delta: float) -> void:
	_time += delta
	if _shards.is_empty() and _flash <= 0.0:
		return
	_flash = maxf(_flash - delta * 4.0, 0.0)
	for s in _shards:
		s.vel = (s.vel as Vector2) + Vector2(0, 1400.0) * delta
		s.pos = (s.pos as Vector2) + (s.vel as Vector2) * delta
		s.rot = float(s.rot) + float(s.spin) * delta
		s.age = float(s.age) + delta
	_shards = _shards.filter(func(s: Dictionary) -> bool: return float(s.age) < 1.6)
	queue_redraw()


func _process(delta: float) -> void:
	if not broken:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var frame := Color(0.06, 0.07, 0.09)
	Draw2D.rect(self, Rect2(Vector2(-3, -4), Vector2(size.x + 6, 6)), frame)
	Draw2D.rect(self, Rect2(Vector2(-3, size.y - 2), Vector2(size.x + 6, 6)), frame)
	if not broken:
		Draw2D.rect(self, Rect2(Vector2.ZERO, size), tint)
		# Moving reflection streaks.
		var off := fmod(_time * 30.0, size.y + 80.0) - 40.0
		Draw2D.line(self, Vector2(1, off), Vector2(size.x - 1, off - 24), Color(1, 1, 1, 0.35), 2.0)
		Draw2D.line(self, Vector2(1, off + 34), Vector2(size.x - 1, off + 20), Color(1, 1, 1, 0.18), 1.0)
		Draw2D.line(self, Vector2(size.x, 0), Vector2(size.x, size.y), Color(0.7, 0.95, 1.0, 0.6), 1.0)
		return
	# Jagged remains in the frame.
	Draw2D.colored_polygon(self, PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, 22), Vector2(0, 40)]), tint)
	Draw2D.colored_polygon(self, PackedVector2Array([Vector2(0, size.y), Vector2(size.x, size.y), Vector2(size.x, size.y - 30), Vector2(0, size.y - 14)]), tint)
	for s in _shards:
		var a := clampf(1.0 - float(s.age) / 1.6, 0.0, 1.0)
		var sz := float(s.size)
		var rot := float(s.rot)
		var c: Vector2 = s.pos
		var pts := PackedVector2Array([
			c + Vector2(sz, 0).rotated(rot), c + Vector2(-sz * 0.4, sz * 0.7).rotated(rot), c + Vector2(-sz * 0.6, -sz * 0.5).rotated(rot)])
		Draw2D.colored_polygon(self, pts, Color(0.7, 0.92, 1.0, 0.55 * a))
		Draw2D.polyline(self, pts + PackedVector2Array([pts[0]]), Color(1, 1, 1, 0.7 * a), 1.0)
	if _flash > 0.0:
		Draw2D.circle(self, size * 0.5, 120.0 * (1.0 - _flash) + 20.0, Color(0.8, 0.95, 1.0, 0.35 * _flash))
