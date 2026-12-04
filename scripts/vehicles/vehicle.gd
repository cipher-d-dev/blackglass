class_name Vehicle
extends CharacterBody2D
## A car or motorbike Kael can take. Parked until he runs into it; then he
## is inside (hidden, carried) and it drives itself to the right:
##   swipe up / jump  = hop (the suspension kicks the whole car up)
##   swipe down/slide = boost (exhaust flame, more speed for a moment)
## Past `exit_x` he bails out mid-drive and the empty car rolls on.
##
## Physics is a plain body on two wheel circles (rotation-free); the look is
## all drawn: each wheel follows the ground on its own spring, the body tilts
## between them and bounces on landings, wheels spin by distance travelled,
## the rear tyre throws dust, the exhaust smokes, hard landings spark.

enum Kind { CAR, BIKE }
enum Mode { PARKED, DRIVING, ABANDONED }

const WORLD_MASK := 1
const GRAVITY := 1700.0

@export var kind: Kind = Kind.CAR
@export var cruise_speed: float = 700.0
@export var boost_speed: float = 960.0
@export var accel: float = 700.0
@export var hop_velocity: float = 640.0
## Kael bails out once the vehicle passes this x (INF = never).
@export var exit_x: float = INF
## How hard he is thrown out at exit_x (x is a share of the car's speed).
@export var bail_launch: Vector2 = Vector2(0.75, -980.0)
@export var body_color: Color = Color(0.03, 0.032, 0.042)
@export var rim_color: Color = Color(0.55, 0.88, 1.0, 0.8)
@export var paint_color: Color = Color(0.85, 0.2, 0.16)
@export var haze_color: Color = Color(0.6, 0.6, 0.65)
## Bike: where the seated model sits relative to the player origin.
@export var rider_offset: Vector2 = Vector2(-30, 8)
## Car: where the driver's hips sit relative to the player origin.
@export var driver_offset: Vector2 = Vector2(-12, 3)

var mode: Mode = Mode.PARKED
var _player: PlayerController
var _boost: float = 0.0
var _boost_cool: float = 0.0
var _spin: float = 0.0
var _tilt: float = 0.0
var _bob: float = 0.0
var _bob_v: float = 0.0
var _wheel_y: Array[float] = [0.0, 0.0]
var _air_time: float = 0.0
var _hopped: bool = false
var _wrecked: bool = false
var _stuck: float = 0.0
var _time: float = 0.0
var _parts: Array = []      ## [pos, vel, life, max, size, kind] kind: 0 dust 1 smoke 2 spark 3 flame
var _engine: AudioStreamPlayer2D
var _door: Area2D
## Where the car body is drawn: a front layer above the driver, so he shows
## only through the glass. The bike draws on the vehicle itself.
var _front: Node2D
var _cv: CanvasItem = self
var _start: Vector2


## How the model animator poses him: [clip, hold (-1 loops), centre the
## hips, hips offset, tilt]. Car: the Mixamo Driving clip, seen through
## the glass (the car draws over him). Bike: the sitting pose on the seat.
func rider_clip() -> Array:
	if kind == Kind.BIKE:
		return ["sit_pose", -1.0, true, _seat(rider_offset), _tilt]
	return ["drive", -1.0, true, _seat(driver_offset), _tilt, 0.8]


## The rider's offset (tuned at rest, relative to the player, who rides at
## origin + (0, -8)) carried with the drawn body as it rises and tilts.
func _seat(offset: Vector2) -> Vector2:
	var player_at := Vector2(0, -8)
	var local := offset + player_at - Vector2(0, -_radius())
	return _body_origin() + local.rotated(_tilt) - player_at


func _wheelbase() -> float:
	return 126.0 if kind == Kind.CAR else 88.0


func _radius() -> float:
	return 17.0 if kind == Kind.CAR else 16.0


