class_name Mechatron
extends Node2D
## SENTINEL mechatron: a two-legged walker with a human pilot in the cockpit.
## It patrols a roof on reverse-jointed legs whose feet really plant (each
## footfall kicks up dust and shakes the camera when it is close). When Kael
## comes within range on its level it rears up (the warning: vents flare,
## the searchlight snaps onto him) and slams the hull down, sending a
## shockwave along the roof both ways: jump it. A foot coming down on him
## hurts. The pulse only sparks off its armour.
##
## Origin = ground under the hull (feet level). Drawn in code, in the game's
## silhouette language: near-black body, a cool rim light, red for threat.

enum State { WALK, WINDUP, SLAM, RECOVER }

const WORLD_MASK := 1
const HIP := 150.0          ## Hip height above the ground.
const THIGH := 92.0
const SHIN := 104.0
const STRIDE := 120.0
const SWING_TIME := 0.42

## Patrol span either side of the start point (x only).
@export var patrol_half: float = 220.0
@export var walk_speed: float = 62.0
@export var trigger_range: float = 560.0
@export var windup_time: float = 0.75
@export var recover_time: float = 1.1
@export var cooldown: float = 1.4
@export var wave_speed: float = 520.0
@export var wave_range: float = 680.0
@export var body_color: Color = Color(0.025, 0.028, 0.036)
@export var rim_color: Color = Color(0.55, 0.85, 1.0, 0.75)
@export var haze_color: Color = Color(0.5, 0.6, 0.7)
## Decorative (backgrounds, film): walks, never attacks.
@export var passive: bool = false

var state: State = State.WALK
var facing: int = -1

var _home_x: float
var _dir: float = -1.0
var _t: float = 0.0
var _time: float = 0.0
var _cool: float = 0.0
var _hip_y: float = HIP
var _lean: float = 0.0
var _dip: float = 0.0
var _glow: float = 0.0       ## Vents / lamp heat, 0..1.
var _deflect: float = 0.0
var _player: PlayerController
var _beam_target: Vector2 = Vector2.ZERO
## Feet in local space (x along the ground, y <= 0 while lifted).
var _feet: Array[Vector2] = [Vector2(-22, 0), Vector2(26, 0)]
var _swing: Array[float] = [-1.0, -1.0]   ## Swing progress per foot, -1 = planted.
var _swing_from: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _swing_to: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _dust: Array = []        ## [pos, vel, life, max, size]
var _smoke: Array = []
var _smoke_t: float = 0.0


func _ready() -> void:
	_home_x = position.x
	add_to_group(PulseAbility.TARGET_GROUP)
	add_to_group(&"mechs")
	facing = int(_dir)
	scale = Vector2.ONE * 0.84


func _physics_process(delta: float) -> void:
	_time += delta
	_t += delta
	_cool = maxf(_cool - delta, 0.0)
	_deflect = maxf(_deflect - delta * 2.5, 0.0)
	_dip = move_toward(_dip, 0.0, delta * 40.0)
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as PlayerController
	match state:
		State.WALK: _walk(delta)
		State.WINDUP: _windup(delta)
		State.SLAM: _slam(delta)
		State.RECOVER: _recover(delta)
	_step_feet(delta)
	_update_fx(delta)
	if OnScreen.check(self, 500.0):
		queue_redraw()


# --------------------------------------------------------------------------
# Behaviour

func _walk(delta: float) -> void:
	_hip_y = lerpf(_hip_y, HIP, 1.0 - exp(-4.0 * delta))
	_lean = lerpf(_lean, 0.0, 1.0 - exp(-4.0 * delta))
	_glow = move_toward(_glow, 0.15, delta)
	var x := position.x + _dir * walk_speed * delta
	if absf(x - _home_x) > patrol_half:
		_dir = -_dir
		x = clampf(x, _home_x - patrol_half, _home_x + patrol_half)
	# Only move the body while at least one foot is down; it lurches with the
	# gait instead of gliding.
	var planted := int(_swing[0] < 0.0) + int(_swing[1] < 0.0)
	var dx := x - position.x
	position.x += dx * (1.0 if planted == 2 else 0.55)
	_shift_feet(-(dx * (1.0 if planted == 2 else 0.55)))
	facing = int(signf(_dir))
	_beam_target = Vector2(facing * 230.0, 0.0)
	if not passive and _cool <= 0.0 and _sees_player():
		_enter(State.WINDUP)
		facing = 1 if _player.global_position.x > global_position.x else -1
		Audio.sfx(&"lock_on", global_position, -2.0)


