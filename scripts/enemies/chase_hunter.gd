class_name ChaseHunter
extends SentinelDrone
## Heavy pursuit drone for chase sequences. Stays behind and above the
## player, closes in when the player slows down, and fires telegraphed bolts
## on a rhythm. The pulse staggers it (pushes it back) but can't destroy it.
## Driven by a ChaseDirector: activate() / deactivate() / reset_to().

@export var follow_distance: float = 300.0
## When the player is slow, the hunter closes to this distance instead.
@export var pressure_distance: float = 170.0
@export var follow_height: float = 400.0
@export var max_speed: float = 600.0
@export var fire_interval: float = 1.7
## A charged shot waits this long for a clear line before it is dropped.
@export var hold_fire_max: float = 0.8
@export var stagger_time: float = 1.4

var active: bool = false
var _fire_clock: float = 0.0
var _charging: bool = false
var _stagger: float = 0.0
var _leaving: bool = false


func _ready() -> void:
	super._ready()
	max_speed *= GameSettings.diff(1.0, 1.12, 1.25)
	fire_interval *= GameSettings.diff(1.0, 0.75, 0.55)
	pressure_distance *= GameSettings.diff(1.0, 0.85, 0.7)
	can_be_disabled = false
	visual.heavy = true
	visual.beam_length = 520.0
	visible = false


func activate(at: Vector2) -> void:
	global_position = at
	active = true
	_leaving = false
	visible = true
	modulate.a = 1.0
	_fire_clock = 0.0
	_charging = false
	_stagger = 0.0
	visual.stunned = false
	reset_physics_interpolation()


func deactivate() -> void:
	# Peel away upward and vanish; no more shots.
	_leaving = true
	_charging = false
	visual.aim_strength = 0.0


## Level cleared: break off the chase.
func stand_down() -> void:
	super.stand_down()
	if active:
		deactivate()


func reset_to(at: Vector2) -> void:
	active = false
	visible = false
	_leaving = false
	global_position = at


func _physics_process(delta: float) -> void:
	if not active or _target == null:
		return
	if _leaving:
		global_position += Vector2(120.0, -420.0) * delta
		modulate.a = move_toward(modulate.a, 0.0, delta * 1.5)
		if modulate.a <= 0.0:
			active = false
			visible = false
		return

	if _stagger > 0.0:
		_stagger -= delta
		global_position += _vel * delta
		_vel = _vel.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
		if _stagger <= 0.0:
			visual.stunned = false
		return

	# Follow: behind and above; closer when the player is slow.
	var p := _target.global_position
	var speed_ratio := clampf(absf(_target.velocity.x) / _target.tuning.max_run_speed, 0.0, 1.0)
	var dist := lerpf(pressure_distance, follow_distance, speed_ratio)
	var goal := Vector2(p.x - dist, p.y - follow_height)
	var to_goal := goal - global_position
	var step := to_goal * (1.0 - exp(-2.5 * delta))
	global_position += step.limit_length(max_speed * delta)

	# Beam always on the player.
	var to := _aim_point() - _eye()
	_beam_deg = lerpf(_beam_deg, rad_to_deg(atan2(to.x, to.y)), 1.0 - exp(-8.0 * delta))
	visual.beam_angle = _beam_deg
	visual.alert = 1.0

	# Fire rhythm: charge (telegraph) then shoot, only with a clear line.
	_fire_clock += delta
	if not _charging and _fire_clock >= fire_interval - telegraph_time:
		_charging = true
	if _charging:
		var charge := clampf((_fire_clock - (fire_interval - telegraph_time)) / telegraph_time, 0.0, 1.0)
		_update_aim(charge)
		if _fire_clock >= fire_interval:
			if _can_see_target(false):
				_fire()
			elif _fire_clock < fire_interval + hold_fire_max:
				return  # Hold the charge until the line clears.
			_fire_clock = 0.0
			_charging = false
			visual.aim_strength = 0.0


func pulse_hit(origin: Vector2) -> void:
	if not active or _leaving:
		return
	_vel = (global_position - origin).normalized() * 520.0
	_stagger = stagger_time
	_charging = false
	_fire_clock = 0.0
	visual.aim_strength = 0.0
	visual.stunned = true