func _ready() -> void:
	_start = global_position
	if kind == Kind.CAR:
		# The body draws over the driver; he shows through the glass.
		_front = Node2D.new()
		_front.z_index = 2
		_front.draw.connect(func() -> void:
			_cv = _front
			_draw_car()
			_cv = self)
		add_child(_front)
	collision_layer = 0
	collision_mask = WORLD_MASK
	floor_snap_length = 26.0
	floor_max_angle = deg_to_rad(52.0)
	floor_constant_speed = true
	var r := _radius()
	for sx in [-0.5, 0.5]:
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = r
		cs.shape = c
		cs.position = Vector2(sx * _wheelbase(), -r)
		add_child(cs)
	_door = Area2D.new()
	_door.collision_layer = 0
	_door.collision_mask = 2
	var ds := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(_wheelbase() + 60.0, 70.0)
	ds.shape = rect
	ds.position = Vector2(0, -40)
	_door.add_child(ds)
	add_child(_door)
	_door.body_entered.connect(_on_door)
	_engine = AudioStreamPlayer2D.new()
	var st := load("res://assets/audio/sfx/engine_loop.ogg") as AudioStreamOggVorbis
	if st != null:
		st = st.duplicate() as AudioStreamOggVorbis
		st.loop = true
		_engine.stream = st
	_engine.bus = &"SFX"
	_engine.volume_db = -14.0
	_engine.max_distance = 1600.0
	add_child(_engine)
	add_to_group(&"vehicles")


func _on_door(body: Node2D) -> void:
	if mode != Mode.PARKED or not body is PlayerController:
		return
	var p := body as PlayerController
	if p.state == PlayerController.State.GLIDE or p.state == PlayerController.State.VEHICLE or not p.input_enabled:
		return
	_take(p)


func _take(p: PlayerController) -> void:
	_player = p
	mode = Mode.DRIVING
	p.enter_vehicle(self)
	p.visible = true
	if not p.respawned.is_connected(_on_player_respawned):
		p.respawned.connect(_on_player_respawned)
	Audio.sfx(&"land", global_position, 2.0)  # Door slam.
	Audio.sfx(&"whoosh", global_position, -6.0)
	_engine.play()
	_bob_v = 120.0
	velocity.x = maxf(velocity.x, 220.0)


## He went back to a checkpoint while driving: the car comes with him.
func _on_player_respawned() -> void:
	if mode != Mode.DRIVING or _player == null:
		return
	if _player.global_position.x < _start.x - 40.0:
		# Sent back before the car: it waits where it was parked.
		_player = null
		mode = Mode.PARKED
		global_position = _start
		velocity = Vector2.ZERO
		_engine.stop()
		reset_physics_interpolation()
		return
	global_position = _player.global_position
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	_player.enter_vehicle(self)
	_player.visible = true


func _physics_process(delta: float) -> void:
	_time += delta
	_boost = maxf(_boost - delta, 0.0)
	_boost_cool = maxf(_boost_cool - delta, 0.0)
	var on_floor := is_on_floor()
	if not on_floor:
		velocity.y += GRAVITY * delta
		_air_time += delta
	match mode:
		Mode.PARKED:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		Mode.DRIVING:
			_drive(delta, on_floor)
		Mode.ABANDONED:
			velocity.x = move_toward(velocity.x, 0.0, 90.0 * delta)
			_engine.pitch_scale = maxf(_engine.pitch_scale - delta * 0.6, 0.3)
			_engine.volume_db = move_toward(_engine.volume_db, -40.0, delta * 20.0)
	var vy_before := velocity.y
	var vx_before := velocity.x
	move_and_slide()
	if mode == Mode.ABANDONED and not _wrecked and is_on_wall() and vx_before > 200.0:
		_crash(vx_before)
	if is_on_floor() and _air_time > 0.12:
		_landed(vy_before)
	if is_on_floor():
		_air_time = 0.0
		if velocity.y >= 0.0:
			_hopped = false
	if mode == Mode.DRIVING and _player != null:
		_player.global_position = global_position + Vector2(0, -8)
		_player.velocity = velocity
		if global_position.x > exit_x:
			_bail()
	_suspension(delta)
	_effects(delta)
	queue_redraw()
	if _front != null:
		_front.queue_redraw()


