class_name GearFX
extends Node2D
## Draws the courier's bought gear on him, following the mocap bones:
## the Jet Pack on his back (nozzle flames, glow and exhaust while it
## thrusts, a small fuel arc while airborne) and the Kinetic Boots (light
## strips at the heels; a shock ring under him on the air jump).

const CYAN := Color(0.45, 0.92, 1.0)
const FLAME := Color(1.0, 0.62, 0.25)
const PACK_SCALE := 0.6

var player: PlayerController
var model: SilhouetteModel
var _time: float = 0.0
var _ring: float = -1.0
var _ring_at: Vector2
var _puffs: Array = []   ## [pos (global), vel, age, life]
var _sparks: Array = []  ## [pos (global), vel, age, life]
var _heat: float = 0.0     ## Nozzle glow after thrusting.
var _ignite: float = -1.0  ## Ignition flash timer.


func _ready() -> void:
	z_index = 1
	player.jumped.connect(func(k: StringName) -> void:
		if k == &"double":
			_ring = 0.0
			_ring_at = player.global_position
			Audio.sfx(&"whoosh", player.global_position, 0.0)
			Audio.sfx(&"pulse", player.global_position, -10.0)
		elif k == &"jet":
			_ignite = 0.0
			Audio.sfx(&"whoosh", player.global_position, 2.0)
			Audio.sfx(&"pulse", player.global_position, -12.0))


func _process(delta: float) -> void:
	_time += delta
	if _ring >= 0.0:
		_ring += delta
		if _ring > 0.45:
			_ring = -1.0
	if _ignite >= 0.0:
		_ignite += delta
		if _ignite > 0.3:
			_ignite = -1.0
	_heat = move_toward(_heat, 1.0 if player.jetting else 0.0, delta * (4.0 if player.jetting else 0.6))
	if player.jetting:
		for i in 2:
			_puffs.append([_nozzle() + Vector2(randf_range(-3, 3), 0),
				Vector2(-float(player.facing) * randf_range(40, 120), randf_range(160, 260)), 0.0, randf_range(0.25, 0.45)])
		if randf() < 0.6:
			_sparks.append([_nozzle() + Vector2(randf_range(-4, 4), 6),
				Vector2(randf_range(-90, 90), randf_range(260, 520)), 0.0, randf_range(0.15, 0.35)])
	for sp in _sparks:
		sp[2] += delta
		sp[0] += sp[1] * delta
		sp[1].y += 900.0 * delta
	_sparks = _sparks.filter(func(sp: Array) -> bool: return sp[2] < sp[3])
	for p in _puffs:
		p[2] += delta
		p[0] += p[1] * delta
		p[1] *= 0.92
	_puffs = _puffs.filter(func(p: Array) -> bool: return p[2] < p[3])
	queue_redraw()


## The pack sits on the upper back: behind the spine, opposite his facing.
func _pack() -> Vector2:
	var spine := model.bone_2d("Spine2")
	if is_nan(spine.x):
		return Vector2(-10.0 * float(player.facing), -60)
	var hips := model.bone_2d("Hips")
	var up := (spine - hips).normalized() if not is_nan(hips.x) else Vector2.UP
	var back := Vector2(-up.y, up.x) * float(player.facing)
	if back.x * float(player.facing) > 0.0:
		back = -back
	return model.position + (spine + back * 9.0) * model.scale.x


func _nozzle() -> Vector2:
	return to_global(_pack() + Vector2(0, 16) * PACK_SCALE)


func _draw() -> void:
	if player == null or model == null or not model.visible:
		return
	if player.has_jet and player.state != PlayerController.State.VEHICLE:
		_draw_pack()
	if player.has_boots:
		for b in ["LeftFoot", "RightFoot"]:
			var f := model.bone_2d(b)
			if not is_nan(f.x):
				var at := model.position + f * model.scale.x
				draw_line(at + Vector2(-5, 2), at + Vector2(5, 2), Color(CYAN, 0.55 + 0.3 * sin(_time * 5.0)), 2.0)
	if _ring >= 0.0:
		var k := _ring / 0.45
		var c := to_local(_ring_at) + Vector2(0, 2)
		var pts := PackedVector2Array()
		for i in 33:
			var a := TAU * float(i) / 32.0
			pts.append(c + Vector2(cos(a) * (14.0 + 70.0 * k), sin(a) * (4.0 + 14.0 * k)))
		draw_polyline(pts, Color(CYAN, 0.9 * (1.0 - k)), 3.0 * (1.0 - k) + 1.0, true)
		draw_circle(c, 18.0 * (1.0 - k), Color(1, 1, 1, 0.35 * (1.0 - k)))
	for p in _puffs:
		var k: float = p[2] / p[3]
		draw_circle(to_local(p[0]), 3.0 + 9.0 * k, Color(0.55, 0.55, 0.6, 0.35 * (1.0 - k)))
	for sp in _sparks:
		var k: float = sp[2] / sp[3]
		var at := to_local(sp[0])
		draw_line(at, at - (sp[1] as Vector2) * 0.02, Color(1, 0.8, 0.4, 1.0 - k), 1.5)


