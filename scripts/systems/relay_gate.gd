class_name RelayGate
extends Node2D
## A sealed blast door across the command deck with a relay terminal beside
## it. Kael cannot get past until he pulses the relay (tap). When he does,
## the door slams up and the relay's surge runs down the floor cable into
## Hale's command unit (relay_hit). Origin = the door's foot on the deck.

const WORLD_LAYER := 1
const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
## How far before the terminal a pulse still reaches it.
const REACH_BACK := 260.0

@export var door_height: float = 640.0
@export var color: Color = Color(0.03, 0.03, 0.04)
@export var live: Color = Color(1.0, 0.3, 0.22)
@export var done_color: Color = Color(0.5, 0.92, 1.0)

var opened := false
var _body: StaticBody2D
var _shape: CollisionShape2D
var _lift: float = 0.0
var _time: float = 0.0
var _arc: float = -1.0       ## Surge travelling to the boss, 0..1.
var _arc_to := Vector2.ZERO


func _ready() -> void:
	_body = StaticBody2D.new()
	_body.collision_layer = WORLD_LAYER
	_body.collision_mask = 0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(56, door_height)
	_shape.shape = r
	_shape.position = Vector2(0, -door_height * 0.5)
	_body.add_child(_shape)
	add_child(_body)
	add_to_group(PulseAbility.TARGET_GROUP)
	add_to_group(&"relays")


## The terminal sits just before the door.
func terminal_pos() -> Vector2:
	return global_position + Vector2(-110, -70)


## Anywhere from a little before the terminal up to the door, at any
## height Kael can be at there (running, jumping, sliding down the door).
func pulse_reach(origin: Vector2) -> bool:
	var foot := global_position
	return origin.x > terminal_pos().x - REACH_BACK and origin.x < foot.x + 60.0 \
		and origin.y > foot.y - door_height - 40.0 and origin.y < foot.y + 40.0


func _player_in_reach() -> bool:
	var p := get_tree().get_first_node_in_group(&"player") as Node2D
	return p != null and pulse_reach(p.global_position + Vector2(0, -50))


func pulse_hit(origin: Vector2) -> void:
	if opened or not pulse_reach(origin):
		return
	opened = true
	_shape.set_deferred(&"disabled", true)
	Audio.sfx(&"pulse", global_position, 2.0)
	Audio.sfx(&"glass", global_position, -6.0)
	var boss := get_tree().get_first_node_in_group(&"bosses") as CommandMech
	if boss != null:
		_arc = 0.0
		_arc_to = boss.global_position + Vector2(0, -150)
		await get_tree().create_timer(0.35).timeout
		if is_instance_valid(boss):
			boss.relay_hit()


func _process(delta: float) -> void:
	_time += delta
	if opened:
		_lift = move_toward(_lift, door_height - 30.0, delta * 2600.0)
	if _arc >= 0.0:
		_arc += delta / 0.45
		if _arc > 1.4:
			_arc = -1.0
	if OnScreen.check(self, 400.0, Vector2(200, door_height)) or _arc >= 0.0:
		queue_redraw()


func _draw() -> void:
	# Door frame and the door itself, lifting into the frame head.
	var h := door_height
	Draw2D.rect(self, Rect2(-40, -h - 40, 80, 40), color)
	Draw2D.rect(self, Rect2(-36, -h - 40, 6, h + 40), color)
	Draw2D.rect(self, Rect2(30, -h - 40, 6, h + 40), color)
	var door := Rect2(-28, -h + _lift, 56, h - _lift)
	if door.size.y > 2.0:
		Draw2D.rect(self, door, color)
		var y := door.position.y + 20.0
		while y < 0.0:
			Draw2D.line(self, Vector2(-28, y), Vector2(28, y), Color(1, 1, 1, 0.05), 2.0)
			y += 24.0
		# Hazard chevrons at the foot.
		for i in 4:
			var x0 := -28.0 + i * 14.0
			Draw2D.colored_polygon(self, PackedVector2Array([Vector2(x0, -18), Vector2(x0 + 8, -18), Vector2(x0 + 14, -4), Vector2(x0 + 6, -4)]),
				Color(1.0, 0.75, 0.15, 0.85))
	# Terminal: a pillar with a screen; red and pulsing until opened.
	var t := to_local(terminal_pos())
	Draw2D.rect(self, Rect2(t.x - 18, t.y - 10, 36, 80), color)
	var c := done_color if opened else live
	var p := 0.6 + 0.4 * sin(_time * 8.0) if not opened else 1.0
	Draw2D.rect(self, Rect2(t.x - 13, t.y - 4, 26, 20), Color(c, 0.85 * p))
	if not opened:
		Draw2D.circle(self, t + Vector2(0, 6), 30.0 + 6.0 * sin(_time * 6.0), Color(c, 0.12))
		Draw2D.arc(self, t + Vector2(0, 6), 46.0 + fmod(_time * 60.0, 30.0), 0, TAU, 32, Color(c, 0.4 * (1.0 - fmod(_time * 60.0, 30.0) / 30.0)), 2.0)
	# While Kael is in reach: say so, every time, over the terminal.
	if not opened and _player_in_reach():
		var touch := DisplayServer.is_touchscreen_available()
		var label := "TAP TO PULSE" if touch else "PULSE  [F]"
		var a := 0.65 + 0.35 * sin(_time * 7.0)
		var at := t + Vector2(-110, -64)
		Draw2D.rect(self, Rect2(at + Vector2(10, -30), Vector2(200, 42)), Color(0.03, 0.03, 0.04, 0.85))
		Draw2D.rect(self, Rect2(at + Vector2(10, 10), Vector2(200, 2)), Color(live, a))
		draw_string(FONT, at + Vector2(10, -2), label, HORIZONTAL_ALIGNMENT_CENTER, 200, 22, Color(1, 1, 1, a))
	# Floor cable back toward the boss's side.
	Draw2D.line(self, Vector2(t.x, 0), Vector2(t.x - 600, 0), Color(c, 0.35), 2.0)
	# The surge: a jagged bolt running from the terminal to the unit.
	if _arc >= 0.0:
		var to := to_local(_arc_to)
		var k := clampf(_arc, 0.0, 1.0)
		var pts := PackedVector2Array()
		var n := 14
		for i in n + 1:
			var u := float(i) / n * k
			var q := t.lerp(to, u)
			if i > 0 and i < n:
				q += Vector2(randf_range(-14, 14), randf_range(-14, 14))
			pts.append(q)
		var a := 1.0 if _arc <= 1.0 else 1.0 - (_arc - 1.0) / 0.4
		Draw2D.polyline(self, pts, Color(done_color, 0.35 * a), 8.0)
		Draw2D.polyline(self, pts, Color(1, 1, 1, 0.95 * a), 2.5)
