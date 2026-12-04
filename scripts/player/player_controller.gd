class_name PlayerController
extends CharacterBody2D
## The courier's movement. One small state machine; each state is a method.
## Origin = feet centre. All tuning lives in a MovementTuning resource.
##
## Contextual parkour: wall-run, wall-jump, vault and ledge-grab trigger from
## movement + geometry, so touch input only needs left/right/jump/slide/pulse.

signal state_changed(old_state: State, new_state: State)
signal jumped(kind: StringName)        # &"ground", &"wall", &"slide", &"coyote"
signal landed(impact_speed: float)
signal vaulted
signal ledge_grabbed
signal respawned
signal head_bumped
signal hurt(remaining_hp: int)
## A locked skill was attempted: result is "bought", "field" or "need".
signal skill_unlocked(skill_id: String, result: String)
signal trick_performed(trick_name: String)
signal glide_changed(active: bool)
## Boss fight: a kick started (air = the diving kick).
signal kicked(air: bool)

enum State { GROUND, AIR, SLIDE, ROLL, WALL_RUN, WALL_SLIDE, VAULT, LEDGE_HANG, LEDGE_CLIMB, TRICK, GLIDE, VEHICLE }

const WALL_RUN_GROUP: StringName = &"wall_run"
const STAND_SIZE := Vector2(26, 82)  # Matches the drawn body height (head top ~83 px).
const SHORT_SIZE := Vector2(26, 34)
const WORLD_MASK := 1

@export var tuning: MovementTuning
## Disable to freeze the player (cinematics, pause menus).
@export var input_enabled: bool = true
## While input is disabled, cutscenes can still steer: -1, 0 or 1.
var scripted_input_x: float = 0.0
## Knockback when hit: horizontal away from the source, and upward.
@export var hurt_knockback: Vector2 = Vector2(340.0, 380.0)
@export var hurt_control_lock: float = 0.28

var state: State = State.AIR
var facing: int = 1
## Simple controls: Kael runs forward on his own; the player only jumps
## and slides. Airborne he keeps going the way he faces (no steering), so
## wall jumps between two walls still work; ledges climb automatically.
static var auto_run: bool = false

## Boss arena: auto-run closes to this target's striking range and holds
## there instead of running past, and the pulse button kicks.
var engage: Node2D = null
var engage_range: float = 175.0
var kick_cooldown: float = 0.5
## Time left in the current kick (> 0 = kicking).
var kicking: float = 0.0
var kick_air: bool = false
var _kick_cd: float = 0.0
var _kick_landed: bool = false
var input_x: float = 0.0
var state_time: float = 0.0
## Last wall touched: -1 = wall on the left, 1 = wall on the right.
var wall_dir: int = 0

var _jump_buffer: float = 0.0
## Gear (Store): Kinetic Boots give one air jump; the Jet Pack thrusts
## while JUMP is held in the air, on fuel that refills on the ground.
var has_boots: bool = false
var has_jet: bool = false
var _air_jumps: int = 0
const JET_FUEL := 0.9
var jet_fuel: float = JET_FUEL
var jetting: bool = false
## The tutorial presses an action for the player after a freeze-frame:
## read as "just pressed" on the next physics frame.
var _forced: StringName = &""
var _slide_buffer: float = 0.0
var _coyote: float = 0.0
var _wall_coyote: float = 0.0
var _wall_coyote_dir: int = 0
var _wall_lock: float = 0.0
var _wall_lock_dir: int = 0
var _jump_cut_allowed: bool = false
var _jump_held: bool = false
var _hard_land: float = 0.0
var _ledge_cooldown: float = 0.0
var _wall_runs_used: Dictionary = {}  # collider instance id -> true, reset on landing
var _pre_move_velocity: Vector2 = Vector2.ZERO
## Horizontal speed just before touching a wall (walls zero vx on impact).
var _approach_speed: float = 0.0
var _approach_dir: int = 0
var _approach_timer: float = 0.0
var _climb_from: Vector2
var _climb_to: Vector2
var _short: bool = false
var _hurt_lock: float = 0.0
## Set by a TrickZone while the player is inside its window.
var active_trick_zone: TrickZone
var trick_zone_running: TrickZone
var _trick_path: PackedVector2Array
var _trick_duration: float = 0.5
var _trick_exit: Vector2
## Flight: GLIDE carries a hang glider (fast, flat) or a parachute (slow).
enum Glide { GLIDER, PARACHUTE }
var glide_mode: Glide = Glide.GLIDER
## Skydive before the canopy opens (visual only; the state is AIR).
var freefall: bool = false
## The vehicle he is riding (State.VEHICLE): it drives, he rides along.
var vehicle: Node2D
## Set every physics frame by an Updraft the player is inside (px/s of lift).
var updraft: float = 0.0
var _flares: int = 0
## Optional Health child; the player is unkillable without one.
@onready var health: Health = get_node_or_null(^"Health") as Health

