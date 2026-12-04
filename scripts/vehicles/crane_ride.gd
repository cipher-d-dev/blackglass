class_name CraneRide
extends Node2D
## A tower crane Kael can ride. A spreader bar hangs from the hook just off a
## roof edge; he runs off the edge, catches the bar and hangs from it (his
## real mocap "hang" clip), and the trolley carries him along the jib to
## `travel` (rising or dropping on the way), swinging a little like a real
## load. At the far end he lets go over the next roof.
##
## Origin = the middle of the bar at the start of the ride.
## Play layer (bar, hook, cables, jib) is black silhouette; the mast is
## pushed behind the roofs. Hazard stripes on the hook block and bar ends.

const PLAYER_MASK := 2

@export var travel: Vector2 = Vector2(1200, -200)
@export var duration: float = 3.6
## How far above the container the jib runs.
@export var jib_height: float = 420.0
## The mast stands this far left of the start (and runs down out of view).
@export var mast_offset: float = -260.0
@export var launch: Vector2 = Vector2(420, -560)
@export var bar_length: float = 150.0
## Hands on the bar to feet: the hang clip's reach.
const HANG := 150.0
@export var ink: Color = Color(0.03, 0.03, 0.04)
@export var stripe: Color = Color(1.0, 0.78, 0.12)

enum Mode { WAIT, RIDE, RETURN }
var mode: Mode = Mode.WAIT
var _t: float = 0.0
var _swing: float = 0.0
var _swing_v: float = 0.0
var _hook := Vector2.ZERO      ## Container top-centre, local.
var _player: PlayerController
var _grab: Area2D
var _mast: Node2D
var _time: float = 0.0
## Hands relative to the player's origin, read from the model each frame so
## his real grip sits on the bar.
var _grip := Vector2(0, -HANG)


func _ready() -> void:
	_grab = Area2D.new()
	_grab.collision_layer = 0
	_grab.collision_mask = PLAYER_MASK
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(bar_length + 40.0, HANG + 40.0)
	cs.shape = r
	cs.position = Vector2(0, HANG * 0.5)
	_grab.add_child(cs)
	add_child(_grab)
	_grab.body_entered.connect(_on_grab)
	_mast = Node2D.new()
	_mast.z_index = -2
	_mast.z_as_relative = false
	_mast.draw.connect(_draw_mast)
	add_child(_mast)
	add_to_group(&"crane_rides")


func _on_grab(body: Node2D) -> void:
	if mode != Mode.WAIT or not body is PlayerController:
		return
	var p := body as PlayerController
	if p.state == PlayerController.State.VEHICLE or p.state == PlayerController.State.GLIDE or not p.input_enabled:
		return
	_player = p
	_grip = Vector2(0, -HANG)
	mode = Mode.RIDE
	_t = 0.0
	_swing_v = 1.2
	p.enter_vehicle(self)
	p.visible = true
	if not p.respawned.is_connected(_on_respawned):
		p.respawned.connect(_on_respawned)
	Audio.sfx(&"land", global_position, 0.0)
	Audio.sfx(&"glass", global_position, -14.0)  # Chain rattle.


func _on_respawned() -> void:
	if mode == Mode.RIDE:
		_player = null
		mode = Mode.RETURN


func _path(k: float) -> Vector2:
	# Trolley eases in and out; the hook rises/drops along the way.
	var e := k * k * (3.0 - 2.0 * k)
	return Vector2(travel.x * e, travel.y * e)


