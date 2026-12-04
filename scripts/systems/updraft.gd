class_name Updraft
extends Area2D
## A column of rising hot air (foundry vents, rooftop exhausts). While the
## player glides inside it he is carried up. Drawn as rising heat wisps.

@export var size: Vector2 = Vector2(180, 700):
	set(v):
		size = v
		_sync()
@export var lift: float = 420.0
@export var tint: Color = Color(1.0, 0.7, 0.45, 0.22)

var _time: float = 0.0
var _player: PlayerController


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_sync()
	body_entered.connect(func(b: Node2D) -> void:
		if b is PlayerController:
			_player = b)
	body_exited.connect(func(b: Node2D) -> void:
		if b == _player:
			_player = null)


func _sync() -> void:
	var cs := get_node_or_null(^"Shape") as CollisionShape2D
	if cs == null:
		cs = CollisionShape2D.new()
		cs.name = "Shape"
		add_child(cs)
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = size * 0.5


func _physics_process(_delta: float) -> void:
	if _player != null and _player.state == PlayerController.State.GLIDE:
		_player.updraft = lift


func _process(delta: float) -> void:
	_time += delta
	if OnScreen.check(self, 200.0, size):
		queue_redraw()


func _draw() -> void:
	# Heat haze base glow, then wisps rising and swaying.
	var w := size.x
	var h := size.y
	for i in 6:
		var k := float(i) / 6.0
		Draw2D.rect(self, Rect2(w * (0.5 - 0.5 * (1.0 - k)), h * k, w * (1.0 - k), h * (1.0 - k) / 6.0 + 2.0), Color(tint, tint.a * 0.15 * (1.0 - k)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 14:
		var x := rng.randf_range(0.1, 0.9) * w
		var speed := rng.randf_range(120.0, 220.0)
		var t := fposmod(_time * speed / h + rng.randf(), 1.0)
		var y := h * (1.0 - t)
		var pts := PackedVector2Array()
		for k in 6:
			var yy := y + float(k) * 14.0
			pts.append(Vector2(x + sin(_time * 2.0 + yy * 0.03 + float(i)) * 8.0, yy))
		Draw2D.polyline(self, pts, Color(tint, tint.a * sin(t * PI)), 2.0, true)
	# Upward chevrons at the base: the lift reads at a glance.
	for k in 3:
		var y := h - 40.0 - fposmod(_time * 60.0 + float(k) * 30.0, 90.0)
		var c := Vector2(w * 0.5, y)
		Draw2D.polyline(self, PackedVector2Array([c + Vector2(-12, 6), c, c + Vector2(12, 6)]), Color(tint, 0.5), 2.0, true)
