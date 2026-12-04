class_name HaleDuel
extends CommandMech
## Director Hale's command unit, fought head-on on the command deck.
##
## It fights in a loop: GUARD (shield up: kicks glance off) -> TELL (the
## attack is telegraphed) -> the attack -> OPEN (vents blown open and
## glowing: kick it now) -> GUARD. Attacks:
##   slam       rears up and slams: a shockwave runs both ways  -> JUMP
##   beam_high  lamp charges, a laser sweeps at chest height    -> SLIDE
##   beam_low   lamp dips, a laser along the deck               -> JUMP
##   leap       Kael got away: it leaps across and slams        -> JUMP
## Lower health makes it faster, and it chains attacks.
##
## Kicks: on the ground a lunging flip kick (1), in the air a diving kick
## (2). The Pulse Gauntlet from the store doubles both.

signal fight_won
## A kick landed or glanced off: [world position, damage (0 = blocked)].
signal kick_result(at: Vector2, damage: int)

enum Mode { IDLE, GUARD, TELL, BEAM, LEAP, OPEN, STAGGER }

## Right edge of the arena (min_x is the left).
@export var max_x: float = 1e9

var mode: Mode = Mode.IDLE
var attack: String = ""
var _mt: float = 0.0
var _phase: int = 0
var _combo: Array[String] = []
var _beam_y: float = 0.0
var _beam_hit: bool = false
var _flash: float = 0.0
var _open_mark: float = 0.0


func _ready() -> void:
	super()
	volley_every = 1e9
	_volley_t = 1e9
	max_hp = int(GameSettings.diff(14, 20, 26))
	# Close quarters: the wave must stay jumpable on reaction to the slam.
	wave_speed = GameSettings.diff(480.0, 540.0, 600.0)
	hp = max_hp
	bar_hint = ""


# --------------------------------------------------------------------------
# Tuning

func _tell_time() -> float:
	return GameSettings.diff(0.95, 0.8, 0.62) * [1.0, 0.88, 0.76][_phase]


func _open_time() -> float:
	return GameSettings.diff(1.9, 1.5, 1.15)


func _guard_time() -> float:
	return GameSettings.diff(1.3, 1.0, 0.75) * [1.0, 0.85, 0.7][_phase]


# --------------------------------------------------------------------------
# Fight

## The arena sealed: the fight starts.
func begin() -> void:
	if active:
		return
	_wake()
	_go(Mode.GUARD)


## Retry from the arena: full health, back to its corner.
func reset_fight(at_x: float) -> void:
	hp = max_hp
	hp_changed.emit(hp)
	_phase = 0
	_combo.clear()
	_dying = -1.0
	passive = false
	position = Vector2(at_x, _ground_y)
	_hip_y = HIP
	_lean = 0.0
	_go(Mode.GUARD)


func _on_player_respawned() -> void:
	pass  # The arena handles retries.


## What the player should do now, for the on-screen prompt: "jump",
## "slide", "kick" or "". prompt_progress() runs 0 -> 1 to the moment.
func prompt_action() -> String:
	match mode:
		Mode.TELL:
			return "slide" if attack == "beam_high" else "jump"
		Mode.LEAP:
			return "jump"
		Mode.OPEN:
			return "kick"
	return ""


func prompt_progress() -> float:
	match mode:
		Mode.TELL:
			if attack == "leap":
				return clampf(_mt / _tell_time(), 0.0, 1.0) * 0.5
			return clampf(_mt / maxf(_tell_time(), 0.01), 0.0, 1.0)
		Mode.LEAP:
			return 0.5 + clampf(_mt / 0.85, 0.0, 1.0) * 0.5
		Mode.OPEN:
			return clampf(_mt / _open_time(), 0.0, 1.0)
	return 0.0


## Where the vents are (world), for the kick target.
func vent_point() -> Vector2:
	return to_global(_hull_point(Vector2(0, -64)))


## Auto-run: Kael hangs back out of reach while it is guarded (time to
## read the attack), and steps in when the vents open.
func engage_distance() -> float:
	return 175.0 if mode == Mode.OPEN or mode == Mode.STAGGER else 260.0


## Kael holds his ground while it is in the air (auto-run).
func holding() -> bool:
	return mode == Mode.LEAP or (mode == Mode.TELL and attack == "leap")


func _go(m: Mode) -> void:
	mode = m
	_mt = 0.0
	_beam_hit = false


