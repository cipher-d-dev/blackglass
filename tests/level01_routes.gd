extends SceneTree
## Checks Level 1's optional routes are reachable: each case drops the player
## at a spot, runs a short input script, and checks where it ends up.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/level01_routes.gd

const SCENE := "res://scenes/levels/level_01_rooftops.tscn"

var _level: Level
var _p: PlayerController
var _fails: PackedStringArray = []


func _init() -> void:
	# These tests drive the classic controls.
	GameSettings.load_settings()
	GameSettings.control_scheme = "swipe"
	GameSettings.apply()
	_run.call_deferred()


func _load() -> void:
	if _level != null:
		_level.queue_free()
		await physics_frame
	_level = (load(SCENE) as PackedScene).instantiate()
	root.add_child(_level)
	_p = _level.get_node("Player")
	await physics_frame


func _release_all() -> void:
	for a in [&"move_left", &"move_right", &"jump", &"slide", &"move_up", &"move_down"]:
		Input.action_release(a)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## Hold right from `start`; press jump once x passes `jump_x` (held `hold` frames).
## Then run for `frames` and return min y reached while grounded + shards gained.
func _route(start: Vector2, jump_x: float, hold: int, frames: int, left_after_x := INF) -> Dictionary:
	await _load()
	_p.respawn(start)
	await _frames(10)
	Input.action_press(&"move_right")
	var jumped := false
	var min_floor_y := INF
	var held := 0
	for i in frames:
		await physics_frame
		if not jumped and _p.global_position.x >= jump_x and _p.is_on_floor():
			Input.action_press(&"jump")
			jumped = true
		if jumped:
			held += 1
			if held == hold:
				Input.action_release(&"jump")
		if _p.global_position.x >= left_after_x:
			Input.action_release(&"move_right")
			Input.action_press(&"move_left")
		if _p.is_on_floor():
			min_floor_y = minf(min_floor_y, _p.global_position.y)
	_release_all()
	return {"min_y": min_floor_y, "shards": _level.shards_collected}


func _check(name: String, ok: bool, detail: String) -> void:
	if ok:
		print("PASS  ", name)
	else:
		print("FAIL  ", name, " — ", detail)
		_fails.append(name)


func _run() -> void:
	# S2: jump into the hanging tank's cyan face -> wall-run -> girder walkway shard.
	var r := await _route(Vector2(3560, 40), 3800, 16, 200)
	_check("S2 tank wall-run reaches the walkway and its shard", r.min_y <= -280.0 and r.shards >= 1, str(r))

	# S4: from the tower roof, jump left at the shaft's left wall top (ledge grab) for the shard.
	await _load()
	_p.respawn(Vector2(9300, -700))
	await _frames(10)
	Input.action_press(&"move_left")
	var grabbed := false
	for i in 200:
		await physics_frame
		if _p.global_position.x <= 9235 and _p.is_on_floor() and not grabbed:
			Input.action_press(&"jump")
			grabbed = true
		if _p.state == PlayerController.State.LEDGE_CLIMB or _p.global_position.y <= -895.0:
			Input.action_release(&"jump")
		if _level.shards_collected > 0:
			break
	_release_all()
	_check("S4 shaft-top shard via ledge grab", _level.shards_collected >= 1, "y=%.0f state=%s" % [_p.global_position.y, PlayerController.State.keys()[_p.state]])

	# S5: jump up through the raised girder for its shard.
	r = await _route(Vector2(10150, -620), 10230, 22, 120)
	_check("S5 raised girder shard", r.shards >= 1, str(r))

	# S3: the fallback roof leads back up via wall-run onto the station.
	await _load()
	_p.respawn(Vector2(8300, 120))
	await _frames(10)
	Input.action_press(&"move_right")
	var on_top := false
	var jumped := false
	for i in 200:
		await physics_frame
		if not jumped and _p.global_position.x >= 8490 and _p.is_on_floor():
			Input.action_press(&"jump")
			jumped = true
		if _p.is_on_floor() and _p.global_position.y <= -155.0:
			on_top = true
			break
	_release_all()
	_check("S3 fallback roof wall-run back to the station", on_top, "y=%.0f" % _p.global_position.y)

	print("\n%d failed" % _fails.size())
	quit(0 if _fails.is_empty() else 1)