@onready var _collision: CollisionShape2D = $Collision
var _shape: RectangleShape2D
var _stand_query_shape := RectangleShape2D.new()


func _ready() -> void:
	if tuning == null:
		push_warning("PlayerController: no MovementTuning assigned, using defaults.")
		tuning = MovementTuning.new()
	# Own copy of the shape so resizing for slides never affects other instances.
	_shape = (_collision.shape as RectangleShape2D).duplicate() if _collision.shape is RectangleShape2D else RectangleShape2D.new()
	_collision.shape = _shape
	_stand_query_shape.size = STAND_SIZE - Vector2(2, 2)
	_set_short(false)
	floor_snap_length = 10.0
	floor_constant_speed = true
	floor_max_angle = deg_to_rad(50.0)
	_apply_gear()
	_refuel()


## What the courier bought in the store.
func _apply_gear() -> void:
	has_boots = Store.equipped("gear_kinetic_boots")
	has_jet = Store.equipped("gear_jet_pack")
	if health != null:
		# Hard starts with 2 lives; the jacket always adds one.
		health.max_hp = int(GameSettings.diff(3, 3, 2)) + (1 if Store.equipped("gear_jacket") else 0)
		health.invulnerable_time = GameSettings.diff(1.0, 0.85, 0.7)
		health.restore()
	var pulse := get_node_or_null(^"Pulse") as PulseAbility
	if pulse != null and Store.equipped("gear_pulse_gauntlet"):
		pulse.cooldown = 0.7
		pulse.radius = 250.0
	var model := get_node_or_null(^"Model") as SilhouetteModel
	if model != null:
		model.rim_color = Store.rim_color()
		model.set_colors(model.body_color, model.rim_color)
		if (has_boots or has_jet) and get_node_or_null(^"GearFX") == null:
			var fx := GearFX.new()
			fx.name = "GearFX"
			fx.player = self
			fx.model = model
			add_child(fx)


# --------------------------------------------------------------------------
# Main loop
# --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_read_input(delta)
	_tick_timers(delta)
	state_time += delta

	if state == State.VEHICLE:
		return  # The vehicle moves him.
	match state:
		State.GROUND: _state_ground(delta)
		State.AIR: _state_air(delta)
		State.SLIDE: _state_slide(delta)
		State.ROLL: _state_roll(delta)
		State.WALL_RUN: _state_wall_run(delta)
		State.WALL_SLIDE: _state_wall_slide(delta)
		State.VAULT: _state_vault(delta)
		State.LEDGE_HANG: _state_ledge_hang(delta)
		State.LEDGE_CLIMB: _state_ledge_climb(delta)
		State.TRICK: _state_trick(delta)
		State.GLIDE: _state_glide(delta)

	if state == State.LEDGE_HANG or state == State.LEDGE_CLIMB or state == State.TRICK:
		return  # Scripted positioning; no physics move.

	_pre_move_velocity = velocity
	move_and_slide()
	_after_move()


func force_press(action: StringName) -> void:
	_forced = action


func _just(action: StringName) -> bool:
	return Input.is_action_just_pressed(action) or _forced == action


func _read_input(delta: float) -> void:
	_read_input_inner(delta)
	_forced = &""


func _read_input_inner(delta: float) -> void:
	if not input_enabled or _hurt_lock > 0.0:
		input_x = scripted_input_x if not input_enabled else 0.0
		_jump_held = false
		return
	input_x = Input.get_axis(&"move_left", &"move_right")
	if absf(input_x) < 0.25:
		input_x = 0.0
	else:
		input_x = signf(input_x)
	_jump_held = Input.is_action_pressed(&"jump")
	if auto_run:
		var grounded := state == State.GROUND or state == State.SLIDE or state == State.ROLL
		input_x = 1.0 if grounded else float(facing)
		if engage != null and is_instance_valid(engage):
			input_x = _engage_input(grounded)
		_jump_held = true  # Every jump is a full jump: one rhythm to learn.
	if _just(&"jump"):
		_jump_buffer = tuning.jump_buffer_time
	# Slide: dedicated button, or down while running (what most players try first).
	if _just(&"slide") or (Input.is_action_just_pressed(&"move_down") and absf(velocity.x) >= tuning.slide_min_entry_speed):
		_slide_buffer = 0.12
	if _wall_lock > 0.0 and int(input_x) == _wall_lock_dir:
		input_x = 0.0  # Ignore steering back into the wall just jumped from.
	_check_trick_gesture()


