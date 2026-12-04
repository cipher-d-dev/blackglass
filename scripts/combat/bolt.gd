class_name Bolt
extends Area2D
## Sentinel energy bolt: flies straight, hurts the player, dies on walls.
## The pulse destroys it. Spawned by drones; frees itself.

@export var speed: float = 520.0
@export var lifetime: float = 3.0
@export var damage: int = 1

var direction: Vector2 = Vector2.RIGHT
var _age: float = 0.0
var _dead: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2  # World + player.
	monitorable = false
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 7.0
	cs.shape = c
	add_child(cs)
	add_to_group(PulseAbility.TARGET_GROUP)
	add_to_group(&"bolts")
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	position += direction * speed * delta
	_age += delta
	if _age > lifetime:
		queue_free()
	queue_redraw()


func _on_body(body: Node2D) -> void:
	if _dead:
		return
	if body is PlayerController:
		(body as PlayerController).take_hit(global_position, damage)
	_pop()


func pulse_hit(_origin: Vector2) -> void:
	_pop()


## Level cleared: shots still in the air fizzle out.
func fizzle() -> void:
	if not _dead:
		_pop()


func _pop() -> void:
	_dead = true
	Audio.sfx(&"bolt_pop", global_position)
	set_deferred(&"monitoring", false)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(2.2, 2.2), 0.12)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(queue_free)


func _draw() -> void:
	# A laser slug: long tapered glow trail, flickering hot core, crackle
	# sparks, and a bright spike across the head.
	var red := Color(1.0, 0.25, 0.15)
	var n := direction.normalized()
	var side := n.orthogonal()
	var grow := clampf(_age * 10.0, 0.25, 1.0)
	var tail := -n * 58.0 * grow
	Draw2D.colored_polygon(self, PackedVector2Array([side * 7.0, tail, -side * 7.0]), Color(red, 0.22))
	Draw2D.colored_polygon(self, PackedVector2Array([side * 3.5, tail * 0.75, -side * 3.5]), Color(1.0, 0.45, 0.3, 0.6))
	Draw2D.line(self, tail * 0.5, Vector2.ZERO, Color(1.0, 0.85, 0.75, 0.9), 2.0)
	var f := 0.8 + 0.2 * sin(_age * 90.0)
	Draw2D.circle(self, Vector2.ZERO, 16.0 * f, Color(red, 0.12))
	Draw2D.circle(self, Vector2.ZERO, 9.0 * f, Color(red, 0.3))
	Draw2D.circle(self, Vector2.ZERO, 4.5, Color(1.0, 0.92, 0.86))
	Draw2D.line(self, -side * 12.0 * f, side * 12.0 * f, Color(1.0, 0.7, 0.6, 0.45), 1.0)
	for i in 3:
		var k := fposmod(_age * 7.0 + float(i) * 0.33, 1.0)
		var p := tail * k + side * sin(_age * 50.0 + float(i) * 2.0) * 6.0 * k
		Draw2D.circle(self, p, 1.4, Color(1.0, 0.7, 0.5, 0.8 * (1.0 - k)))
