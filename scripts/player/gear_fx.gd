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


func _ready() -> void:
	z_index = 1
	player.jumped.connect(func(k: StringName) -> void:
		if k == &"double":
			_ring = 0.0
			_ring_at = player.global_position
			Audio.sfx(&"whoosh", player.global_position, 0.0)
			Audio.sfx(&"pulse", player.global_position, -10.0)
		elif k == &"jet":
			Audio.sfx(&"whoosh", player.global_position, 2.0))


func _process(delta: float) -> void:
	_time += delta
	if _ring >= 0.0:
		_ring += delta
		if _ring > 0.45:
			_ring = -1.0
	if player.jetting:
		for i in 2:
			_puffs.append([_nozzle() + Vector2(randf_range(-3, 3), 0),
				Vector2(-float(player.facing) * randf_range(40, 120), randf_range(160, 260)), 0.0, randf_range(0.25, 0.45)])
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
				Draw2D.line(self, at + Vector2(-5, 2), at + Vector2(5, 2), Color(CYAN, 0.55 + 0.3 * sin(_time * 5.0)), 2.0)
	if _ring >= 0.0:
		var k := _ring / 0.45
		var c := to_local(_ring_at) + Vector2(0, 2)
		var pts := PackedVector2Array()
		for i in 33:
			var a := TAU * float(i) / 32.0
			pts.append(c + Vector2(cos(a) * (14.0 + 70.0 * k), sin(a) * (4.0 + 14.0 * k)))
		Draw2D.polyline(self, pts, Color(CYAN, 0.9 * (1.0 - k)), 3.0 * (1.0 - k) + 1.0, true)
		Draw2D.circle(self, c, 18.0 * (1.0 - k), Color(1, 1, 1, 0.35 * (1.0 - k)))
	for p in _puffs:
		var k: float = p[2] / p[3]
		Draw2D.circle(self, to_local(p[0]), 3.0 + 9.0 * k, Color(0.55, 0.55, 0.6, 0.35 * (1.0 - k)))


func _draw_pack() -> void:
	# Drawn around the origin at a compact scale, then placed on his back.
	draw_set_transform(_pack(), 0.0, Vector2.ONE * PACK_SCALE)
	var c := Vector2.ZERO
	var body := Color(0.02, 0.025, 0.035)
	var rim := Store.rim_color()
	if rim.a < 0.1:
		rim = Color(0.5, 0.6, 0.7, 0.6)
	# Two canisters and a frame.
	for sx: float in [-5.0, 5.0]:
		var r := Rect2(c + Vector2(sx - 4.5, -14), Vector2(9, 28))
		Draw2D.rect(self, r, body)
		Draw2D.rect(self, r, Color(rim, 0.6), false, 1.0)
		Draw2D.rect(self, Rect2(c + Vector2(sx - 3, 14), Vector2(6, 4)), body)
	Draw2D.rect(self, Rect2(c + Vector2(-8, -4), Vector2(16, 3)), Color(rim, 0.5))
	# Status light: fuel.
	var fuel := player.jet_fuel / PlayerController.JET_FUEL
	Draw2D.rect(self, Rect2(c + Vector2(-1.5, -12), Vector2(3, 3)), CYAN.lerp(Color(1, 0.3, 0.2), 1.0 - fuel))
	if player.jetting:
		var flick := 0.8 + 0.2 * sin(_time * 60.0)
		for sx: float in [-5.0, 5.0]:
			var n := c + Vector2(sx, 18)
			var len := 26.0 * flick
			Draw2D.colored_polygon(self, PackedVector2Array([n + Vector2(-4, 0), n + Vector2(4, 0), n + Vector2(0, len)]), Color(FLAME, 0.9))
			Draw2D.colored_polygon(self, PackedVector2Array([n + Vector2(-2, 0), n + Vector2(2, 0), n + Vector2(0, len * 0.6)]), Color(1, 0.95, 0.8))
		Draw2D.circle(self, c + Vector2(0, 30), 26.0, Color(FLAME, 0.12))
	elif player.state == PlayerController.State.AIR and fuel < 0.999:
		Draw2D.arc(self, c, 20.0, -PI * 0.5, -PI * 0.5 + TAU * fuel, 24, Color(CYAN, 0.6), 2.0, true)
	draw_set_transform(Vector2.ZERO)