func _check_trick_gesture() -> void:
	var zone := active_trick_zone
	if zone == null or state == State.TRICK or state == State.GLIDE or not is_instance_valid(zone):
		return
	var up := _just(&"jump")
	var down := _just(&"slide") or Input.is_action_just_pressed(&"move_down")
	var want_up := zone.gesture() == TrickZone.Gesture.UP
	if not ((want_up and up) or (not want_up and down)):
		return
	if not zone.can_trigger(self):
		return
	# Locked skill: attempting it buys it on the spot (a required one the
	# courier can't afford is unlocked anyway; an optional one isn't).
	var sid := Store.skill_for_trick(zone.trick)
	if sid != "" and not Store.owns(sid):
		var result := Store.field_unlock(sid, zone.mandatory)
		zone.play_unlock(result)
		skill_unlocked.emit(sid, result)
		if result == "need":
			return
	_jump_buffer = 0.0
	_slide_buffer = 0.0
	_start_trick(zone)


func _start_trick(zone: TrickZone) -> void:
	trick_zone_running = zone
	var path := zone.global_path()
	path[0] = global_position  # Start exactly where the player is.
	_trick_path = path
	_trick_duration = zone.duration()
	_trick_exit = zone.exit_velocity(absf(velocity.x))
	facing = zone.direction
	if _short:
		_set_short(false)
	velocity = Vector2.ZERO
	if health != null:
		health.grant_invulnerability(_trick_duration + 0.15)
	_change_state(State.TRICK)
	zone.notify_performed()
	trick_performed.emit(zone.trick_name())


func _state_trick(_delta: float) -> void:
	var t := clampf(state_time / _trick_duration, 0.0, 1.0)
	global_position = _sample_path(_trick_path, t)
	if t >= 1.0:
		# Make sure we end somewhere free (geometry may differ slightly).
		for i in 12:
			if _is_space_free(global_position):
				break
			global_position.y -= 4.0
		velocity = _trick_exit
		trick_zone_running = null
		_change_state(State.AIR)


## 0..1 progress through the current trick (animator uses this).
func trick_progress() -> float:
	return clampf(state_time / _trick_duration, 0.0, 1.0) if state == State.TRICK else 0.0


static func _sample_path(pts: PackedVector2Array, t: float) -> Vector2:
	# Catmull-Rom through the points: smooth, passes every authored point.
	var n := pts.size()
	if n == 0:
		return Vector2.ZERO
	if n == 1:
		return pts[0]
	var u := t * float(n - 1)
	var i := mini(int(u), n - 2)
	var f := u - float(i)
	var p0 := pts[maxi(i - 1, 0)]
	var p1 := pts[i]
	var p2 := pts[i + 1]
	var p3 := pts[mini(i + 2, n - 1)]
	var f2 := f * f
	var f3 := f2 * f
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f3)


func _tick_timers(delta: float) -> void:
	_kick_cd = maxf(_kick_cd - delta, 0.0)
	if kicking > 0.0:
		kicking = maxf(kicking - delta, 0.0)
		_kick_contact()
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	_slide_buffer = maxf(_slide_buffer - delta, 0.0)
	_coyote = maxf(_coyote - delta, 0.0)
	_wall_coyote = maxf(_wall_coyote - delta, 0.0)
	_wall_lock = maxf(_wall_lock - delta, 0.0)
	_hard_land = maxf(_hard_land - delta, 0.0)
	_ledge_cooldown = maxf(_ledge_cooldown - delta, 0.0)
	_approach_timer = maxf(_approach_timer - delta, 0.0)
	_hurt_lock = maxf(_hurt_lock - delta, 0.0)
	if absf(velocity.x) > 1.0 and not is_on_wall():
		_approach_speed = absf(velocity.x)
		_approach_dir = int(signf(velocity.x))
		_approach_timer = 0.2


func _after_move() -> void:
	var on_floor := is_on_floor()
	match state:
		State.GROUND:
			if not on_floor:
				_coyote = tuning.coyote_time
				_change_state(State.AIR)
		State.SLIDE, State.ROLL:
			if not on_floor:
				_coyote = tuning.coyote_time
				_change_state(State.AIR)
		State.GLIDE:
			if on_floor:
				_land(minf(_pre_move_velocity.y, tuning.roll_land_speed * 0.5))
			elif is_on_wall():
				end_glide()
		State.AIR, State.VAULT, State.WALL_RUN, State.WALL_SLIDE:
			if on_floor and _pre_move_velocity.y >= 0.0:
				_land(_pre_move_velocity.y)
			elif is_on_ceiling() and _pre_move_velocity.y < -60.0:
				# Head hit something: kill upward speed, start falling, react.
				velocity.y = 60.0
				_jump_cut_allowed = false
				if state == State.WALL_RUN:
					_change_state(State.WALL_SLIDE)
				head_bumped.emit()
	# Leave the short collision shape as soon as there is room to stand.
	if _short and state != State.SLIDE and state != State.ROLL and _can_stand():
		_set_short(false)