func _draw_pack() -> void:
	# Drawn around the origin at a compact scale, tilted with his spine, then
	# placed on his back.
	draw_set_transform(_pack(), _tilt(), Vector2.ONE * PACK_SCALE)
	var body := Color(0.02, 0.025, 0.035)
	var plate := Color(0.06, 0.07, 0.09)
	var rim := Store.rim_color()
	if rim.a < 0.1:
		rim = Color(0.5, 0.6, 0.7, 0.6)
	var fuel := player.jet_fuel / PlayerController.JET_FUEL
	var low := fuel < 0.3
	var blink := 0.5 + 0.5 * sin(_time * 18.0)
	# Twin tanks: capsules with banding.
	for sx: float in [-6.0, 6.0]:
		var r := Rect2(Vector2(sx - 5, -13), Vector2(10, 26))
		draw_rect(r, body)
		draw_circle(Vector2(sx, -13), 5.0, body)
		draw_arc(Vector2(sx, -13), 5.0, PI, TAU, 10, Color(rim, 0.7), 1.0)
		draw_line(Vector2(sx - 5, -13), Vector2(sx - 5, 13), Color(rim, 0.6), 1.0)
		draw_line(Vector2(sx + 5, -13), Vector2(sx + 5, 13), Color(rim, 0.35), 1.0)
		for band: float in [-6.0, 6.0]:
			draw_line(Vector2(sx - 5, band), Vector2(sx + 5, band), Color(rim, 0.3), 1.0)
		# Nozzle bell, glowing with heat after use.
		var bell := PackedVector2Array([Vector2(sx - 3, 13), Vector2(sx + 3, 13), Vector2(sx + 4.5, 19), Vector2(sx - 4.5, 19)])
		draw_colored_polygon(bell, plate)
		draw_line(Vector2(sx - 4.5, 19), Vector2(sx + 4.5, 19), Color(FLAME, 0.25 + 0.75 * _heat), 1.5)
	# The spine housing between them: vents and a fuel gauge.
	draw_rect(Rect2(Vector2(-2.5, -16), Vector2(5, 30)), plate)
	for i in 5:
		var gy := 10.0 - i * 5.0
		var lit := fuel * 5.0 > float(i) + 0.2
		var gc := (Color(1, 0.3, 0.2) if low else CYAN)
		draw_rect(Rect2(Vector2(-1.5, gy - 3), Vector2(3, 3)), Color(gc, (0.9 if lit else 0.12) * (blink if low and lit else 1.0)))
	# Side fins and a top handle.
	for sx: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(sx * 11, -4), Vector2(sx * 15, 4), Vector2(sx * 15, 12), Vector2(sx * 11, 10)]), body)
		draw_line(Vector2(sx * 11, -4), Vector2(sx * 15, 4), Color(rim, 0.5), 1.0)
	draw_arc(Vector2(0, -18), 4.0, PI, TAU, 8, Color(rim, 0.6), 1.5)
	# Pilot lights under the nozzles while it idles.
	if not player.jetting:
		for sx: float in [-6.0, 6.0]:
			draw_circle(Vector2(sx, 20), 1.5, Color(0.5, 0.8, 1.0, 0.35 + 0.25 * sin(_time * 7.0 + sx)))
	if player.jetting:
		var flick := 0.8 + 0.2 * sin(_time * 60.0)
		for sx: float in [-6.0, 6.0]:
			var n := Vector2(sx, 19)
			var j := randf_range(-1.5, 1.5)
			var ln := 30.0 * flick + randf_range(-3, 3)
			draw_colored_polygon(PackedVector2Array([n + Vector2(-5, 0), n + Vector2(5, 0), n + Vector2(j, ln)]), Color(1.0, 0.35, 0.1, 0.75))
			draw_colored_polygon(PackedVector2Array([n + Vector2(-3.5, 0), n + Vector2(3.5, 0), n + Vector2(j * 0.5, ln * 0.72)]), Color(FLAME, 0.95))
			draw_colored_polygon(PackedVector2Array([n + Vector2(-1.8, 0), n + Vector2(1.8, 0), n + Vector2(0, ln * 0.4)]), Color(1, 0.97, 0.85))
			# Shock diamonds.
			for d in 2:
				draw_circle(n + Vector2(j * 0.3, 8 + d * 8), 1.6, Color(1, 1, 0.9, 0.7 * flick))
		draw_circle(Vector2(0, 32), 28.0, Color(FLAME, 0.12))
		draw_circle(Vector2(0, 26), 14.0, Color(1, 0.8, 0.5, 0.12))
	if _ignite >= 0.0:
		var k := _ignite / 0.3
		draw_arc(Vector2(0, 22), 6.0 + 30.0 * k, 0, TAU, 20, Color(1, 0.85, 0.6, 0.8 * (1.0 - k)), 2.5 * (1.0 - k) + 0.5)
	draw_set_transform(Vector2.ZERO)
	# Harness straps over the shoulders and round the waist.
	var pk := _pack()
	for b in ["LeftArm", "RightArm"]:
		var sh := model.bone_2d(b)
		if not is_nan(sh.x):
			draw_line(pk + Vector2(0, -8), model.position + sh * model.scale.x, Color(body, 0.95), 2.0)
	var hips := model.bone_2d("Hips")
	if not is_nan(hips.x):
		draw_line(pk + Vector2(0, 8), model.position + hips * model.scale.x + Vector2(0, -6), Color(body, 0.95), 2.0)
	# Fuel arc while airborne and not full.
	if not player.jetting and player.state == PlayerController.State.AIR and fuel < 0.999:
		draw_arc(pk, 14.0, -PI * 0.5, -PI * 0.5 + TAU * fuel, 24, Color(Color(1, 0.3, 0.2) if low else CYAN, 0.6), 2.0, true)


## The pack leans with his back.
func _tilt() -> float:
	var spine := model.bone_2d("Spine2")
	var hips := model.bone_2d("Hips")
	if is_nan(spine.x) or is_nan(hips.x):
		return 0.0
	return (spine - hips).angle() + PI * 0.5
