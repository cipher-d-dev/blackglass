class_name Missile
extends Node2D
## The command unit's mortar: launched straight up out of a pod, it comes
## down where Kael is about to be. A red reticle on the deck warns him
## first (0.9 s), then a streak from above and a blast. Hurts him if he is
## inside the blast and not high in the air. Pulse-proof; dodge it.

@export var target := Vector2.ZERO        ## Global impact point on the deck.
@export var warn_time: float = 0.9
@export var radius: float = 80.0

var _from := Vector2.ZERO
var _t: float = 0.0
var _phase: int = 0     ## 0 up, 1 warn, 2 down, 3 done.
var _boom: Explosion


func _ready() -> void:
	_from = global_position
	top_level = true
	z_index = 3
	Audio.sfx(&"whoosh", global_position, -2.0)


func _physics_process(delta: float) -> void:
	_t += delta
	match _phase:
		0:
			global_position = _from + Vector2(0, -1500.0 * _t)
			if _t > 0.4:
				_phase = 1
				_t = 0.0
				Audio.sfx(&"lock_on", target, -8.0)
		1:
			if _t > warn_time:
				_phase = 2
				_t = 0.0
		2:
			if _t > 0.18:
				_impact()
	queue_redraw()


func _impact() -> void:
	_phase = 3
	global_position = target
	Audio.sfx(&"explosion", target, -4.0)
	var p := get_tree().get_first_node_in_group(&"player") as PlayerController
	if p != null and p.input_enabled:
		var d := p.global_position - target
		if absf(d.x) < radius and d.y > -110.0 and d.y < 40.0:
			p.take_hit(target)
	var cam := get_viewport().get_camera_2d() as FollowCamera
	if cam != null:
		cam.shake(7.0, 0.25)
	_boom = Explosion.new()
	_boom.scale_factor = 0.16
	get_parent().add_child(_boom)
	_boom.global_position = target
	if _boom.has_method(&"detonate"):
		_boom.call(&"detonate")
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_boom):
			_boom.queue_free()
		queue_free())


## Seconds until it lands (inf while still rising, -1 once landed).
func time_to_impact() -> float:
	match _phase:
		0: return INF
		1: return warn_time - _t + 0.18
		2: return 0.18 - _t
	return -1.0


## Level cleared: anything still in the air never lands.
func fizzle() -> void:
	queue_free()


func _draw() -> void:
	var red := Color(1.0, 0.25, 0.18)
	match _phase:
		0:
			# Rising: a black dart with a hot tail.
			Draw2D.line(self, Vector2(0, 0), Vector2(0, 60), Color(1.0, 0.7, 0.4, 0.7), 4.0)
			Draw2D.line(self, Vector2(0, -18), Vector2(0, 6), Color(0.03, 0.03, 0.04), 7.0)
		1, 2:
			# Reticle on the deck, closing in as the shot arrives.
			var k := clampf(_t / warn_time, 0.0, 1.0) if _phase == 1 else 1.0
			var c := to_local(target)
			var r := lerpf(radius * 1.6, radius, k)
			var blink := 0.55 + 0.45 * sin(_t * 30.0)
			Draw2D.arc(self, c, r, 0, TAU, 40, Color(red, 0.85 * blink), 3.0)
			Draw2D.circle(self, c, radius * 0.9, Color(red, 0.12 + 0.12 * k))
			for i in 4:
				var a := i * PI * 0.5 + 0.3 * k
				var u := Vector2(cos(a), sin(a) * 0.35)
				Draw2D.line(self, c + u * (r + 6.0), c + u * (r + 22.0), Color(red, 0.9), 3.0)
			if _phase == 2:
				# Streak from above.
				var q := clampf(_t / 0.18, 0.0, 1.0)
				var tip := c + Vector2(40, -900).lerp(Vector2.ZERO, q)
				Draw2D.line(self, tip + Vector2(14, -320), tip, Color(1.0, 0.8, 0.5, 0.6), 5.0)
				Draw2D.line(self, tip + Vector2(3, -60), tip, Color(0.03, 0.03, 0.04), 8.0)
