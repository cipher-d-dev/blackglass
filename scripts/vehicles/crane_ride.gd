class_name CraneRide
extends Node2D
## A tower crane Kael can ride. A black container hangs from the hook; he
## runs or drops onto it, grabs the cable, and the trolley carries him
## along the jib to `travel` (the hook can rise or drop on the way), swinging
## a little like a real load. At the far end he lets go with a throw toward
## the next roof. Uses the player's VEHICLE state: he is hidden and drawn
## here, crouched on the container with one hand on the cable.
##
## Origin = the container's top-centre at the start of the ride.
## Play layer (container, hook, cable, jib) is black silhouette; the mast is
## pushed behind the roofs. One hazard stripe on the hook block.

const PLAYER_MASK := 2

@export var travel: Vector2 = Vector2(1200, -200)
@export var duration: float = 3.6
## How far above the container the jib runs.
@export var jib_height: float = 520.0
## The mast stands this far left of the start (and runs down out of view).
@export var mast_offset: float = -260.0
@export var launch: Vector2 = Vector2(420, -560)
@export var container_size: Vector2 = Vector2(170, 46)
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


func _ready() -> void:
	_grab = Area2D.new()
	_grab.collision_layer = 0
	_grab.collision_mask = PLAYER_MASK
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(container_size.x + 40.0, container_size.y + 120.0)
	cs.shape = r
	cs.position = Vector2(0, -20)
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
	mode = Mode.RIDE
	_t = 0.0
	_swing_v = 1.2
	p.enter_vehicle(self)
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
		_player.global_position = to_global(_hook + Vector2(-20, 0))
		_player.velocity = Vector2.ZERO
	queue_redraw()
	_mast.queue_redraw()


func _release() -> void:
	mode = Mode.RETURN
	var p := _player
	_player = null
	if p == null:
		return
	p.exit_vehicle(launch)
	p.global_position = to_global(_hook + Vector2(30, -6))
	Audio.sfx(&"jump", global_position)


# --------------------------------------------------------------------------

func _jib_y() -> float:
	return minf(0.0, travel.y) - jib_height


func _draw_mast() -> void:
	# Lattice mast, far end down into the city. Drawn behind the roofs.
	var x := mast_offset
	var top := _jib_y() - 120.0
	var w := 46.0
	var col := Color(0.05, 0.05, 0.07)
	_mast.draw_rect(Rect2(x - w * 0.5, top, w, 2600.0), Color(col, 0.0))
	_mast.draw_line(Vector2(x - w * 0.5, top), Vector2(x - w * 0.5, 2600), col, 4.0)
	_mast.draw_line(Vector2(x + w * 0.5, top), Vector2(x + w * 0.5, 2600), col, 4.0)
	var y := top
	var flip := false
	while y < 2600.0:
		_mast.draw_line(Vector2(x - w * 0.5, y), Vector2(x + w * 0.5, y + w), col, 2.0)
		_mast.draw_line(Vector2(x - w * 0.5, y), Vector2(x + w * 0.5, y), col, 2.0)
		y += w
		flip = not flip
	# Cab and the tower's peak with a blinking light.
	_mast.draw_rect(Rect2(x + w * 0.5, _jib_y() + 6.0, 58, 44), col)
	_mast.draw_rect(Rect2(x + w * 0.5 + 34, _jib_y() + 14.0, 18, 14), Color(1.0, 0.85, 0.6, 0.5))
	_mast.draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.5, top), Vector2(x, top - 110), Vector2(x + w * 0.5, top)]), col)
	if fmod(_time, 1.4) < 0.7:
		_mast.draw_circle(Vector2(x, top - 112), 9.0, Color(1, 0.25, 0.15, 0.25))
		_mast.draw_circle(Vector2(x, top - 112), 3.5, Color(1, 0.3, 0.2))