func _drive(delta: float, on_floor: bool) -> void:
	if _player.state != PlayerController.State.VEHICLE:
		return
	var target := boost_speed if _boost > 0.0 else cruise_speed
	velocity.x = move_toward(velocity.x, target, accel * delta * (1.6 if _boost > 0.0 else 1.0))
	if _player.input_enabled:
		# A little coyote time: a hop pressed just after the ramp lip counts.
		if Input.is_action_just_pressed(&"jump") and (on_floor or (_air_time < 0.14 and not _hopped)):
			_hopped = true
			velocity.y = minf(velocity.y, 0.0) - hop_velocity
			_bob_v = -260.0
			Audio.sfx(&"jump", global_position, -2.0)
		if Input.is_action_just_pressed(&"slide") and _boost_cool <= 0.0:
			_boost = 1.3
			_boost_cool = 2.6
			Audio.sfx(&"whoosh", global_position, 0.0)
	_engine.pitch_scale = clampf(0.55 + absf(velocity.x) / 900.0 + (0.15 if _boost > 0.0 else 0.0), 0.5, 1.8)
	# Nosed into a wall: back to the checkpoint rather than idling there.
	if is_on_wall() and absf(velocity.x) < 40.0:
		_stuck += delta
		if _stuck > 1.0:
			_stuck = 0.0
			var lvl := get_tree().current_scene as Level
			if lvl != null:
				lvl.respawn_player()
	else:
		_stuck = 0.0


func _bail() -> void:
	mode = Mode.ABANDONED
	var p := _player
	_player = null
	p.exit_vehicle(Vector2(velocity.x * bail_launch.x, bail_launch.y))
	p.global_position = global_position + Vector2(0, -70)
	Audio.sfx(&"jump", global_position)


## Driverless into something solid: crumple, sparks, a hiss of smoke, and
## the hazard lights left blinking.
func _crash(speed: float) -> void:
	_wrecked = true
	velocity = Vector2(-speed * 0.12, -160.0)
	_bob_v = -320.0
	_engine.stop()
	Audio.sfx(&"land_hard", global_position, 4.0)
	Audio.sfx(&"glass", global_position, -3.0)
	var nose := _body_point(Vector2(100, -24))
	for i in 26:
		_parts.append([nose, Vector2(randf_range(-320, 60), -randf_range(60, 380)), 0.0, randf_range(0.3, 0.7), 2.0, 2])
	var cam := get_viewport().get_camera_2d() as FollowCamera
	if cam != null:
		cam.shake(10.0, 0.4)


func _landed(vy: float) -> void:
	var hard := clampf(vy / 900.0, 0.0, 1.0)
	_bob_v += 200.0 + 260.0 * hard
	Audio.sfx(&"land_hard" if hard > 0.4 else &"land", global_position, -4.0 + 4.0 * hard)
	if hard > 0.35:
		for i in int(8 + 12 * hard):
			var at := Vector2(randf_range(-0.5, 0.5) * _wheelbase(), 0)
			_parts.append([at, Vector2(randf_range(-200, 200) - velocity.x * 0.2, -randf_range(80, 320)), 0.0, randf_range(0.25, 0.5), 2.0, 2])
		var cam := get_viewport().get_camera_2d() as FollowCamera
		if cam != null and mode == Mode.DRIVING:
			cam.shake(6.0 * hard, 0.25)


## Each wheel finds the ground under it and springs toward it; the body tilts
## between the two and bobs on its own spring.
func _suspension(delta: float) -> void:
	var space := get_world_2d().direct_space_state
	var r := _radius()
	# Travel scales with the wheelbase: on a ramp the long car's wheels sit
	# much further apart in height than the bike's, and the probe must start
	# above a ramp surface that is higher than the body's origin.
	var travel := _wheelbase() * 0.36
	for i in 2:
		var x := (-0.5 if i == 0 else 0.5) * _wheelbase()
		var from := global_position + Vector2(x, -r - travel - 10.0)
		var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, r + travel * 2.0 + 30.0), WORLD_MASK)
		var hit := space.intersect_ray(q)
		var want := 14.0  # Hanging droop in the air.
		if not hit.is_empty():
			want = clampf(hit.position.y - global_position.y, -travel, travel)
		_wheel_y[i] = lerpf(_wheel_y[i], want, 1.0 - exp(-18.0 * delta))
	var lean := atan2(_wheel_y[1] - _wheel_y[0], _wheelbase())
	_tilt = lerpf(_tilt, lean + (-0.05 if _boost > 0.0 else 0.0), 1.0 - exp(-10.0 * delta))
	# Body spring.
	_bob_v += (-_bob * 160.0 - _bob_v * 11.0) * delta
	_bob += _bob_v * delta
	_spin += velocity.x * delta / r