func _windup(delta: float) -> void:
	var k := clampf(_t / windup_time, 0.0, 1.0)
	_hip_y = lerpf(HIP, HIP + 22.0, ease(k, 0.5))
	_lean = lerpf(0.0, -0.12, ease(k, 0.5))
	_glow = k
	if _player != null:
		_beam_target = to_local(_player.global_position)
	if _t >= windup_time:
		_enter(State.SLAM)


func _slam(_delta: float) -> void:
	var k := clampf(_t / 0.12, 0.0, 1.0)
	_hip_y = lerpf(HIP + 22.0, HIP - 26.0, ease(k, 2.4))
	_lean = lerpf(-0.12, 0.08, k)
	if _t >= 0.12:
		_impact()
		_enter(State.RECOVER)


func _recover(delta: float) -> void:
	_hip_y = lerpf(_hip_y, HIP, 1.0 - exp(-3.0 * delta))
	_lean = lerpf(_lean, 0.0, 1.0 - exp(-3.0 * delta))
	_glow = move_toward(_glow, 0.15, delta * 0.8)
	if _t >= recover_time:
		_cool = cooldown
		_enter(State.WALK)


func _enter(s: State) -> void:
	state = s
	_t = 0.0


func _sees_player() -> bool:
	if _player == null or not _player.input_enabled:
		return false
	var d := _player.global_position - global_position
	return absf(d.x) < trigger_range and absf(d.y) < 50.0


func _impact() -> void:
	_dip = 10.0
	Audio.sfx(&"explosion", global_position, -6.0)
	Audio.sfx(&"land_hard", global_position, 2.0)
	_camera_shake(14.0, 0.4)
	for f in [-1.0, 1.0]:
		var w := Shockwave.new()
		w.dir = f
		w.speed = wave_speed
		w.max_dist = wave_range
		w.top_level = true
		w.global_position = global_position + Vector2(f * 60.0, 0)
		get_parent().add_child(w)
		for i in 10:
			_dust.append([Vector2(f * randf_range(20, 90), -randf_range(0, 10)), Vector2(f * randf_range(80, 260), -randf_range(30, 140)), 0.0, randf_range(0.6, 1.1), randf_range(10, 22)])


## Level cleared: the pilot stands down.
func stand_down() -> void:
	passive = true
	if state == State.WINDUP:
		_enter(State.RECOVER)


func pulse_hit(_origin: Vector2) -> void:
	# Armour: sparks and a shield ripple, nothing else.
	_deflect = 1.0
	Audio.sfx(&"bolt_pop", global_position, -2.0)


func _camera_shake(amount: float, time: float) -> void:
	var cam := get_viewport().get_camera_2d() as FollowCamera
	if cam == null:
		return
	var d := cam.get_screen_center_position().distance_to(global_position)
	if d < 900.0:
		cam.shake(amount * clampf(1.2 - d / 900.0, 0.2, 1.0), time)


# --------------------------------------------------------------------------
# Gait: feet stay planted in the world while the body moves; when one falls
# too far behind its rest spot, it lifts and swings forward to land ahead.

func _shift_feet(dx: float) -> void:
	for i in 2:
		if _swing[i] < 0.0:
			_feet[i].x += dx
		else:
			_swing_from[i].x += dx
			_swing_to[i].x += dx


func _rest(i: int) -> float:
	return -22.0 if i == 0 else 26.0


func _step_feet(delta: float) -> void:
	for i in 2:
		if _swing[i] >= 0.0:
			_swing[i] += delta / SWING_TIME
			var k := minf(_swing[i], 1.0)
			_feet[i] = _swing_from[i].lerp(_swing_to[i], ease(k, -1.6))
			_feet[i].y = -sin(k * PI) * 34.0
			if _swing[i] >= 1.0:
				_swing[i] = -1.0
				_feet[i].y = 0.0
				_footfall(i)
	if _swing[0] >= 0.0 or _swing[1] >= 0.0 or state == State.SLAM:
		return
	# Pick the foot furthest from its rest spot and step it: ahead of the
	# body while walking, back under it otherwise.
	var walking := state == State.WALK
	var limit := STRIDE * 0.5 if walking else 16.0
	var worst := -1
	var worst_d := limit
	for i in 2:
		var d := absf(_rest(i) - _feet[i].x)
		if d > worst_d:
			worst = i
			worst_d = d
	if worst >= 0:
		_swing[worst] = 0.0
		_swing_from[worst] = _feet[worst]
		var ahead := _dir * STRIDE * 0.45 if walking else 0.0
		_swing_to[worst] = Vector2(_rest(worst) + ahead, 0.0)