## Replaces the hunt: everything happens here (the base state machine
## stays in WALK so the legs keep stepping).
func _walk(delta: float) -> void:
	_mt += delta
	_flash = maxf(_flash - delta * 3.0, 0.0)
	_open_mark = move_toward(_open_mark, 1.0 if mode == Mode.OPEN else 0.0, delta * 6.0)
	if not active or _player == null or passive:
		_relax(delta, 0.15)
		return
	var px := _player.global_position.x
	var side := 1.0 if px > global_position.x else -1.0
	facing = int(side)
	_dir = side
	_beam_target = to_local(_player.global_position + Vector2(0, -50))
	match mode:
		Mode.GUARD:
			_relax(delta, 0.25)
			_step_toward(px - side * 300.0, 170.0, delta)
			_shove()
			if _mt >= _guard_time() and _player.input_enabled:
				_choose()
		Mode.TELL:
			_tell(delta)
		Mode.BEAM:
			_fire_beam(delta)
		Mode.LEAP:
			_leap_move(delta)
		Mode.OPEN:
			# Kneeling, vents open: the window.
			_hip_y = lerpf(_hip_y, HIP - 46.0, 1.0 - exp(-8.0 * delta))
			_lean = lerpf(_lean, 0.18, 1.0 - exp(-6.0 * delta))
			_glow = 1.0
			if _mt >= _open_time():
				_go(Mode.GUARD)
		Mode.STAGGER:
			_hip_y = lerpf(_hip_y, HIP - 60.0, 1.0 - exp(-8.0 * delta))
			_lean = lerpf(_lean, 0.3, 1.0 - exp(-6.0 * delta))
			if _mt >= 1.3:
				Audio.sfx(&"lock_on", global_position, 3.0)
				_camera_shake(12.0, 0.5)
				_go(Mode.GUARD)


func _relax(delta: float, glow: float) -> void:
	_hip_y = lerpf(_hip_y, HIP, 1.0 - exp(-4.0 * delta))
	_lean = lerpf(_lean, 0.0, 1.0 - exp(-4.0 * delta))
	_glow = move_toward(_glow, glow, delta)


func _step_toward(x: float, speed: float, delta: float) -> void:
	x = clampf(x, min_x + 120.0, max_x - 120.0)
	var diff := x - global_position.x
	if absf(diff) < 12.0:
		return
	var planted := int(_swing[0] < 0.0) + int(_swing[1] < 0.0)
	var mv := signf(diff) * minf(absf(diff) * 2.0, speed) * delta * (1.0 if planted == 2 else 0.6)
	position.x += mv
	_shift_feet(-mv)


## Too close while it is guarding: the hull shoves him back.
func _shove() -> void:
	var d := _player.global_position - global_position
	if absf(d.x) < 105.0 and absf(d.y) < 120.0 and _player.kicking <= 0.0:
		_player.velocity.x = signf(d.x if d.x != 0.0 else 1.0) * 380.0


func _choose() -> void:
	var dist := absf(_player.global_position.x - global_position.x)
	if _combo.is_empty():
		var pool := ["slam", "beam_high", "beam_low"]
		if _phase >= 1:
			_combo.assign([["slam", "beam_high"], ["beam_low", "slam"], ["beam_high", "beam_low"]].pick_random())
			if randf() < 0.35:
				_combo.assign([pool.pick_random()])
		else:
			_combo.assign([pool.pick_random()])
		if _phase >= 2 and randf() < 0.4:
			_combo.append("slam")
	if dist > 560.0:
		_combo.assign(["leap"])
	attack = _combo.pop_front()
	_go(Mode.TELL)
	Audio.sfx(&"lock_on", global_position, -2.0)


func _tell(delta: float) -> void:
	var k := clampf(_mt / _tell_time(), 0.0, 1.0)
	match attack:
		"slam", "leap":
			_hip_y = lerpf(HIP, HIP + 26.0, ease(k, 0.5))
			_lean = lerpf(0.0, -0.14, ease(k, 0.5))
			_glow = k
		"beam_high", "beam_low":
			_hip_y = lerpf(_hip_y, HIP + (10.0 if attack == "beam_high" else -30.0), 1.0 - exp(-6.0 * delta))
			_lean = lerpf(_lean, -0.04 if attack == "beam_high" else 0.12, 1.0 - exp(-6.0 * delta))
			_glow = k
	if _mt < _tell_time():
		return
	match attack:
		"slam":
			_hip_y = HIP - 26.0
			_impact()
			_next_or_open()
		"leap":
			var side := 1.0 if _player.global_position.x > global_position.x else -1.0
			_leap_from = position
			_leap_to = Vector2(clampf(_player.global_position.x - side * 300.0, min_x + 140.0, max_x - 140.0), _ground_y)
			Audio.sfx(&"whoosh", global_position, 2.0)
			_go(Mode.LEAP)
		_:
			_beam_y = _ground_y - (72.0 if attack == "beam_high" else 20.0)
			Audio.sfx(&"bolt_fire", global_position, 3.0)
			_camera_shake(6.0, 0.3)
			_go(Mode.BEAM)


func _leap_move(_delta: float) -> void:
	var k := clampf(_mt / 0.85, 0.0, 1.0)
	var p := _leap_from.lerp(_leap_to, k)
	p.y -= sin(k * PI) * 380.0
	var dx := p.x - position.x
	position = p
	_shift_feet(-dx)
	if k >= 1.0:
		position.y = _ground_y
		_impact()
		_next_or_open()


const BEAM_TIME := 0.45

func _fire_beam(_delta: float) -> void:
	_glow = 1.0
	if not _beam_hit and _player != null:
		var p := _player.global_position
		var low := _player.state == PlayerController.State.SLIDE or _player.state == PlayerController.State.ROLL
		var top := p.y - (42.0 if low else 92.0)
		var ahead := signf(p.x - global_position.x) == float(facing)
		if ahead and _beam_y > top - 6.0 and _beam_y < p.y + 4.0:
			if _player.take_hit(Vector2(global_position.x, _beam_y)):
				_beam_hit = true
	if _mt >= BEAM_TIME:
		_next_or_open()


