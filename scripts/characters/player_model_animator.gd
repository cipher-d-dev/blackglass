class_name PlayerModelAnimator
extends Node
## Drives the player's mocap SilhouetteModel from the PlayerController.
## Each state plays a segment of a clip ([start, end] seconds at a speed);
## `hold` freezes on the last frame while the state lasts. Reads the
## controller only; never changes gameplay.

@export var player: PlayerController
@export var model: SilhouetteModel
## The old procedural rig, hidden while the model is in use.
@export var rig: Node2D
## Sprint speed (px/s) at which the sprint clip plays at 1x.
@export var sprint_native_speed: float = 258.0

const S := PlayerController.State
## Collision-box centre (feet at 0): airborne bodies centre their hips here.
const AIR_HIPS_Y := -44.0

## name -> [clip, start, end, speed, hold]
const SEG := {
	"jump": ["jump", 0.1, 0.62, 1.0, true],
	"double": ["flip", 0.5, 1.4, 2.0, true],
	"roll": ["roll", 0.32, 1.0, 2.1, true],
	"slide": ["slide", 0.25, 0.8, 1.0, true],
	"vault": ["vault_1", 0.3, 0.95, 1.4, true],
	"climb": ["climb", 0.3, 1.0, 2.9, true],
	"wall_slide": ["hang_enter", 1.2, 1.27, 1.0, true],
	"hit": ["hit", 0.3, 0.9, 1.6, true],
	"pulse": ["push", 0.4, 0.9, 1.4, true],
	"kick": ["flip_kick", 0.7, 1.75, 2.5, true],
	"kick_air": ["flip_kick", 0.95, 1.75, 2.2, true],
	"t_speed_vault": ["vault_2", 0.24, 0.96, 1.7, true],
	"t_wall_flip": ["flip", 0.45, 1.45, 1.6, true],
	"t_dive_roll": ["vault_3", 0.6, 1.8, 2.2, true],
	"t_bar_swing": ["hang_enter", 1.2, 1.27, 1.0, true],
	"t_rail_grind": ["slide", 0.6, 0.62, 1.0, true],
}

var _seg_name: String = ""
var _seg: Array = []
var _offset: Vector2 = Vector2.ZERO
var _override: String = ""
var _override_time: float = 0.0
var _rot: float = 0.0
## Cutscenes: a clip that overrides the state machine until cleared.
var _cut_clip: String = ""


## Play a clip for a cutscene (end > 0 holds there). "" hands back control.
func cutscene(clip: String, start: float = 0.0, end: float = -1.0, speed: float = 1.0) -> void:
	_cut_clip = clip
	_seg_name = ""
	_seg = []
	if clip == "":
		return
	if end > 0.0:
		model.segment(clip, start, end, speed, 0.2)
	else:
		model.play(clip, 0.2, speed, true)
		model.anim.seek(start, true)


func _ready() -> void:
	if player == null or model == null:
		push_error("PlayerModelAnimator: player and model must be assigned.")
		set_process(false)
		return
	if rig != null:
		rig.visible = false
	player.jumped.connect(func(k: StringName) -> void:
		if k == &"double":
			_start("double", true)
		elif k != &"jet":
			_start("jump", true))
	player.hurt.connect(func(_hp: int) -> void: _overlay("hit", 0.4))
	player.kicked.connect(func(air: bool) -> void: _start("kick_air" if air else "kick", true))
	var pulse := player.get_node_or_null(^"Pulse")
	if pulse != null and pulse.has_signal(&"pulsed"):
		pulse.pulsed.connect(func(_h: int) -> void: _overlay("pulse", 0.32))


func _overlay(seg: String, time: float) -> void:
	# Short upper-body beats (hit, pulse) only on the ground; in the air the
	# movement pose matters more.
	if player.state == S.GROUND:
		_override = seg
		_override_time = time
		_start(seg, true)


## Play a segment; `restart` replays it even if it is already current.
func _start(name: String, restart: bool = false) -> void:
	if name == _seg_name and not restart:
		return
	_seg_name = name
	_seg = SEG[name]
	model.play(_seg[0], 0.08, _seg[3], true)
	model.anim.seek(_seg[1], true)


func _loop(clip: String, speed: float = 1.0, blend: float = 0.15) -> void:
	_seg_name = ""
	_seg = []
	model.play(clip, blend, speed)


