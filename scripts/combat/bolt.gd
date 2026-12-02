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


func _pop() -> void:
	_dead = true
	Audio.sfx(&"bolt_pop", global_position)
	set_deferred(&"monitoring", false)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(2.2, 2.2), 0.12)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(queue_free)


func _draw() -> void:
	var red := Color(1.0, 0.25, 0.15)
	var tail := -direction * 26.0
	draw_line(tail, Vector2.ZERO, Color(red, 0.35), 6.0)
	draw_line(tail * 0.5, Vector2.ZERO, Color(red, 0.7), 4.0)
	draw_circle(Vector2.ZERO, 11.0, Color(red, 0.2))
	draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.7, 0.6))
