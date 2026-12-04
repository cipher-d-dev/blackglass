class_name SentinelDrone
extends Node2D
## SENTINEL security drone.
##   PATROL   hover between two points, beam sweeping
##   ALERT    player seen in the beam with clear line of sight: beam locks on
##            and a telegraph line charges (time to react)
##   COOLDOWN after firing a bolt; keeps tracking, can fire again
##   SEARCH   lost sight: hold, then return to patrol
##   STUNNED  hit by the pulse: beam off, sinks, can't see or shoot
##   DISABLED pulsed again while stunned: falls and is destroyed
## Cover works because detection needs an unobstructed ray to the player.

signal spotted_player
signal disabled

enum State { PATROL, ALERT, COOLDOWN, SEARCH, STUNNED, DISABLED }

const BoltScript := preload("res://scripts/combat/bolt.gd")
const WORLD_MASK := 1

@export var patrol_offset: Vector2 = Vector2(320, 0)
@export var patrol_speed: float = 110.0
@export var detect_range: float = 620.0
## Half-angle of the search cone, in degrees.
@export var cone_half_angle: float = 30.0
## How far the search beam swings either side of straight down.
@export var sweep_angle: float = 38.0
@export var sweep_speed: float = 0.9
@export var telegraph_time: float = 0.75
@export var fire_cooldown: float = 1.3
@export var bolt_speed: float = 540.0
@export var stun_time: float = 3.2
@export var can_be_disabled: bool = true
@export var target_path: NodePath

var state: State = State.PATROL
var _target: PlayerController
var _home: Vector2
var _patrol_t: float = 0.0
var _patrol_dir: float = 1.0
var _state_time: float = 0.0
var _sweep_phase: float = 0.0
var _beam_deg: float = 0.0
var _vel: Vector2 = Vector2.ZERO
## Set when the level is finished: never sees or shoots again.
var _stood_down: bool = false

@onready var visual: DroneVisual = $Visual


func _ready() -> void:
	_apply_difficulty()
	_home = global_position
	_sweep_phase = randf() * TAU
	add_to_group(PulseAbility.TARGET_GROUP)
	add_to_group(&"sentinels")
	visual.auto_sweep = false
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as PlayerController
	if _target == null:
		_target = get_tree().get_first_node_in_group(&"player") as PlayerController


## Medium / hard: faster bolts, quicker shots, shorter warnings.
func _apply_difficulty() -> void:
	bolt_speed *= GameSettings.diff(1.0, 1.3, 1.6)
	fire_cooldown /= GameSettings.diff(1.0, 1.35, 1.8)
	telegraph_time *= GameSettings.diff(1.0, 0.8, 0.6)
	detect_range *= GameSettings.diff(1.0, 1.12, 1.25)
	sweep_speed *= GameSettings.diff(1.0, 1.2, 1.4)
	stun_time *= GameSettings.diff(1.0, 0.8, 0.6)


func _physics_process(delta: float) -> void:
	_state_time += delta
	match state:
		State.PATROL: _patrol(delta)
		State.ALERT: _alert(delta)
		State.COOLDOWN: _cooldown(delta)
		State.SEARCH: _search(delta)
		State.STUNNED: _stunned(delta)
		State.DISABLED: _disabled(delta)
	visual.beam_angle = _beam_deg


# --------------------------------------------------------------------------

func _patrol(delta: float) -> void:
	var span := patrol_offset.length()
	if span > 1.0:
		_patrol_t += _patrol_dir * patrol_speed * delta / span
		if _patrol_t > 1.0 or _patrol_t < 0.0:
			_patrol_dir = -_patrol_dir
			_patrol_t = clampf(_patrol_t, 0.0, 1.0)
	var goal := _home + patrol_offset * _patrol_t
	global_position = global_position.lerp(goal, 1.0 - exp(-4.0 * delta))
	_sweep_phase += sweep_speed * delta
	_beam_deg = sin(_sweep_phase) * sweep_angle
	visual.alert = move_toward(visual.alert, 0.0, delta * 2.0)
	if _can_see_target(true):
		_enter(State.ALERT)
		Audio.sfx(&"lock_on", global_position)
		spotted_player.emit()


func _alert(delta: float) -> void:
	_track(delta, 10.0)
	visual.alert = move_toward(visual.alert, 1.0, delta * 4.0)
	var charge := clampf(_state_time / telegraph_time, 0.0, 1.0)
	_update_aim(charge)
	if not _can_see_target(false):
		visual.aim_strength = 0.0
		_enter(State.SEARCH)
		return
	if _state_time >= telegraph_time:
		_fire()
		_enter(State.COOLDOWN)