func _effects(delta: float) -> void:
	var rear := Vector2(-0.5 * _wheelbase(), _wheel_y[0])
	var spd := absf(velocity.x)
	if is_on_floor() and spd > 120.0 and randf() < clampf(spd / 700.0, 0.2, 1.0):
		_parts.append([rear + Vector2(-8, -2), Vector2(-randf_range(40, 140) - spd * 0.15, -randf_range(20, 90)), 0.0, randf_range(0.5, 0.9), randf_range(6, 12), 0])
	if _wrecked and randf() < 0.5:
		var bonnet := _body_point(Vector2(randf_range(50, 95), -40))
		_parts.append([bonnet, Vector2(randf_range(-30, 10), -randf_range(40, 90)), 0.0, randf_range(1.0, 1.8), randf_range(6, 11), 1])
	if mode == Mode.DRIVING and randf() < 0.25:
		var pipe := _body_point(Vector2(-100 if kind == Kind.CAR else -44, -16))
		_parts.append([pipe, Vector2(-randf_range(40, 80), -randf_range(10, 30)), 0.0, randf_range(0.6, 1.0), randf_range(4, 7), 1])
	if _boost > 0.0:
		var pipe2 := _body_point(Vector2(-104 if kind == Kind.CAR else -48, -16))
		for i in 2:
			_parts.append([pipe2, Vector2(-randf_range(260, 420), randf_range(-30, 30)), 0.0, randf_range(0.08, 0.16), randf_range(4, 8), 3])
	for p in _parts:
		p[2] += delta
		p[0] += p[1] * delta
		if p[5] == 2:
			p[1].y += 900.0 * delta
		else:
			p[1] *= 1.0 - 1.6 * delta
	_parts = _parts.filter(func(p: Array) -> bool: return p[2] < p[3])


# --------------------------------------------------------------------------
# Drawing (local space; the body is drawn facing right)

func _body_origin() -> Vector2:
	return Vector2(0, (_wheel_y[0] + _wheel_y[1]) * 0.5 - _radius() + _bob * 0.15)


func _body_point(v: Vector2) -> Vector2:
	return _body_origin() + v.rotated(_tilt)