func _physics_process(delta: float) -> void:
	_time += delta
	match mode:
		Mode.RIDE:
			_t += delta / duration
			if _t >= 1.0:
				_release()
		Mode.RETURN:
			_t -= delta / (duration * 0.6)
			if _t <= 0.0:
				_t = 0.0
				mode = Mode.WAIT
	# Pendulum on the load: driven by the trolley's acceleration.
	var acc := 0.0
	if mode == Mode.RIDE:
		acc = (6.0 - 12.0 * _t) * travel.x / (duration * duration) * 0.0006
	_swing_v += (-_swing * 9.0 - acc - _swing_v * 1.2) * delta
	_swing += _swing_v * delta
	var trolley := _path(clampf(_t, 0.0, 1.0))
	var cable := jib_height
	_hook = trolley + Vector2(sin(_swing) * cable * 0.12, 0)
	if mode == Mode.RIDE and _player != null:
		_update_grip(delta)
		_player.global_position = to_global(_hook) - _grip
		_player.velocity = Vector2.ZERO
	queue_redraw()
	_mast.queue_redraw()


func _update_grip(delta: float) -> void:
	var m := _player.get_node_or_null(^"Model") as SilhouetteModel
	if m == null:
		return
	var l := m.bone_2d("LeftHand")
	var r := m.bone_2d("RightHand")
	if is_nan(l.x) or is_nan(r.x):
		return
	var g := m.position + (l + r) * 0.5 * m.scale + Vector2(0, -4)
	_grip = _grip.lerp(g, 1.0 - exp(-20.0 * delta))


func _release() -> void:
	mode = Mode.RETURN
	var p := _player
	_player = null
	if p == null:
		return
	p.exit_vehicle(launch)
	p.global_position = to_global(_hook) - _grip
	Audio.sfx(&"jump", global_position)


## How the model animator poses him: the hang clip, airborne hips.
func rider_clip() -> Array:
	return ["hang", -1.0, true]


# --------------------------------------------------------------------------

func _jib_y() -> float:
	return minf(0.0, travel.y) - jib_height


func _draw_mast() -> void:
	# Lattice mast, far end down into the city. Drawn behind the roofs.
	var x := mast_offset
	var top := _jib_y() - 120.0
	var w := 46.0
	var col := Color(0.05, 0.05, 0.07)
	Draw2D.rect(_mast, Rect2(x - w * 0.5, top, w, 2600.0), Color(col, 0.0))
	Draw2D.line(_mast, Vector2(x - w * 0.5, top), Vector2(x - w * 0.5, 2600), col, 4.0)
	Draw2D.line(_mast, Vector2(x + w * 0.5, top), Vector2(x + w * 0.5, 2600), col, 4.0)
	var y := top
	var flip := false
	while y < 2600.0:
		Draw2D.line(_mast, Vector2(x - w * 0.5, y), Vector2(x + w * 0.5, y + w), col, 2.0)
		Draw2D.line(_mast, Vector2(x - w * 0.5, y), Vector2(x + w * 0.5, y), col, 2.0)
		y += w
		flip = not flip
	# Cab and the tower's peak with a blinking light.
	Draw2D.rect(_mast, Rect2(x + w * 0.5, _jib_y() + 6.0, 58, 44), col)
	Draw2D.rect(_mast, Rect2(x + w * 0.5 + 34, _jib_y() + 14.0, 18, 14), Color(1.0, 0.85, 0.6, 0.5))
	Draw2D.colored_polygon(_mast, PackedVector2Array([Vector2(x - w * 0.5, top), Vector2(x, top - 110), Vector2(x + w * 0.5, top)]), col)
	if fmod(_time, 1.4) < 0.7:
		Draw2D.circle(_mast, Vector2(x, top - 112), 9.0, Color(1, 0.25, 0.15, 0.25))
		Draw2D.circle(_mast, Vector2(x, top - 112), 3.5, Color(1, 0.3, 0.2))