# --------------------------------------------------------------------------
# States
# --------------------------------------------------------------------------

func _state_ground(delta: float) -> void:
	var control := tuning.hard_land_control if _hard_land > 0.0 else 1.0
	_run(delta, tuning.ground_accel * control, tuning.ground_decel, tuning.turn_accel * control, tuning.ground_decel * 0.3)
	_face_input()
	velocity.y += tuning.gravity * delta  # Keeps floor contact on slopes / edges.
	if _jump_buffer > 0.0:
		_jump(&"ground")
		return
	# Boss arena: a slide from a standstill is a quick slide back, away
	# from the target (under a high laser).
	if _slide_buffer > 0.0 and engage != null and absf(velocity.x) < tuning.slide_min_entry_speed:
		velocity.x = -float(facing) * tuning.slide_min_entry_speed * 1.15
	if _slide_buffer > 0.0 and absf(velocity.x) >= tuning.slide_min_entry_speed:
		_start_slide()
		return
	# Vault while running, or when pushing into a low obstacle from a standstill.
	if input_x != 0.0 and (is_on_wall() or (absf(velocity.x) >= tuning.vault_min_speed and input_x == signf(velocity.x))):
		_try_vault(int(input_x))


func _state_air(delta: float) -> void:
	if _jump_buffer > 0.0:
		if _coyote > 0.0:
			_jump(&"coyote")
			return
		var near := _wall_near()
		if near != 0:
			_wall_jump(near)
			return
		if _wall_coyote > 0.0:
			_wall_jump(_wall_coyote_dir)
			return
		if has_boots and _air_jumps > 0:
			_air_jumps -= 1
			_jump(&"double")
			velocity.y = -tuning.jump_velocity() * 0.9
			return
		if has_jet and jet_fuel > 0.1 and not jetting:
			_jump_buffer = 0.0
			jetting = true
			jumped.emit(&"jet")
	if jetting:
		if Input.is_action_pressed(&"jump") and jet_fuel > 0.0:
			jet_fuel = maxf(jet_fuel - delta, 0.0)
			# Thrust: arrest the fall, climb a little, push forward.
			velocity.y = move_toward(velocity.y, -300.0, 2600.0 * delta)
			velocity.x = move_toward(velocity.x, float(facing) * maxf(absf(velocity.x), tuning.max_run_speed * 1.15), 900.0 * delta)
		else:
			jetting = false
	_run(delta, tuning.air_accel, tuning.air_decel, tuning.air_turn_accel, tuning.air_decel * 0.05)
	_face_input()
	_apply_jump_cut()
	# The pack carries him: no gravity while it thrusts.
	_apply_gravity(delta, 0.0 if jetting else 1.0)
	if is_on_wall_only() or _wall_near() != 0:
		_on_wall_contact()


func _state_slide(delta: float) -> void:
	var dir := signf(velocity.x) if velocity.x != 0.0 else float(facing)
	velocity.x = move_toward(velocity.x, 0.0, tuning.slide_friction * delta)
	velocity.y += tuning.gravity * delta
	var blocked := not _can_stand()
	if is_on_wall() and _try_vault(int(signf(dir))):
		return  # Slid into a low obstacle: hop it instead of stopping dead.
	if blocked:
		# Never get stuck under low geometry: keep a crawl speed until clear.
		velocity.x = dir * maxf(absf(velocity.x), tuning.slide_blocked_speed)
	if _jump_buffer > 0.0 and not blocked:
		velocity.x *= tuning.slide_jump_boost
		_jump(&"slide")
		return
	var done := state_time >= tuning.slide_max_time or (state_time >= tuning.slide_min_time and absf(velocity.x) <= tuning.slide_exit_speed)
	if done and not blocked:
		_change_state(State.GROUND)


func _state_roll(delta: float) -> void:
	velocity.x = move_toward(velocity.x, float(facing) * tuning.max_run_speed, tuning.ground_accel * 0.5 * delta)
	velocity.y += tuning.gravity * delta
	if _jump_buffer > 0.0 and _can_stand():
		_jump(&"ground")
		return
	if _slide_buffer > 0.0:
		_start_slide()  # Roll straight into a slide.
		return
	if state_time >= tuning.roll_time and _can_stand():
		_change_state(State.GROUND)