func _process(delta: float) -> void:
	var st := player.state
	var v := player.velocity
	var airborne := false
	var rot := 0.0
	var face := player.facing
	var body_pos := Vector2.ZERO
	var scl := 1.0

	if _override != "":
		_override_time -= delta
		if _override_time <= 0.0 or st != S.GROUND:
			_override = ""

	if _cut_clip != "":
		pass
	elif player.kicking > 0.0:
		_start("kick_air" if player.kick_air else "kick")
		airborne = true
	elif _override == "":
		match st:
			S.GROUND:
				if absf(v.x) > 20.0:
					_loop("sprint", clampf(absf(v.x) / sprint_native_speed, 0.6, 2.2), 0.1)
				else:
					_loop("idle", 1.0, 0.2)
			S.GLIDE:
				# Hanging from the glider bar / parachute risers.
				_loop("hang", 1.0, 0.2)
				airborne = true
			S.AIR when player.freefall:
				# Skydive: belly-down, arms out (Mixamo "Falling").
				_loop("sky_fall", 1.0, 0.25)
				airborne = true
			S.AIR when player.jetting:
				# Jet Pack: flying forward, body out flat.
				_loop("sky_fall", 1.0, 0.18)
				airborne = true
			S.AIR:
				airborne = true
				if _seg_name == "jump" and model.anim.current_animation_position < 0.6:
					pass  # Let the jump play out.
				elif _seg_name == "double" and model.anim.current_animation_position < 1.35:
					pass  # The kinetic flip.
				elif v.y > 120.0 or _seg_name != "jump":
					_loop("fall", 1.0, 0.25)
			S.VEHICLE:
				# The vehicle says how he rides it: [clip, hold_time (-1 = loop),
				# airborne hips, body offset]. Hidden vehicles skip this.
				var veh := player.vehicle
				if veh != null and veh.has_method(&"rider_clip"):
					var rc: Array = veh.call(&"rider_clip")
					if rc.size() >= 2:
						var clip: String = rc[0]
						var at: float = rc[1]
						if at < 0.0:
							_loop(clip, 1.0, 0.15)
						elif _seg_name != "veh:" + clip:
							_seg_name = "veh:" + clip
							_seg = []
							model.segment(clip, at, at + 0.02, 1.0, 0.12)
						airborne = rc.size() > 2 and bool(rc[2])
						if rc.size() > 3:
							body_pos = rc[3]
						if rc.size() > 4:
							rot = rc[4]
						if rc.size() > 5:
							scl = rc[5]
				face = 1
			S.SLIDE:
				_start("slide")
			S.ROLL:
				_start("roll")
			S.VAULT:
				airborne = true
				_start("vault")
			S.WALL_RUN:
				_loop("sprint", 1.3, 0.08)
				face = player.wall_dir if player.wall_dir != 0 else player.facing
				rot = -PI * 0.5 * float(face)
				body_pos = Vector2(13.0 * float(face), -20.0)
			S.WALL_SLIDE:
				_start("wall_slide")
				face = player.wall_dir if player.wall_dir != 0 else player.facing
				airborne = true
			S.LEDGE_HANG:
				_loop("hang", 1.0, 0.1)
				airborne = true
			S.LEDGE_CLIMB:
				_start("climb")
			S.TRICK:
				airborne = true
				var z := player.trick_zone_running
				if z != null:
					match z.trick:
						TrickZone.Trick.SPEED_VAULT: _start("t_speed_vault")
						TrickZone.Trick.WALL_FLIP: _start("t_wall_flip")
						TrickZone.Trick.DIVE_ROLL: _start("t_dive_roll")
						TrickZone.Trick.BAR_SWING: _start("t_bar_swing")
						_: _start("t_rail_grind")

	# Segment end: hold the last frame while the state lasts.
	if not _seg.is_empty() and model.anim.current_animation_position >= float(_seg[2]):
		if _seg[4]:
			model.anim.seek(float(_seg[2]), true)
			model.anim.speed_scale = 0.0

	model.facing = face
	model.scale = Vector2.ONE * scl
	# Airborne: keep the hips on the collision centre so flips and tucks
	# rotate around the body instead of floating above it.
	var target := Vector2.ZERO
	if airborne:
		var hips := model.hips_2d()
		target = Vector2(-hips.x, AIR_HIPS_Y - hips.y)
	_offset = _offset.lerp(target, 1.0 - exp(-14.0 * delta))
	model.set_body_offset(_offset)
	_rot = lerp_angle(_rot, rot, 1.0 - exp(-16.0 * delta))
	model.rotation = _rot
	model.position = model.position.lerp(body_pos, 1.0 - exp(-16.0 * delta))
