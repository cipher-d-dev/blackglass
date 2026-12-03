class_name FollowCamera
extends Camera2D
## Side-scroller camera: leads ahead in the direction of travel so the player
## sees what's coming, follows vertically with a dead zone (no bobbing on
## small jumps), and catches up fast when falling.

@export var target: PlayerController
## How far ahead to look at full run speed.
@export var look_ahead: float = 190.0
@export var look_ahead_rate: float = 2.4
@export var follow_rate_x: float = 9.0
@export var follow_rate_y: float = 5.0
@export var fall_follow_rate_y: float = 12.0
## Vertical band (px) the player can move in before the camera follows.
@export var dead_zone_y: float = 70.0
## Player sits this far below screen centre (shows more sky / rooftops above).
@export var vertical_bias: float = 110.0

## Global switch for screen shake (settings menu).
static var shake_enabled: bool = true
## Camera setting: 1.0 = wide, >1 = closer (set by GameSettings).
static var view_zoom: float = 1.0

var _lead: float = 0.0
var _shake_time: float = 0.0
var _shake_amount: float = 0.0
var _focus_y: float = 0.0


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_to_group(&"follow_camera")
	zoom = Vector2.ONE * view_zoom
	if target == null:
		push_warning("FollowCamera: no target assigned.")
		return
	_focus_y = target.global_position.y
	global_position = _desired()
	reset_smoothing()


func _physics_process(delta: float) -> void:
	# Physics step: Godot interpolates the camera between ticks for us.
	if target == null:
		return
	var p: Vector2 = target.global_position
	var v := target.velocity
	var ratio := clampf(v.x / target.tuning.max_run_speed, -1.0, 1.0)
	_lead = lerpf(_lead, ratio * look_ahead, 1.0 - exp(-look_ahead_rate * delta))

	# Vertical: track the floor height when grounded, dead zone in the air.
	var grounded := target.state == PlayerController.State.GROUND or target.state == PlayerController.State.SLIDE
	var rate := follow_rate_y
	if grounded:
		_focus_y = p.y
	elif p.y > _focus_y + dead_zone_y:
		_focus_y = p.y - dead_zone_y
		rate = fall_follow_rate_y
	elif p.y < _focus_y - dead_zone_y * 1.6:
		_focus_y = p.y + dead_zone_y * 1.6

	var desired := Vector2(p.x + _lead, _focus_y - vertical_bias)
	global_position.x = lerpf(global_position.x, desired.x, 1.0 - exp(-follow_rate_x * delta))
	global_position.y = lerpf(global_position.y, desired.y, 1.0 - exp(-rate * delta))


func _process(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time -= delta
		var k := clampf(_shake_time / 0.35, 0.0, 1.0)
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amount * k
		if _shake_time <= 0.0:
			offset = Vector2.ZERO


## Settings changed mid-run: ease to the new zoom.
func apply_view() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "zoom", Vector2.ONE * view_zoom, 0.4)


## Short, purposeful screen shake (impacts only).
func shake(amount: float, time: float = 0.3) -> void:
	if not shake_enabled:
		return
	_shake_amount = maxf(_shake_amount if _shake_time > 0.0 else 0.0, amount)
	_shake_time = maxf(_shake_time, time)


func _desired() -> Vector2:
	return Vector2(target.global_position.x, target.global_position.y - vertical_bias)


## Jump straight to the target (after respawns).
func snap() -> void:
	if target == null:
		return
	_lead = 0.0
	_focus_y = target.global_position.y
	global_position = _desired()
	reset_smoothing()