func _state_wall_run(delta: float) -> void:
	velocity.x = float(wall_dir) * 80.0  # Press into the wall to keep contact.
	_apply_gravity(delta, tuning.wall_run_gravity_mult)
	if _jump_buffer > 0.0:
		_wall_jump(wall_dir)
		return
	if _try_ledge_grab():
		return
	if _wall_near() != wall_dir:
		# Ran off the top of the wall: carry on over it.
		velocity.x = float(wall_dir) * 220.0
		_change_state(State.AIR)
		return
	if state_time >= tuning.wall_run_duration or velocity.y >= 0.0:
		_change_state(State.WALL_SLIDE)


func _state_wall_slide(delta: float) -> void:
	velocity.x = float(wall_dir) * 80.0
	_apply_gravity(delta, 1.0)
	velocity.y = minf(velocity.y, tuning.wall_slide_max_speed)
	if _jump_buffer > 0.0:
		_wall_jump(wall_dir)
		return
	if _try_ledge_grab():
		return
	if int(input_x) == -wall_dir or (input_x == 0.0 and state_time > 0.35) or _wall_near() != wall_dir:
		_wall_coyote = tuning.wall_coyote_time
		_wall_coyote_dir = wall_dir
		velocity.x = float(-wall_dir) * 60.0
		_change_state(State.AIR)


func _state_vault(delta: float) -> void:
	# A committed hop over the obstacle; steering still works but no jump-cut.
	_run(delta, tuning.air_accel, tuning.air_decel * 0.2, tuning.air_turn_accel, 0.0)
	_apply_gravity(delta, 1.0)
	# Vault straight into a tall wall: chain into a wall-run / wall-slide.
	# (Head-height ray, so the low obstacle being vaulted never counts.)
	if state_time > 0.08:
		var o := global_position
		var tall := _ray(o + Vector2(0, -70), o + Vector2(float(facing) * (STAND_SIZE.x * 0.5 + 4.0), -70))
		if not tall.is_empty():
			_change_state(State.AIR)
			_on_wall_contact()
			return
	if state_time > 0.6:
		_change_state(State.AIR)


func _state_ledge_hang(_delta: float) -> void:
	velocity = Vector2.ZERO
	var toward := int(input_x) == wall_dir
	var up := input_enabled and Input.is_action_pressed(&"move_up")
	var down := input_enabled and Input.is_action_pressed(&"move_down")
	if _jump_buffer > 0.0 or toward or up:
		_jump_buffer = 0.0
		_climb_from = global_position
		_change_state(State.LEDGE_CLIMB)
	elif down or int(input_x) == -wall_dir:
		_ledge_cooldown = 0.3
		velocity = Vector2(float(-wall_dir) * 90.0, 0.0)
		_change_state(State.AIR)


func _state_ledge_climb(_delta: float) -> void:
	var t := clampf(state_time / tuning.ledge_climb_time, 0.0, 1.0)
	# Up first, then over the lip: an eased two-part path.
	var up_t := clampf(t / 0.6, 0.0, 1.0)
	var over_t := clampf((t - 0.45) / 0.55, 0.0, 1.0)
	var p := _climb_from
	p.y = lerpf(_climb_from.y, _climb_to.y, ease(up_t, 0.5))
	p.x = lerpf(_climb_from.x, _climb_to.x, ease(over_t, 2.0))
	global_position = p
	if t >= 1.0:
		velocity = Vector2(float(wall_dir) * 180.0, 0.0)
		_change_state(State.GROUND)


# --------------------------------------------------------------------------
# Actions
# --------------------------------------------------------------------------

func _jump(kind: StringName) -> void:
	_jump_buffer = 0.0
	_coyote = 0.0
	velocity.y = -tuning.jump_velocity()
	_jump_cut_allowed = true
	if _short:
		_set_short(false)
	_change_state(State.AIR)
	jumped.emit(kind)


func _wall_jump(dir: int) -> void:
	_jump_buffer = 0.0
	_wall_coyote = 0.0
	velocity = Vector2(float(-dir) * tuning.wall_jump_speed.x, -tuning.wall_jump_speed.y)
	_wall_lock = tuning.wall_jump_lock_time
	_wall_lock_dir = dir
	_jump_cut_allowed = true
	facing = -dir
	_change_state(State.AIR)
	jumped.emit(&"wall")


func _start_slide() -> void:
	_slide_buffer = 0.0
	var dir := signf(velocity.x)
	velocity.x = dir * maxf(absf(velocity.x), tuning.slide_boost_speed)
	facing = int(dir)
	_set_short(true)
	_change_state(State.SLIDE)