func _poly(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in pts:
		out.append(_body_point(v))
	return out


func _draw() -> void:
	# Smoke and dust behind the vehicle.
	for p in _parts:
		if p[5] == 0 or p[5] == 1:
			var a: float = 1.0 - p[2] / p[3]
			var col := haze_color.lightened(0.15) if p[5] == 0 else haze_color
			Draw2D.circle(self, p[0], p[4] * (0.7 + p[2] / p[3]), Color(col, (0.26 if p[5] == 0 else 0.16) * a))
	# Shadow.
	var sw := _wheelbase() * 0.62
	_ellipse(Vector2(0, maxf(_wheel_y[0], _wheel_y[1]) + 1.0), Vector2(sw, 5.0), Color(0, 0, 0, 0.35))
	if kind == Kind.BIKE:
		_cv = self
		_draw_bike()
	# Sparks and boost flame on top.
	for p in _parts:
		var a: float = 1.0 - p[2] / p[3]
		if p[5] == 2:
			Draw2D.line(self, p[0], p[0] - (p[1] as Vector2).normalized() * 7.0, Color(1.0, 0.85, 0.5, a), 2.0)
		elif p[5] == 3:
			Draw2D.circle(self, p[0], p[4] * a, Color(0.55, 0.85, 1.0, 0.85 * a))
			Draw2D.circle(self, p[0], p[4] * a * 0.5, Color(1, 1, 1, a))


func _draw_car() -> void:
	var b := body_color
	# Shell with the greenhouse cut out: lower body, roof, A/C pillars.
	var shell := _poly([Vector2(-104, -10), Vector2(-104, -34), Vector2(-94, -42), Vector2(-62, -44), Vector2(-46, -45),
		Vector2(34, -45), Vector2(42, -46), Vector2(92, -40), Vector2(104, -28), Vector2(104, -10), Vector2(80, -8),
		Vector2(44, -8), Vector2(38, 0), Vector2(-38, 0), Vector2(-44, -8), Vector2(-80, -8)])  # Rocker sill hides his feet.
	var roof := _poly([Vector2(-40, -66), Vector2(14, -68), Vector2(10, -63), Vector2(-36, -61)])
	var c_pillar := _poly([Vector2(-62, -44), Vector2(-40, -66), Vector2(-36, -61), Vector2(-46, -45)])
	var a_pillar := _poly([Vector2(14, -68), Vector2(42, -46), Vector2(34, -45), Vector2(10, -63)])
	# Headlight beam forward and down.
	var hl := _body_point(Vector2(100, -32))
	var dir := Vector2(1, 0.12).rotated(_tilt)
	var n := Vector2(-dir.y, dir.x)
	Draw2D.colored_polygon(_cv, PackedVector2Array([hl + n * 3.0, hl - n * 3.0, hl + dir * 300.0 - n * 46.0, hl + dir * 300.0 + n * 30.0]),
		Color(1.0, 0.95, 0.8, 0.08))
	Draw2D.colored_polygon(_cv, shell, b)
	Draw2D.colored_polygon(_cv, roof, b)
	Draw2D.colored_polygon(_cv, c_pillar, b)
	Draw2D.colored_polygon(_cv, a_pillar, b)
	# Paint stripe along the flank: the one colour on the car.
	Draw2D.colored_polygon(_cv, _poly([Vector2(-100, -30), Vector2(100, -30), Vector2(100, -25), Vector2(-100, -25)]), Color(paint_color, 0.85))
	# Greenhouse: tinted glass with Kael at the wheel.
	var glass := _poly([Vector2(-36, -61), Vector2(10, -63), Vector2(34, -45), Vector2(-46, -45)])
	Draw2D.colored_polygon(_cv, glass, Color(0.5, 0.72, 0.85, 0.3))  # Kael (the real model) shows through.
	Draw2D.line(_cv, _body_point(Vector2(-6, -63)), _body_point(Vector2(-8, -45)), b, 3.0)  # B-pillar.
	Draw2D.line(_cv, _body_point(Vector2(-30, -59)), _body_point(Vector2(0, -61)), Color(1, 1, 1, 0.3), 2.0)  # Glare.
	# Rim light on the roofline, door seams, handle, mirror.
	Draw2D.polyline(_cv, _poly([Vector2(-94, -42), Vector2(-62, -44), Vector2(-40, -66), Vector2(14, -68), Vector2(42, -46), Vector2(92, -40)]), rim_color, 2.0, true)
	Draw2D.line(_cv, _body_point(Vector2(-8, -44)), _body_point(Vector2(-10, -10)), Color(rim_color, 0.15), 1.0)
	Draw2D.line(_cv, _body_point(Vector2(34, -44)), _body_point(Vector2(36, -12)), Color(rim_color, 0.15), 1.0)
	Draw2D.line(_cv, _body_point(Vector2(-2, -36)), _body_point(Vector2(8, -36)), Color(rim_color, 0.5), 2.0)
	Draw2D.colored_polygon(_cv, _poly([Vector2(36, -48), Vector2(46, -50), Vector2(46, -44), Vector2(38, -44)]), b)
	# Lights.
	Draw2D.circle(_cv, hl, 4.5, Color(1.0, 0.96, 0.85))
	Draw2D.circle(_cv, hl, 10.0, Color(1.0, 0.95, 0.8, 0.18))
	var tl := _body_point(Vector2(-102, -32))
	Draw2D.rect(_cv, Rect2(tl - Vector2(2, 4), Vector2(5, 8)), Color(1.0, 0.18, 0.12))
	Draw2D.circle(_cv, tl, 9.0, Color(1.0, 0.2, 0.12, 0.15 + (0.25 if _boost > 0.0 else 0.0)))
	if _wrecked and fmod(_time, 0.8) < 0.4:
		for at in [Vector2(-100, -36), Vector2(98, -38)]:
			Draw2D.circle(_cv, _body_point(at), 12.0, Color(1.0, 0.65, 0.1, 0.35))
			Draw2D.circle(_cv, _body_point(at), 4.0, Color(1.0, 0.8, 0.3))
	# Exhaust pipe.
	Draw2D.line(_cv, _body_point(Vector2(-96, -12)), _body_point(Vector2(-106, -13)), Color(0.2, 0.2, 0.22), 4.0)
	# Wheel arches (dark cut-outs) then the wheels.
	for i in 2:
		var wx := (-0.5 if i == 0 else 0.5) * _wheelbase()
		Draw2D.circle(_cv, _body_point(Vector2(wx, -8)), _radius() + 5.0, Color(0, 0, 0, 0.9))
	for i in 2:
		_wheel(Vector2((-0.5 if i == 0 else 0.5) * _wheelbase(), _wheel_y[i] - _radius()))


func _draw_bike() -> void:
	var b := body_color
	var wb := _wheelbase()
	var rear := Vector2(-0.5 * wb, _wheel_y[0] - _radius())
	var front := Vector2(0.5 * wb, _wheel_y[1] - _radius())
	# Frame: tank and seat, swingarm, forks.
	var tank := _poly([Vector2(-30, -44), Vector2(-6, -52), Vector2(24, -50), Vector2(30, -38), Vector2(-4, -30), Vector2(-28, -32)])
	Draw2D.line(self, rear, _body_point(Vector2(-6, -26)), b, 5.0, true)
	Draw2D.line(self, front, _body_point(Vector2(26, -48)), b, 4.0, true)
	Draw2D.colored_polygon(self, tank, b)
	Draw2D.colored_polygon(self, _poly([Vector2(-6, -30), Vector2(20, -34), Vector2(14, -18), Vector2(-4, -16)]), b)  # Engine block.
	Draw2D.line(self, _body_point(Vector2(-30, -42)), _body_point(Vector2(-50, -40)), b, 5.0)  # Seat / tail.
	Draw2D.colored_polygon(self, _poly([Vector2(-6, -48), Vector2(22, -48), Vector2(26, -40), Vector2(-4, -40)]), Color(paint_color, 0.85))
	Draw2D.polyline(self, _poly([Vector2(-30, -44), Vector2(-6, -52), Vector2(24, -50)]), rim_color, 2.0, true)
	# Headlight.
	var hl := _body_point(Vector2(30, -46))
	Draw2D.circle(self, hl, 4.0, Color(1.0, 0.96, 0.85))
	var dir := Vector2(1, 0.12).rotated(_tilt)
	var n := Vector2(-dir.y, dir.x)
	Draw2D.colored_polygon(self, PackedVector2Array([hl + n * 3.0, hl - n * 3.0, hl + dir * 260.0 - n * 36.0, hl + dir * 260.0 + n * 24.0]),
		Color(1.0, 0.95, 0.8, 0.08))
	Draw2D.circle(self, _body_point(Vector2(-50, -40)), 3.0, Color(1.0, 0.18, 0.12))
	_wheel(rear)
	_wheel(front)


## Tyre, rim, five spokes turning with distance, hub, a rim-light arc on top.
func _wheel(c: Vector2) -> void:
	var r := _radius()
	Draw2D.circle(_cv, c, r, Color(0.015, 0.015, 0.02))
	Draw2D.arc(_cv, c, r - 1.0, -PI * 0.85, -PI * 0.15, 12, Color(rim_color, 0.5), 1.5, true)
	Draw2D.circle(_cv, c, r * 0.6, Color(0.16, 0.17, 0.2))
	for i in 5:
		var a := _spin + TAU * float(i) / 5.0
		Draw2D.line(_cv, c + Vector2.from_angle(a) * r * 0.18, c + Vector2.from_angle(a) * r * 0.56, Color(0.05, 0.05, 0.06), 2.5)
	Draw2D.circle(_cv, c, r * 0.16, Color(0.4, 0.42, 0.46))
	# Motion blur ring at speed.
	if absf(velocity.x) > 400.0:
		Draw2D.arc(_cv, c, r * 0.42, _spin, _spin + 2.0, 10, Color(1, 1, 1, 0.12), 2.0)


func _ellipse(c: Vector2, rad: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var t := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(t) * rad.x, sin(t) * rad.y))
	Draw2D.colored_polygon(self, pts, col)