func _cooldown(delta: float) -> void:
	_track(delta, 6.0)
	visual.aim_strength = 0.0
	if _state_time >= fire_cooldown:
		_enter(State.ALERT if _can_see_target(false) else State.SEARCH)


func _search(delta: float) -> void:
	visual.alert = move_toward(visual.alert, 0.3, delta)
	_sweep_phase += sweep_speed * 2.0 * delta
	_beam_deg = lerpf(_beam_deg, sin(_sweep_phase) * sweep_angle, 1.0 - exp(-3.0 * delta))
	if _can_see_target(true):
		_enter(State.ALERT)
	elif _state_time > 1.6:
		_enter(State.PATROL)


func _stunned(delta: float) -> void:
	# Sink and drift; recover in place.
	_vel = _vel.lerp(Vector2(0, 30), 1.0 - exp(-3.0 * delta))
	global_position += _vel * delta
	if _state_time >= stun_time:
		visual.stunned = false
		_enter(State.SEARCH)


func _disabled(delta: float) -> void:
	_vel.y += 900.0 * delta
	global_position += _vel * delta
	rotation += 3.0 * delta * signf(_vel.x if _vel.x != 0.0 else 1.0)
	modulate.a = clampf(1.0 - (_state_time - 0.6) / 0.5, 0.0, 1.0)
	if _state_time > 1.2:
		queue_free()


# --------------------------------------------------------------------------

func _enter(s: State) -> void:
	state = s
	_state_time = 0.0


func _track(delta: float, rate: float) -> void:
	if _target == null:
		return
	var to := _aim_point() - _eye()
	var want := rad_to_deg(atan2(to.x, to.y))  # 0 = down, + = toward +x
	_beam_deg = lerpf(_beam_deg, want, 1.0 - exp(-rate * delta))
	# Hold a comfortable stand-off position above the player.
	var hover := Vector2(_target.global_position.x - signf(to.x) * 140.0, minf(_home.y, _target.global_position.y - 260.0))
	global_position = global_position.lerp(hover, 1.0 - exp(-1.2 * delta))


func _update_aim(charge: float) -> void:
	visual.aim_strength = charge
	visual.aim_line = (_aim_point() - _eye()).limit_length(detect_range)


func _eye() -> Vector2:
	return global_position + Vector2(0, 6)


func _aim_point() -> Vector2:
	return _target.global_position + Vector2(0, -44) if _target != null else global_position + Vector2(0, 200)


## Level cleared: stop hunting (beam relaxes, back to a quiet patrol).
func stand_down() -> void:
	_stood_down = true
	visual.aim_strength = 0.0
	if state == State.ALERT or state == State.COOLDOWN:
		_enter(State.SEARCH)


func _can_see_target(use_cone: bool) -> bool:
	if _stood_down or _target == null or not is_inside_tree():
		return false
	var to := _aim_point() - _eye()
	if to.length() > detect_range:
		return false
	if use_cone:
		var beam_dir := Vector2(sin(deg_to_rad(_beam_deg)), cos(deg_to_rad(_beam_deg)))
		if rad_to_deg(beam_dir.angle_to(to)) > cone_half_angle or rad_to_deg(beam_dir.angle_to(to)) < -cone_half_angle:
			return false
	var q := PhysicsRayQueryParameters2D.create(_eye(), _aim_point(), WORLD_MASK)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _fire() -> void:
	if _stood_down or _target == null:
		return
	# Lead the target slightly so standing still is never safe,
	# but sprinting or jumping at the right moment always is.
	var lead := _target.velocity * 0.18
	var dir := (_aim_point() + lead - _eye()).normalized()
	var b: Area2D = BoltScript.new()
	b.set(&"direction", dir)
	b.set(&"speed", bolt_speed)
	get_parent().add_child(b)
	b.global_position = _eye() + dir * 18.0
	Audio.sfx(&"bolt_fire", global_position)


func pulse_hit(origin: Vector2) -> void:
	if state == State.DISABLED:
		return
	var away := (global_position - origin).normalized()
	if state == State.STUNNED and can_be_disabled:
		_vel = away * 260.0 + Vector2(0, -120)
		visual.disabled = true
		visual.beam_enabled = false
		remove_from_group(PulseAbility.TARGET_GROUP)
		_enter(State.DISABLED)
		Audio.sfx(&"drone_down", global_position)
		disabled.emit()
		return
	# Small shove only: the drone must stay reachable for a finishing pulse.
	_vel = away * 120.0
	visual.stunned = true
	visual.aim_strength = 0.0
	visual.alert = 0.0
	_enter(State.STUNNED)