func _on_wall_contact() -> void:
	var dir := _wall_near()
	if dir == 0:
		return
	wall_dir = dir
	if _try_ledge_grab():
		return
	var collider := _wall_collider(dir)
	var speed_into := _approach_speed if (_approach_timer > 0.0 and _approach_dir == dir) else 0.0
	var pushing := int(input_x) == dir
	if collider != null and collider.is_in_group(WALL_RUN_GROUP) \
			and not _wall_runs_used.has(collider.get_instance_id()) \
			and speed_into >= tuning.wall_run_min_speed \
			and (pushing or speed_into >= tuning.max_run_speed * 0.9):
		_wall_runs_used[collider.get_instance_id()] = true
		velocity.y = -maxf(tuning.wall_run_up_speed, -velocity.y)
		facing = dir
		_change_state(State.WALL_RUN)
	elif pushing and velocity.y > 0.0:
		facing = dir
		_change_state(State.WALL_SLIDE)


func _try_vault(direction: int) -> bool:
	var dir := float(direction)
	var origin := global_position
	var reach := STAND_SIZE.x * 0.5 + maxf(absf(velocity.x), tuning.vault_min_speed) * 0.12
	var low := _ray(origin + Vector2(0, -tuning.vault_min_height - 2.0), origin + Vector2(dir * reach, -tuning.vault_min_height - 2.0))
	if low.is_empty():
		return false
	var high_y := -tuning.vault_max_height - 6.0
	if not _ray(origin + Vector2(0, high_y), origin + Vector2(dir * (reach + 30.0), high_y)).is_empty():
		return false  # Too tall: that's a wall, not a vault.
	var face_x: float = (low.position as Vector2).x
	var top := _ray(Vector2(face_x + dir * 6.0, origin.y + high_y), Vector2(face_x + dir * 6.0, origin.y - 1.0))
	if top.is_empty():
		return false
	if not _can_stand() and _short:
		# Sliding under something: only vault if there's headroom over the obstacle.
		if not _is_space_free(Vector2(face_x + dir * 6.0, (top.position as Vector2).y - 1.0)):
			return false
	var h: float = origin.y - (top.position as Vector2).y
	if h < tuning.vault_min_height or h > tuning.vault_max_height:
		return false
	var rise := h + tuning.vault_clearance
	velocity.y = -sqrt(2.0 * tuning.gravity * rise)
	velocity.x = dir * maxf(absf(velocity.x), tuning.vault_min_speed)
	facing = direction
	_jump_cut_allowed = false
	if _short:
		_set_short(false)
	_change_state(State.VAULT)
	vaulted.emit()
	return true


func _try_ledge_grab() -> bool:
	if _ledge_cooldown > 0.0 or wall_dir == 0:
		return false
	var moving_up_fast := velocity.y < -260.0 and state != State.WALL_RUN
	if moving_up_fast:
		return false
	if state != State.WALL_RUN and int(input_x) != wall_dir:
		return false
	var dir := float(wall_dir)
	var o := global_position
	var reach := STAND_SIZE.x * 0.5 + 10.0
	var chest := _ray(o + Vector2(0, -50), o + Vector2(dir * reach, -50))
	if chest.is_empty():
		return false
	var head_y := -STAND_SIZE.y - tuning.ledge_grab_reach
	if not _ray(o + Vector2(0, head_y), o + Vector2(dir * reach, head_y)).is_empty():
		return false  # Wall continues above: no ledge here.
	var wall_x: float = (chest.position as Vector2).x
	var top := _ray(Vector2(wall_x + dir * 6.0, o.y + head_y), Vector2(wall_x + dir * 6.0, o.y - 40.0))
	if top.is_empty():
		return false
	var ledge_y: float = (top.position as Vector2).y
	var stand_pos := Vector2(wall_x + dir * (STAND_SIZE.x * 0.5 + 6.0), ledge_y - 0.5)
	if not _is_space_free(stand_pos):
		return false
	velocity = Vector2.ZERO
	global_position = Vector2(wall_x - dir * (STAND_SIZE.x * 0.5 + 0.5), ledge_y + STAND_SIZE.y - 8.0)
	_climb_to = stand_pos
	facing = wall_dir
	reset_physics_interpolation()
	_change_state(State.LEDGE_HANG)
	ledge_grabbed.emit()
	return true


## Open the glider / parachute (from a GlideZone or a level entrance).
func start_glide(mode: Glide = Glide.GLIDER) -> void:
	glide_mode = mode
	freefall = false
	_flares = 2
	_set_short(false)
	trick_zone_running = null
	velocity.y = minf(velocity.y, 160.0)
	_change_state(State.GLIDE)


## Let go: back to a normal fall.
func end_glide() -> void:
	if state != State.GLIDE:
		return
	_change_state(State.AIR)


