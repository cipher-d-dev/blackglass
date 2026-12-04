class_name PulseAbility
extends Node2D
## The courier's short-range EMP burst. Press "pulse": everything in the
## "pulse_targets" group within `radius` gets pulse_hit(origin) called on it
## (drones are stunned or disabled, bolts are destroyed). Has a cooldown.
## Sits on the player at chest height; draws its own shockwave.

signal pulsed(hits: int)

const TARGET_GROUP: StringName = &"pulse_targets"

@export var radius: float = 190.0
@export var cooldown: float = 1.1
@export var player: PlayerController

var _cooldown_left: float = 0.0
var _wave_time: float = -1.0
const WAVE_DURATION := 0.32


func _ready() -> void:
	if player == null:
		player = get_parent() as PlayerController


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if player == null or not player.input_enabled or player.is_hurt_locked():
		return
	if Input.is_action_just_pressed(&"pulse"):
		# In a boss arena the button kicks.
		if player.engage != null and is_instance_valid(player.engage):
			player.kick()
		else:
			fire()


func _process(delta: float) -> void:
	if _wave_time >= 0.0:
		_wave_time += delta
		if _wave_time > WAVE_DURATION:
			_wave_time = -1.0
		queue_redraw()


func is_ready() -> bool:
	return _cooldown_left <= 0.0


## 0 = ready, 1 = just used.
func cooldown_ratio() -> float:
	return _cooldown_left / cooldown if cooldown > 0.0 else 0.0


func fire() -> bool:
	if not is_ready():
		return false
	_cooldown_left = cooldown
	_wave_time = 0.0
	var origin := global_position
	var hits := 0
	for n in get_tree().get_nodes_in_group(TARGET_GROUP):
		var t := n as Node2D
		if t == null or not t.has_method(&"pulse_hit"):
			continue
		# A target can define its own reach (a relay answers anywhere from
		# its terminal to its door); everything else uses the radius.
		var in_reach := bool(t.call(&"pulse_reach", origin)) if t.has_method(&"pulse_reach") \
			else t.global_position.distance_to(origin) <= radius
		if in_reach:
			t.call(&"pulse_hit", origin)
			hits += 1
	pulsed.emit(hits)
	queue_redraw()
	return true


func _draw() -> void:
	if _wave_time < 0.0:
		return
	var t := clampf(_wave_time / WAVE_DURATION, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - t, 3.0)  # Ease out: fast burst, soft finish.
	var c := Color(0.5, 0.92, 1.0)
	var r := radius * e
	draw_circle(Vector2.ZERO, r, Color(c, 0.10 * (1.0 - t)))
	draw_arc(Vector2.ZERO, r, 0, TAU, 64, Color(c, 0.9 * (1.0 - t)), 4.0 * (1.0 - t) + 1.0, true)
	draw_arc(Vector2.ZERO, r * 0.7, 0, TAU, 48, Color(c, 0.35 * (1.0 - t)), 2.0, true)
	if t < 0.25:
		draw_circle(Vector2.ZERO, 26.0 * (1.0 - t * 4.0), Color(1, 1, 1, 0.8 * (1.0 - t * 4.0)))