func _footfall(i: int) -> void:
	_dip = maxf(_dip, 5.0)
	var p := _feet[i]
	for k in 5:
		_dust.append([p + Vector2(randf_range(-20, 20), -2), Vector2(randf_range(-90, 90), -randf_range(10, 60)), 0.0, randf_range(0.4, 0.8), randf_range(6, 14)])
	if OnScreen.check(self, 200.0):
		Audio.sfx(&"land_hard", to_global(p), -8.0, 0.1)
		_camera_shake(3.0, 0.12)
	# A foot coming down on him.
	if not passive and _player != null:
		var pp := to_local(_player.global_position)
		if absf(pp.x - p.x) < 34.0 and pp.y > -60.0 and pp.y < 8.0:
			_player.take_hit(to_global(p + Vector2(0, -40)))


func _update_fx(delta: float) -> void:
	for d in _dust:
		d[2] += delta
		d[0] += d[1] * delta
		d[1] *= 1.0 - 2.4 * delta
		d[1].y += 30.0 * delta
	_dust = _dust.filter(func(d: Array) -> bool: return d[2] < d[3])
	_smoke_t += delta
	if _smoke_t > 0.22:
		_smoke_t = 0.0
		var vent := _hull_point(Vector2(-78, -70))
		_smoke.append([vent, Vector2(-facing * randf_range(10, 30), -randf_range(30, 55)), 0.0, randf_range(1.2, 1.8), randf_range(6, 10)])
	for s in _smoke:
		s[2] += delta
		s[0] += s[1] * delta
		s[4] += delta * 10.0
	_smoke = _smoke.filter(func(s: Array) -> bool: return s[2] < s[3])


# --------------------------------------------------------------------------
# Drawing

func _hull_origin() -> Vector2:
	return Vector2(0, -_hip_y + _dip)


## Hull-space point (facing right, origin at the hip line) to local space.
func _hull_point(v: Vector2) -> Vector2:
	return _hull_origin() + Vector2(v.x * facing, v.y).rotated(_lean * facing)