## Glider: fast and flat, sinking slowly; updrafts lift it. JUMP flares for
## a short climb (twice per flight), SLIDE lets go. Parachute: slow, steady.
func _state_glide(delta: float) -> void:
	var glider := glide_mode == Glide.GLIDER
	var speed := 500.0 if glider else 210.0
	if not auto_run and input_x != 0.0:
		speed *= 1.0 + 0.2 * input_x * float(facing)
	velocity.x = move_toward(velocity.x, float(facing) * speed, 700.0 * delta)
	var sink := (100.0 if glider else 150.0) - updraft
	velocity.y = move_toward(velocity.y, sink, (900.0 if updraft <= 0.0 else 1400.0) * delta)
	updraft = 0.0
	if _jump_buffer > 0.0 and _flares > 0 and glider:
		_jump_buffer = 0.0
		_flares -= 1
		velocity.y = -320.0
		jumped.emit(&"flare")
	elif _slide_buffer > 0.0:
		_slide_buffer = 0.0
		end_glide()


func _refuel() -> void:
	_air_jumps = 1
	jet_fuel = JET_FUEL
	jetting = false


func _land(impact: float) -> void:
	_refuel()
	_wall_runs_used.clear()
	_jump_cut_allowed = false
	if impact >= tuning.roll_land_speed and input_x != 0.0:
		facing = int(input_x)
		velocity.x = float(facing) * maxf(absf(velocity.x), tuning.max_run_speed * 0.85)
		_set_short(true)
		_change_state(State.ROLL)
	else:
		if impact >= tuning.roll_land_speed * 0.75:
			_hard_land = tuning.hard_land_time
		_change_state(State.GROUND)
	landed.emit(impact)


## Take a hit from something at `source`. Returns true if it landed.
func take_hit(source: Vector2, amount: int = 1) -> bool:
	if health == null or not health.damage(amount):
		return false
	if state == State.VEHICLE:
		hurt.emit(health.hp)  # Hit through the bodywork: no knockback.
		return true
	var dir := signf(global_position.x - source.x)
	if dir == 0.0:
		dir = float(-facing)
	velocity = Vector2(dir * hurt_knockback.x, -hurt_knockback.y)
	_hurt_lock = hurt_control_lock
	_jump_buffer = 0.0
	_jump_cut_allowed = false
	if _short and _can_stand():
		_set_short(false)
	_change_state(State.AIR)
	hurt.emit(health.hp)
	return true


## Auto-run in a boss arena: hold at striking range on Kael's side of the
## target, facing it.
func _engage_input(grounded: bool) -> float:
	var ex := engage.global_position.x
	var side := -1.0 if global_position.x < ex else 1.0
	if kicking > 0.0:
		return float(facing)
	if not grounded or (engage.has_method(&"holding") and bool(engage.call(&"holding"))):
		facing = -int(side)
		return 0.0
	var rng := engage_range
	if engage.has_method(&"engage_distance"):
		rng = float(engage.call(&"engage_distance"))
	var d := (ex + side * rng) - global_position.x
	if absf(d) > 22.0:
		return signf(d)
	facing = -int(side)
	return 0.0


## Kick (the pulse button while engaged). On the ground: a short lunging
## flip kick. In the air: a diving kick, harder, down onto the target.
func kick() -> bool:
	if _kick_cd > 0.0 or _hurt_lock > 0.0 or not input_enabled:
		return false
	if not (state == State.GROUND or state == State.AIR or state == State.SLIDE):
		return false
	_kick_cd = kick_cooldown
	kick_air = state == State.AIR
	kicking = 0.42
	_kick_landed = false
	if engage != null and is_instance_valid(engage):
		facing = 1 if engage.global_position.x > global_position.x else -1
	if kick_air:
		velocity = Vector2(facing * 520.0, 560.0)
	else:
		velocity = Vector2(facing * 420.0, -300.0)
		if _short and _can_stand():
			_set_short(false)
		_change_state(State.AIR)
	kicked.emit(kick_air)
	return true


## The kick's foot reaches the target once per kick: it decides the
## result ("hit" bounces Kael off, "block" knocks him back).
func _kick_contact() -> void:
	if _kick_landed or engage == null or not is_instance_valid(engage) or not engage.has_method(&"kick_hit"):
		return
	if health != null and health.is_dead():
		return
	var d := engage.global_position - global_position
	if absf(d.x) > 150.0 or d.y < -40.0 or d.y > 260.0:
		return
	_kick_landed = true
	var result := String(engage.call(&"kick_hit", self, kick_air))
	kicking = minf(kicking, 0.12)
	if result == "block":
		velocity = Vector2(-facing * 420.0, -260.0)
	else:
		velocity = Vector2(-facing * 260.0, -380.0)
	_change_state(State.AIR)


func is_hurt_locked() -> bool:
	return _hurt_lock > 0.0