func _next_or_open() -> void:
	if not _combo.is_empty():
		var prev := attack
		attack = _combo.pop_front()
		_go(Mode.TELL)
		# Chained: no rest, but a full tell; after a jump-dodge, extra time
		# to land before a slide-dodge.
		if attack == "beam_high" and prev != "beam_high":
			_mt = -0.45
		return
	_go(Mode.OPEN)
	Audio.sfx(&"device_beep", global_position, 0.0)


## A kick connects. Returns "hit" or "block".
func kick_hit(by: PlayerController, air: bool) -> String:
	if _dying >= 0.0 or passive:
		return "block"
	if mode != Mode.OPEN:
		kick_result.emit(by.global_position + Vector2(by.facing * 70.0, -90.0), 0)
		_deflect = 1.0
		Audio.sfx(&"bolt_pop", global_position, 0.0)
		_camera_shake(4.0, 0.15)
		return "block"
	var dmg := (2 if air else 1) * (2 if Store.equipped("gear_pulse_gauntlet") else 1)
	var before := hp
	hp = maxi(hp - dmg, 0)
	hp_changed.emit(hp)
	kick_result.emit(by.global_position + Vector2(by.facing * 70.0, -90.0), dmg)
	_flash = 1.0
	_camera_shake(10.0 if air else 7.0, 0.25)
	Audio.sfx(&"explosion", global_position, -4.0)
	Audio.sfx(&"land_hard", global_position, 0.0)
	var hit_at := to_local(by.global_position + Vector2(by.facing * 60.0, -60.0))
	for i in 14:
		_sparks.append([hit_at, Vector2(randf_range(-200, 200) + by.facing * 150.0, -randf_range(60, 320)), 0.0, randf_range(0.3, 0.7)])
	if hp <= 0:
		_defeat()
		return "hit"
	# Crossing a third: it staggers, then comes back faster.
	var third := float(max_hp) / 3.0
	var new_phase := 2 if hp <= third else (1 if hp <= third * 2.0 else 0)
	if new_phase > _phase and before > hp:
		_phase = new_phase
		_combo.clear()
		_go(Mode.STAGGER)
		Audio.sfx(&"drone_down", global_position, 0.0)
	return "hit"


func _defeat() -> void:
	# It's over: nothing it left behind can still hurt him.
	if _player != null and _player.health != null:
		_player.health.grant_invulnerability(3.0)
	for w in get_tree().get_nodes_in_group(&"shockwaves"):
		w.queue_free()
	_dying = 0.0
	passive = true
	active = false
	remove_from_group(PulseAbility.TARGET_GROUP)
	Audio.sfx(&"explosion", global_position, 2.0)
	Audio.sfx(&"drone_down", global_position, 0.0)
	_camera_shake(18.0, 0.8)
	for i in 30:
		_sparks.append([_hull_point(Vector2(randf_range(-80, 90), randf_range(-100, -10))),
			Vector2(randf_range(-260, 260), -randf_range(80, 380)), 0.0, randf_range(0.4, 0.9)])
	defeated.emit()
	fight_won.emit()


func _draw() -> void:
	super()
	if _dying >= 0.0:
		return
	# Open vents: a hot core showing through the hull.
	if _open_mark > 0.01:
		var c := _hull_point(Vector2(0, -64))
		var pulse := 0.75 + 0.25 * sin(_time * 14.0)
		draw_circle(c, 34.0 * _open_mark, Color(1.0, 0.55, 0.2, 0.22 * _open_mark * pulse))
		draw_circle(c, 16.0 * _open_mark, Color(1.0, 0.8, 0.45, 0.8 * _open_mark * pulse))
	if _flash > 0.0:
		draw_circle(_hull_point(Vector2(0, -64)), 70.0, Color(1, 1, 1, 0.25 * _flash))
	# Laser: a red sight line while charging, then the beam.
	if mode == Mode.TELL and attack.begins_with("beam"):
		var y := _ground_y - (72.0 if attack == "beam_high" else 20.0)
		_beam_line(y, 0.25 + 0.5 * clampf(_mt / _tell_time(), 0.0, 1.0), 1.5)
	elif mode == Mode.BEAM:
		var k := 1.0 - clampf(_mt / BEAM_TIME, 0.0, 1.0)
		_beam_line(_beam_y, 1.0, 10.0 * (0.4 + 0.6 * k))


func _beam_line(world_y: float, alpha: float, width: float) -> void:
	var from := Vector2(global_position.x + facing * 90.0, world_y)
	var to := Vector2((max_x if facing > 0 else min_x), world_y)
	var a := to_local(from)
	var b := to_local(to)
	draw_line(a, b, Color(1.0, 0.2, 0.15, 0.35 * alpha), width * 2.6)
	draw_line(a, b, Color(1.0, 0.55, 0.45, alpha), width)