func _hull_poly(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in pts:
		out.append(_hull_point(v))
	return out


func _draw() -> void:
	var f := float(facing)
	var hip_far := _hull_point(Vector2(-14, 4))
	var hip_near := _hull_point(Vector2(14, 6))
	# Smoke behind everything.
	for s in _smoke:
		var a: float = 1.0 - s[2] / s[3]
		Draw2D.circle(self, s[0], s[4], Color(haze_color, 0.12 * a))
	# Ground shadow.
	_ellipse(Vector2(0, 2), Vector2(120, 7), Color(0, 0, 0, 0.35))
	# Searchlight from the lamp to the ground ahead (or onto Kael).
	var lamp := _hull_point(Vector2(90, -26))
	var tgt := _beam_target if _beam_target != Vector2.ZERO else Vector2(f * 230.0, 0.0)
	var dir := (tgt - lamp).normalized()
	var nrm := Vector2(-dir.y, dir.x)
	var length := clampf(lamp.distance_to(tgt) + 40.0, 160.0, 520.0)
	var spread := lerpf(46.0, 18.0, _glow)
	var far_c := lamp + dir * length
	Draw2D.colored_polygon(self, PackedVector2Array([lamp + nrm * 4.0, lamp - nrm * 4.0, far_c - nrm * spread, far_c + nrm * spread]),
		Color(1.0, 0.22, 0.14, 0.07 + 0.12 * _glow))
	# Far leg (lighter, hazed) behind the hull.
	_leg(hip_far, _feet[0], body_color.lerp(haze_color, 0.18), true)
	_hull()
	_leg(hip_near, _feet[1], body_color, false)
	# Dust in front.
	for d in _dust:
		var a: float = 1.0 - d[2] / d[3]
		Draw2D.circle(self, d[0], d[4] * (0.6 + 0.6 * d[2] / d[3]), Color(haze_color.lightened(0.2), 0.28 * a))
	# Pulse deflect: hex ripple and sparks over the hull.
	if _deflect > 0.0:
		var c := _hull_point(Vector2(0, -46))
		var r := lerpf(70.0, 120.0, 1.0 - _deflect)
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(c + Vector2.from_angle(TAU * i / 6.0 + 0.3) * r)
		Draw2D.polyline(self, pts, Color(0.6, 0.95, 1.0, 0.8 * _deflect), 2.0, true)
		for i in 8:
			var a2 := TAU * i / 8.0 + _time * 3.0
			Draw2D.line(self, c + Vector2.from_angle(a2) * r * 0.7, c + Vector2.from_angle(a2) * r * 0.95, Color(1, 0.95, 0.7, _deflect), 2.0)


func _hull() -> void:
	var b := body_color
	var hull := _hull_poly([Vector2(-82, -8), Vector2(-90, -58), Vector2(-64, -94), Vector2(26, -100), Vector2(70, -82),
		Vector2(96, -46), Vector2(90, -12), Vector2(46, 6), Vector2(-48, 6)])
	Draw2D.colored_polygon(self, hull, b)
	# Rim light along the top edge.
	Draw2D.polyline(self, _hull_poly([Vector2(-90, -58), Vector2(-64, -94), Vector2(26, -100), Vector2(70, -82)]), rim_color, 2.0, true)
	# Armour seams and a lighter upper plate.
	Draw2D.colored_polygon(self, _hull_poly([Vector2(-60, -88), Vector2(22, -94), Vector2(40, -78), Vector2(-56, -72)]), Color(1, 1, 1, 0.035))
	for x in [-50.0, -14.0, 22.0]:
		Draw2D.line(self, _hull_point(Vector2(x, -70)), _hull_point(Vector2(x - 6, 2)), Color(rim_color, 0.12), 1.0)
	# Hazard stripes on the side skirt.
	for i in 6:
		var x0 := -46.0 + i * 12.0
		var col := Color(1.0, 0.78, 0.25, 0.55) if i % 2 == 0 else Color(0, 0, 0, 0.6)
		Draw2D.colored_polygon(self, _hull_poly([Vector2(x0, -22), Vector2(x0 + 12, -22), Vector2(x0 + 6, -12), Vector2(x0 - 6, -12)]), col)
	# Rear vents, glowing with heat (flare on the windup).
	for i in 4:
		var y := -74.0 + i * 11.0
		Draw2D.line(self, _hull_point(Vector2(-84, y)), _hull_point(Vector2(-66, y)), Color(1.0, 0.45 + 0.3 * _glow, 0.15, 0.35 + 0.6 * _glow), 3.0)
	# Cockpit: amber-lit canopy with the pilot inside.
	var canopy := _hull_poly([Vector2(34, -92), Vector2(68, -79), Vector2(88, -48), Vector2(50, -46), Vector2(36, -64)])
	Draw2D.colored_polygon(self, canopy, Color(0.95, 0.6, 0.25, 0.55 + 0.25 * _glow))
	var head := _hull_point(Vector2(56, -66))
	Draw2D.colored_polygon(self, _hull_poly([Vector2(44, -46), Vector2(48, -58), Vector2(66, -58), Vector2(72, -46)]), Color(0.03, 0.02, 0.03))
	Draw2D.circle(self, head, 9.0, Color(0.03, 0.02, 0.03))
	Draw2D.line(self, head + Vector2(facing * 2.0, -2), head + Vector2(facing * 9.0, -2), Color(1.0, 0.3, 0.2, 0.9), 2.5)  # Visor.
	Draw2D.line(self, _hull_point(Vector2(40, -86)), _hull_point(Vector2(64, -76)), Color(1, 1, 1, 0.35), 2.0)  # Glare.
	Draw2D.polyline(self, canopy + PackedVector2Array([canopy[0]]), Color(0, 0, 0, 0.8), 2.0, true)
	# Gun pod under the nose.
	Draw2D.colored_polygon(self, _hull_poly([Vector2(42, 0), Vector2(96, -6), Vector2(100, 8), Vector2(46, 14)]), b)
	Draw2D.line(self, _hull_point(Vector2(96, 0)), _hull_point(Vector2(128, -2)), b, 6.0)
	Draw2D.line(self, _hull_point(Vector2(100, -4)), _hull_point(Vector2(126, -6)), Color(rim_color, 0.4), 1.0)
	# Lamp: the red eye.
	var lamp := _hull_point(Vector2(90, -26))
	Draw2D.circle(self, lamp, 9.0, Color(0.05, 0.02, 0.02))
	Draw2D.circle(self, lamp, 6.0, Color(1.0, 0.18, 0.12, 0.85 + 0.15 * _glow))
	Draw2D.circle(self, lamp, 14.0 + 8.0 * _glow, Color(1.0, 0.2, 0.12, 0.12 + 0.2 * _glow))
	Draw2D.circle(self, lamp, 2.2, Color(1, 0.9, 0.85))
	# Antenna with a blinking tip.
	var a0 := _hull_point(Vector2(-44, -96))
	var a1 := _hull_point(Vector2(-58, -146)) + Vector2(sin(_time * 3.0) * 2.0, 0)
	Draw2D.line(self, a0, a1, b, 2.0, true)
	if fmod(_time, 1.2) < 0.2:
		Draw2D.circle(self, a1, 7.0, Color(1, 0.25, 0.2, 0.3))
		Draw2D.circle(self, a1, 2.5, Color(1, 0.5, 0.4))


## Reverse-jointed leg: hip, knee pointing back, ankle, a clawed foot.
func _leg(hip: Vector2, foot_l: Vector2, col: Color, far: bool) -> void:
	var ankle := foot_l + Vector2(0, -16)
	var d := ankle - hip
	# Out of reach (mid-lurch): the leg straightens and the foot follows.
	if d.length() > THIGH + SHIN - 1.0:
		ankle = hip + d.normalized() * (THIGH + SHIN - 1.0)
		foot_l = ankle + Vector2(0, 16)
		d = ankle - hip
	var dist := clampf(d.length(), 10.0, THIGH + SHIN - 1.0)
	var a := acos(clampf((THIGH * THIGH + dist * dist - SHIN * SHIN) / (2.0 * THIGH * dist), -1.0, 1.0))
	# Bend so the knee sits behind the leg (away from the facing).
	var base := d.angle()
	var sgn := 1.0 if facing > 0 else -1.0
	var knee := hip + Vector2.from_angle(base + a * sgn) * THIGH
	if (knee.x - hip.x) * facing > 0.0:
		knee = hip + Vector2.from_angle(base - a * sgn) * THIGH
	var rim := Color(rim_color, rim_color.a * (0.35 if far else 1.0))
	# Thigh: an armoured wedge.
	var tn := (knee - hip).normalized()
	var tp := Vector2(-tn.y, tn.x)
	Draw2D.colored_polygon(self, PackedVector2Array([hip + tp * 16.0, knee + tp * 9.0, knee - tp * 9.0, hip - tp * 14.0]), col)
	# Shin: slimmer, with a piston alongside.
	var sn := (ankle - knee).normalized()
	var sp := Vector2(-sn.y, sn.x)
	Draw2D.colored_polygon(self, PackedVector2Array([knee + sp * 9.0, ankle + sp * 6.0, ankle - sp * 6.0, knee - sp * 9.0]), col)
	var p0 := hip.lerp(knee, 0.45) + tp * 14.0
	var p1 := knee.lerp(ankle, 0.55) + sp * 10.0
	Draw2D.line(self, p0, p1, col.lightened(0.08), 4.0, true)
	Draw2D.line(self, p0, p0.lerp(p1, 0.55), Color(rim, rim.a * 0.6), 1.0, true)
	# Joints.
	Draw2D.circle(self, hip, 15.0, col)
	Draw2D.circle(self, knee, 11.0, col)
	Draw2D.arc(self, knee, 11.0, -PI * 0.9, -PI * 0.1, 10, rim, 1.5, true)
	Draw2D.circle(self, ankle, 7.0, col)
	# Foot: a flat pad, three toes forward and a spur back.
	var g := foot_l
	var fwd := float(facing)
	Draw2D.colored_polygon(self, PackedVector2Array([ankle + Vector2(-fwd * 10, 0), ankle + Vector2(fwd * 12, 0),
		g + Vector2(fwd * 34, 0), g + Vector2(-fwd * 26, 0)]), col)
	for k in 3:
		var tx := g + Vector2(fwd * (20.0 + k * 7.0), 0)
		Draw2D.line(self, tx + Vector2(0, -4), tx + Vector2(fwd * 8.0, 1), col, 3.0, true)
	Draw2D.line(self, g + Vector2(-fwd * 24, -2), g + Vector2(-fwd * 36, 1), col, 3.0, true)
	if not far:
		Draw2D.line(self, hip + tp * 16.0, knee + tp * 9.0, rim, 1.5, true)


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var t := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(t) * r.x, sin(t) * r.y))
	Draw2D.colored_polygon(self, pts, col)