## Put the player back at a spot without touching health (trick soft-fail).
func reposition(at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	_set_short(false)
	_hurt_lock = 0.0
	trick_zone_running = null
	_change_state(State.AIR)
	reset_physics_interpolation()
	respawned.emit()


## Put the player at `at`, ready to run. `heal` refills health (level
## start); checkpoint respawns after a fall keep it.
func respawn(at: Vector2, heal: bool = true) -> void:
	_refuel()
	freefall = false
	visible = true
	vehicle = null
	global_position = at
	velocity = Vector2.ZERO
	_wall_runs_used.clear()
	_set_short(false)
	_hurt_lock = 0.0
	_change_state(State.AIR)
	if health != null:
		if heal or health.is_dead():
			health.restore()
		health.grant_invulnerability(1.0)
	reset_physics_interpolation()
	respawned.emit()


# --------------------------------------------------------------------------
# Helpers
# --------------------------------------------------------------------------

func _run(delta: float, accel: float, decel: float, turn: float, overspeed_decay: float) -> void:
	var target := input_x * tuning.max_run_speed
	if input_x == 0.0:
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	elif velocity.x != 0.0 and signf(input_x) != signf(velocity.x):
		velocity.x = move_toward(velocity.x, target, turn * delta)
	elif absf(velocity.x) > tuning.max_run_speed:
		# Keep momentum from slides / wall-jumps; bleed it off gently.
		velocity.x = move_toward(velocity.x, target, overspeed_decay * delta)
	else:
		velocity.x = move_toward(velocity.x, target, accel * delta)


func _apply_gravity(delta: float, mult: float) -> void:
	var g := tuning.gravity * mult
	if velocity.y > 0.0:
		g *= tuning.fall_gravity_mult
	elif _jump_held and absf(velocity.y) < tuning.apex_speed_threshold:
		g *= tuning.apex_gravity_mult
	velocity.y = minf(velocity.y + g * delta, tuning.max_fall_speed)


func _apply_jump_cut() -> void:
	if _jump_cut_allowed and not _jump_held and velocity.y < 0.0:
		velocity.y *= tuning.jump_cut_mult
		_jump_cut_allowed = false
	if velocity.y >= 0.0:
		_jump_cut_allowed = false


func _face_input() -> void:
	if input_x != 0.0:
		facing = int(input_x)


func _change_state(new_state: State) -> void:
	if new_state == state:
		return
	var old := state
	state = new_state
	state_time = 0.0
	if new_state != State.AIR:
		jetting = false
	state_changed.emit(old, new_state)
	if old == State.GLIDE or new_state == State.GLIDE:
		glide_changed.emit(new_state == State.GLIDE)


## Climb into a vehicle: hidden, carried by it until exit_vehicle().
func enter_vehicle(v: Node2D) -> void:
	vehicle = v
	velocity = Vector2.ZERO
	_set_short(false)
	trick_zone_running = null
	visible = false
	_change_state(State.VEHICLE)


## Bail out (or be thrown out) with a launch velocity.
func exit_vehicle(launch: Vector2) -> void:
	vehicle = null
	visible = true
	velocity = launch
	facing = 1 if launch.x >= 0.0 else -1
	_change_state(State.AIR)
	reset_physics_interpolation()


func _set_short(short: bool) -> void:
	_short = short
	var s := SHORT_SIZE if short else STAND_SIZE
	_shape.size = s
	_collision.position = Vector2(0, -s.y * 0.5)


func _can_stand() -> bool:
	return _is_space_free(global_position + Vector2(0, -1.0))


func _is_space_free(feet: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _stand_query_shape
	q.transform = Transform2D(0.0, feet + Vector2(0, -STAND_SIZE.y * 0.5))
	q.collision_mask = WORLD_MASK
	q.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


## Returns -1 / 1 if a wall is within a few pixels on that side at body height, else 0.
func _wall_near() -> int:
	for dir: int in [facing, -facing]:
		if _wall_collider(dir) != null:
			return dir
	return 0


func _wall_collider(dir: int) -> Object:
	var o := global_position
	var reach := STAND_SIZE.x * 0.5 + 4.0
	for y: float in [-24.0, -54.0]:
		var hit := _ray(o + Vector2(0, y), o + Vector2(float(dir) * reach, y))
		if not hit.is_empty():
			var n: Vector2 = hit.normal
			if absf(n.x) > 0.8:
				return hit.collider
	return null


func _ray(from: Vector2, to: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(q)


func is_hard_landing() -> bool:
	return _hard_land > 0.0


func debug_info() -> Dictionary:
	return {
		"state": State.keys()[state],
		"vel": velocity.round(),
		"floor": is_on_floor(),
		"wall": _wall_near(),
		"coyote": snappedf(_coyote, 0.01),
		"buffer": snappedf(_jump_buffer, 0.01),
	}
