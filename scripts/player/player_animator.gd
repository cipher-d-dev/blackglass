class_name PlayerAnimator
extends Node
## Drives the RunnerRig from the PlayerController each frame:
## - picks a target pose per state (procedural run cycle on the ground)
## - blends limb angles toward it, so transitions never snap
## - plants the feet, rotates the rig for rolls / wall-runs
## - adds squash & stretch on jumps and landings.
## Reads the controller; never changes gameplay.

@export var player: PlayerController
@export var rig: RunnerRig
@export var rig_scale: float = 0.9
## Distance (px) covered by one full run cycle (two steps).
@export var stride_length: float = 175.0
## Higher = snappier pose blending.
@export var blend_rate: float = 22.0

const S := PlayerController.State

var _angles: Dictionary = {}
var _phase: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _rotation: float = 0.0
var _y_offset: float = 0.0
var _x_offset: float = 0.0
var _bump_time: float = 0.0


func _ready() -> void:
	if player == null or rig == null:
		push_error("PlayerAnimator: player and rig must be assigned.")
		set_process(false)
		return
	rig.animate = true
	_angles = RunnerRig.POSES["idle"].duplicate()
	player.jumped.connect(_on_jumped)
	player.landed.connect(_on_landed)
	player.head_bumped.connect(_on_head_bumped)


func _process(delta: float) -> void:
	var st: PlayerController.State = player.state
	var v := player.velocity
	var speed_ratio := clampf(absf(v.x) / player.tuning.max_run_speed, 0.0, 1.5)
	var target: Dictionary
	var rate := blend_rate
	var rot_target := 0.0
	var planted := false

	match st:
		S.GROUND:
			if absf(v.x) > 20.0:
				_phase = fposmod(_phase + absf(v.x) * delta / stride_length * TAU, TAU)
				target = _run_cycle(speed_ratio)
				rate = 30.0
			else:
				target = _idle()
			planted = true
		S.SLIDE:
			target = RunnerRig.POSES["slide"]
			planted = true
		S.ROLL:
			target = RunnerRig.POSES["tuck"]
			rate = 40.0
			var t := clampf(player.state_time / player.tuning.roll_time, 0.0, 1.0)
			rot_target = TAU * ease(t, -1.6)
		S.AIR:
			if v.y < -250.0:
				target = RunnerRig.POSES["jump"] if speed_ratio < 0.6 else RunnerRig.POSES["leap"]
			elif v.y > 300.0:
				target = RunnerRig.POSES["fall"]
			else:
				target = RunnerRig.POSES["leap"]
			rate = 12.0
		S.VAULT:
			target = RunnerRig.POSES["vault"]
			rate = 30.0
		S.WALL_RUN:
			_phase = fposmod(_phase + absf(v.y) * delta / (stride_length * 0.8) * TAU, TAU)
			target = _run_cycle(1.0)
			rot_target = -deg_to_rad(55.0)
			rate = 30.0
		S.WALL_SLIDE:
			target = RunnerRig.POSES["wall_slide"]
		S.LEDGE_HANG:
			target = RunnerRig.POSES["hang"]
			rate = 35.0
		S.LEDGE_CLIMB:
			target = RunnerRig.POSES["climb"]
			rate = 25.0
		S.TRICK:
			var zone := player.trick_zone_running
			var t := player.trick_progress()
			rate = 34.0
			if zone == null:
				target = RunnerRig.POSES["leap"]
			else:
				match zone.trick:
					TrickZone.Trick.SPEED_VAULT:
						target = RunnerRig.POSES["vault"] if t < 0.6 else RunnerRig.POSES["leap"]
						rot_target = -deg_to_rad(18.0) * sin(t * PI)
					TrickZone.Trick.WALL_FLIP:
						target = RunnerRig.POSES["run"] if t < 0.3 else RunnerRig.POSES["tuck"]
						rot_target = -TAU * ease(clampf((t - 0.3) / 0.7, 0.0, 1.0), -1.8)
					TrickZone.Trick.DIVE_ROLL:
						if t < 0.55:
							target = RunnerRig.POSES["leap"]
							rot_target = deg_to_rad(72.0)  # Head-first, horizontal.
						else:
							target = RunnerRig.POSES["tuck"]
							rot_target = deg_to_rad(72.0) + TAU * ease((t - 0.55) / 0.45, -1.5) * (1.0 - 72.0 / 360.0)
					TrickZone.Trick.BAR_SWING:
						target = RunnerRig.POSES["hang"] if t < 0.75 else RunnerRig.POSES["leap"]
						rot_target = lerpf(-0.5, 1.0, t)
					TrickZone.Trick.RAIL_GRIND:
						target = RunnerRig.POSES["land"]
						rot_target = 0.0

	if player.is_hurt_locked():
		target = RunnerRig.POSES["fall"].duplicate()
		target["torso"] = -25.0
		target["head"] = -20.0
		rate = 30.0

	if _bump_time > 0.0:
		_bump_time -= delta
		target = target.duplicate()
		target["head"] = 35.0
		target["torso"] = float(target.get("torso", 0.0)) + 14.0
		target["arm_near"] = 150.0
		target["fore_near"] = 200.0
		rate = 40.0

	if player.is_hard_landing() and st == S.GROUND:
		target = RunnerRig.POSES["land"]
		rate = 40.0

	# Blend each limb angle toward the target.
	var k := 1.0 - exp(-rate * delta)
	for key: String in target:
		_angles[key] = lerpf(_angles.get(key, 0.0), target[key], k)
	rig.set_pose_angles(_angles)

	# Rotation (roll spins; wall-run tips the body onto the wall).
	if st == S.ROLL or st == S.TRICK:
		_rotation = rot_target
	else:
		_rotation = lerp_angle(_rotation, rot_target, 1.0 - exp(-18.0 * delta))
	rig.rotation = _rotation * float(player.facing)

	# Squash & stretch relaxes back to 1.
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-14.0 * delta))
	rig.scale = Vector2(rig_scale * _squash.x * float(player.facing), rig_scale * _squash.y)

	# Placement: plant feet on the floor, hug walls, centre rolls.
	var target_y: float
	var target_x := 0.0
	match st:
		S.ROLL:
			target_y = -20.0
		S.WALL_RUN:
			target_y = -40.0
			target_x = -float(player.wall_dir) * 16.0
		S.LEDGE_HANG, S.LEDGE_CLIMB:
			target_y = -44.0
		S.TRICK:
			target_y = -36.0
		_:
			target_y = -rig.lowest_point() * rig_scale if planted else -42.0
	var place_k := 1.0 - exp(-(35.0 if planted else 14.0) * delta)
	_y_offset = lerpf(_y_offset, target_y, place_k)
	_x_offset = lerpf(_x_offset, target_x, place_k)
	rig.position = Vector2(_x_offset, _y_offset)

	# Blink while invulnerable after a hit.
	var blink := player.health != null and player.health.is_invulnerable() and int(Time.get_ticks_msec() / 70) % 2 == 0
	rig.modulate.a = 0.35 if blink else 1.0

	# Scarf streams with speed; speed lines only at sprint speed.
	var wind := clampf(v.length() / player.tuning.max_run_speed, 0.0, 1.0)
	rig.scarf_wind = lerpf(rig.scarf_wind, wind, 1.0 - exp(-6.0 * delta))
	rig.speed_lines = st == S.TRICK or (absf(v.x) > player.tuning.max_run_speed * 0.92 and (st == S.GROUND or st == S.SLIDE or st == S.AIR))
	if st == S.TRICK:
		rig.scarf_wind = 1.0