func _draw() -> void:
	var jy := _jib_y()
	var x0 := mast_offset - 280.0
	var x1 := travel.x + bar_length
	# Jib: a long triangular truss, black.
	var depth := 34.0
	Draw2D.line(self, Vector2(x0, jy), Vector2(x1, jy), ink, 4.0)
	Draw2D.line(self, Vector2(x0, jy - depth), Vector2(x1 - 40.0, jy - depth * 0.4), ink, 3.0)
	var tx := x0
	var up := true
	while tx < x1 - 30.0:
		var k := (tx - x0) / (x1 - x0)
		var tdep := lerpf(depth, depth * 0.4, k)
		Draw2D.line(self, Vector2(tx, jy), Vector2(tx + 30.0, jy - tdep), ink, 1.5)
		Draw2D.line(self, Vector2(tx + 30.0, jy - tdep), Vector2(tx + 60.0, jy), ink, 1.5)
		tx += 60.0
		up = not up
	# Counter-jib weights behind the mast.
	Draw2D.rect(self, Rect2(x0, jy, 90, 40), ink)
	# Tie-lines from the mast peak.
	var peak := Vector2(mast_offset, jy - 230.0)
	Draw2D.line(self, peak, Vector2(x0 + 20, jy - depth), Color(ink, 0.8), 1.5)
	Draw2D.line(self, peak, Vector2(x1 - 80, jy - depth * 0.4), Color(ink, 0.8), 1.5)
	# Trolley, cables, hook block (striped), slings, spreader bar.
	var trolley := Vector2(_hook.x - sin(_swing) * jib_height * 0.12, jy)
	Draw2D.rect(self, Rect2(trolley - Vector2(22, 0), Vector2(44, 14)), ink)
	var block := _hook + Vector2(0, -90)
	Draw2D.line(self, trolley + Vector2(-8, 14), block + Vector2(-6, -16), ink, 2.0)
	Draw2D.line(self, trolley + Vector2(8, 14), block + Vector2(6, -16), ink, 2.0)
	Draw2D.rect(self, Rect2(block - Vector2(16, 16), Vector2(32, 34)), ink)
	for i in 3:
		var sy := block.y - 12 + i * 10
		Draw2D.colored_polygon(self, PackedVector2Array([Vector2(block.x - 16, sy), Vector2(block.x - 6, sy), Vector2(block.x + 4, sy + 8), Vector2(block.x - 6, sy + 8)]), stripe)
		Draw2D.colored_polygon(self, PackedVector2Array([Vector2(block.x + 4, sy), Vector2(block.x + 14, sy), Vector2(block.x + 16, sy + 3), Vector2(block.x + 16, sy + 8), Vector2(block.x + 14, sy + 8)]), stripe)
	Draw2D.arc(self, block + Vector2(0, 26), 8.0, -0.3, PI + 0.2, 10, ink, 4.0)
	var hw := bar_length * 0.5
	Draw2D.line(self, block + Vector2(0, 30), _hook + Vector2(-hw + 6, 0), ink, 2.0)
	Draw2D.line(self, block + Vector2(0, 30), _hook + Vector2(hw - 6, 0), ink, 2.0)
	# The bar: an I-beam with striped ends and a rim of light.
	Draw2D.rect(self, Rect2(_hook + Vector2(-hw, -5), Vector2(bar_length, 10)), ink)
	Draw2D.line(self, _hook + Vector2(-hw, -5), _hook + Vector2(hw, -5), Color(1, 1, 1, 0.16), 1.0)
	for e: float in [-1.0, 1.0]:
		var ex := _hook.x + e * (hw - 12.0)
		Draw2D.rect(self, Rect2(ex - 8, _hook.y - 4, 16, 8), stripe)
		Draw2D.line(self, Vector2(ex - 2, _hook.y - 4), Vector2(ex + 4, _hook.y + 4), ink, 3.0)
	# Waiting: a soft pulse on the bar so it reads as "grab this".
	if mode == Mode.WAIT:
		var k := 0.5 + 0.5 * sin(_time * 4.0)
		Draw2D.rect(self, Rect2(_hook + Vector2(-hw - 4, -9), Vector2(bar_length + 8, 18)), Color(0.55, 0.88, 1.0, 0.12 + 0.12 * k), false, 2.0)