func _draw() -> void:
	var jy := _jib_y()
	var x0 := mast_offset - 280.0
	var x1 := travel.x + container_size.x
	# Jib: a long triangular truss, black.
	var depth := 34.0
	draw_line(Vector2(x0, jy), Vector2(x1, jy), ink, 4.0)
	draw_line(Vector2(x0, jy - depth), Vector2(x1 - 40.0, jy - depth * 0.4), ink, 3.0)
	var tx := x0
	var up := true
	while tx < x1 - 30.0:
		var k := (tx - x0) / (x1 - x0)
		var tdep := lerpf(depth, depth * 0.4, k)
		draw_line(Vector2(tx, jy), Vector2(tx + 30.0, jy - tdep), ink, 1.5)
		draw_line(Vector2(tx + 30.0, jy - tdep), Vector2(tx + 60.0, jy), ink, 1.5)
		tx += 60.0
		up = not up
	# Counter-jib weights behind the mast.
	draw_rect(Rect2(x0, jy, 90, 40), ink)
	# Tie-lines from the mast peak.
	var peak := Vector2(mast_offset, jy - 230.0)
	draw_line(peak, Vector2(x0 + 20, jy - depth), Color(ink, 0.8), 1.5)
	draw_line(peak, Vector2(x1 - 80, jy - depth * 0.4), Color(ink, 0.8), 1.5)
	# Trolley, cables, hook block (striped), slings, container.
	var trolley := Vector2(_hook.x - sin(_swing) * jib_height * 0.12, jy)
	draw_rect(Rect2(trolley - Vector2(22, 0), Vector2(44, 14)), ink)
	var block := _hook + Vector2(0, -110)
	draw_line(trolley + Vector2(-8, 14), block + Vector2(-6, -16), ink, 2.0)
	draw_line(trolley + Vector2(8, 14), block + Vector2(6, -16), ink, 2.0)
	draw_rect(Rect2(block - Vector2(16, 16), Vector2(32, 34)), ink)
	for i in 3:
		var sy := block.y - 12 + i * 10
		draw_colored_polygon(PackedVector2Array([Vector2(block.x - 16, sy), Vector2(block.x - 6, sy), Vector2(block.x + 4, sy + 8), Vector2(block.x - 6, sy + 8)]), stripe)
		draw_colored_polygon(PackedVector2Array([Vector2(block.x + 4, sy), Vector2(block.x + 14, sy), Vector2(block.x + 16, sy + 3), Vector2(block.x + 16, sy + 8), Vector2(block.x + 14, sy + 8)]), stripe)
	draw_arc(block + Vector2(0, 30), 9.0, -0.3, PI + 0.2, 10, ink, 4.0)
	var hw := container_size.x * 0.5
	draw_line(block + Vector2(0, 34), _hook + Vector2(-hw + 10, 0), ink, 2.0)
	draw_line(block + Vector2(0, 34), _hook + Vector2(hw - 10, 0), ink, 2.0)
	# The container: corrugated black box.
	draw_rect(Rect2(_hook - Vector2(hw, 0), container_size), ink)
	var cx := -hw + 8.0
	while cx < hw - 6.0:
		draw_line(_hook + Vector2(cx, 5), _hook + Vector2(cx, container_size.y - 5), Color(1, 1, 1, 0.06), 2.0)
		cx += 10.0
	draw_line(_hook + Vector2(-hw, 0), _hook + Vector2(hw, 0), Color(1, 1, 1, 0.14), 1.0)
	# Kael, crouched on the lid, one hand up on the sling.
	if mode == Mode.RIDE:
		var foot := _hook + Vector2(-20, 0)
		var hip := foot + Vector2(-4, -26)
		var sh := hip + Vector2(10, -28)
		draw_line(foot + Vector2(-8, 0), hip, ink, 9.0, true)
		draw_line(foot + Vector2(12, 0), hip + Vector2(6, 4), ink, 8.0, true)
		draw_line(hip, sh, ink, 14.0, true)
		draw_circle(sh + Vector2(6, -14), 9.0, ink)
		draw_line(sh, (block + Vector2(-4, 40)).lerp(_hook + Vector2(-hw + 10, 0), 0.4), ink, 5.0, true)
		draw_line(sh, sh + Vector2(22, 10), ink, 5.0, true)
		# Scarf trailing in the wind.
		var tail := sh + Vector2(-6, -4)
		draw_polyline(PackedVector2Array([tail, tail + Vector2(-18, -2 + sin(_time * 9.0) * 3.0), tail + Vector2(-34, 2 + sin(_time * 9.0 + 1.0) * 5.0)]),
			Color(0.55, 0.88, 1.0, 0.9), 3.0, true)