func _run_cycle(speed_ratio: float) -> Dictionary:
	var amp := lerpf(0.45, 1.0, clampf(speed_ratio, 0.0, 1.0))
	var s := sin(_phase)
	var c := cos(_phase)
	var thigh_near := 22.0 + 58.0 * s * amp
	var thigh_far := 22.0 - 58.0 * s * amp
	# The knee folds most while the leg swings forward (recovery phase).
	var bend_near := 20.0 + 95.0 * maxf(0.0, c) * amp
	var bend_far := 20.0 + 95.0 * maxf(0.0, -c) * amp
	var torso := 8.0 + 14.0 * clampf(speed_ratio, 0.0, 1.0)
	return {
		"torso": torso + 2.0 * absf(s),
		"head": -torso * 0.5,
		"thigh_near": thigh_near, "shin_near": thigh_near - bend_near,
		"thigh_far": thigh_far, "shin_far": thigh_far - bend_far,
		"arm_near": 10.0 - 62.0 * s * amp, "fore_near": 10.0 - 62.0 * s * amp + 80.0 + 25.0 * s,
		"arm_far": 10.0 + 62.0 * s * amp, "fore_far": 10.0 + 62.0 * s * amp + 80.0 - 25.0 * s,
	}


func _idle() -> Dictionary:
	var pose: Dictionary = RunnerRig.POSES["idle"].duplicate()
	var breath := sin(Time.get_ticks_msec() * 0.0025)
	pose["torso"] = pose["torso"] + breath * 1.5
	pose["arm_near"] = pose["arm_near"] + breath * 2.0
	pose["arm_far"] = pose["arm_far"] - breath * 2.0
	return pose


func _on_jumped(_kind: StringName) -> void:
	# Stretch only if there's headroom, so the head never pokes into ceilings.
	_squash = Vector2(0.88, 1.12) if _headroom() > 24.0 else Vector2(0.95, 1.0)


func _on_head_bumped() -> void:
	_squash = Vector2(1.18, 0.82)
	_bump_time = 0.18


## Free space above the player's head, up to 40 px.
func _headroom() -> float:
	var top := player.global_position + Vector2(0, -PlayerController.STAND_SIZE.y)
	var q := PhysicsRayQueryParameters2D.create(top, top + Vector2(0, -40), PlayerController.WORLD_MASK, [player.get_rid()])
	var hit := player.get_world_2d().direct_space_state.intersect_ray(q)
	return 40.0 if hit.is_empty() else top.y - (hit.position as Vector2).y


func _on_landed(impact: float) -> void:
	var amount := clampf(impact / 1300.0, 0.0, 1.0)
	_squash = Vector2(1.0 + 0.25 * amount, 1.0 - 0.22 * amount)