## Ground shockwave from a slam: runs along the roof until it runs out of
## floor or range. Only hurts if Kael is on the ground when it passes.
class Shockwave extends Node2D:
	var dir: float = 1.0
	var speed: float = 520.0
	var max_dist: float = 680.0
	var _d: float = 0.0
	var _dead: float = -1.0
	var _hit: bool = false
	var _trail: Array = []

	func _ready() -> void:
		add_to_group(&"shockwaves")
		z_index = 2

	## Where the wave front is now (global).
	func front() -> Vector2:
		return global_position + Vector2(dir * _d, 0)

	func alive() -> bool:
		return _dead < 0.0

	func _physics_process(delta: float) -> void:
		if _dead >= 0.0:
			_dead += delta
			if _dead > 0.35:
				queue_free()
			queue_redraw()
			return
		_d += speed * delta
		var fp := front()
		# Out of floor (roof edge) or range: dissipate.
		var q := PhysicsRayQueryParameters2D.create(fp + Vector2(0, -6), fp + Vector2(0, 14), Mechatron.WORLD_MASK)
		if get_world_2d().direct_space_state.intersect_ray(q).is_empty() or _d > max_dist:
			_dead = 0.0
		if randf() < 0.6:
			_trail.append([Vector2(dir * _d, 0), 0.0])
		for t in _trail:
			t[1] += delta
		_trail = _trail.filter(func(t: Array) -> bool: return t[1] < 0.45)
		var pl := get_tree().get_first_node_in_group(&"player") as PlayerController
		if pl != null and not _hit:
			var p := pl.global_position
			if absf(p.x - fp.x) < 24.0 and p.y > fp.y - 26.0 and p.y < fp.y + 10.0:
				if pl.take_hit(fp + Vector2(-dir * 30.0, 10.0)):
					_hit = true
		queue_redraw()

	func _draw() -> void:
		var k := 1.0 - clampf(_d / max_dist, 0.0, 1.0)
		var a := k * (1.0 - clampf(_dead / 0.35, 0.0, 1.0) if _dead >= 0.0 else 1.0)
		# Dust wall left behind.
		for t in _trail:
			var age: float = t[1] / 0.45
			Draw2D.circle(self, t[0] + Vector2(0, -10 - age * 16.0), 10.0 + age * 12.0, Color(0.75, 0.7, 0.65, 0.22 * (1.0 - age) * a))
		# Cracks along the ground.
		Draw2D.line(self, Vector2(0, 0), Vector2(dir * _d, 0), Color(1.0, 0.55, 0.3, 0.25 * a), 2.0)
		# The front: a bright crescent of air and grit.
		var fx := dir * _d
		var pts := PackedVector2Array()
		for i in 9:
			var u := float(i) / 8.0
			pts.append(Vector2(fx + dir * sin(u * PI) * 10.0, -u * 34.0))
		Draw2D.polyline(self, pts, Color(1.0, 0.85, 0.6, 0.9 * a), 3.0, true)
		Draw2D.polyline(self, pts, Color(1.0, 0.5, 0.25, 0.3 * a), 9.0, true)
		for i in 4:
			var c := Vector2(fx - dir * (i * 6.0 + 4.0), -6.0 - fmod(_d * 0.13 + i * 7.0, 24.0))
			Draw2D.rect(self, Rect2(c, Vector2(3, 3)), Color(0.9, 0.85, 0.8, 0.7 * a))
