extends SceneTree
## Headless combat tests: drones, bolts, pulse, health, hunter.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/combat_tests.gd

const PlayerScene := preload("res://scenes/player/player.tscn")
const RoofScene := preload("res://scenes/levels/pieces/rooftop.tscn")
const DroneScene := preload("res://scenes/enemies/sentinel_drone.tscn")
const HunterScene := preload("res://scenes/enemies/chase_hunter.tscn")

var _world: Node2D
var _player: PlayerController
var _fails: PackedStringArray = []
var _passes: int = 0


func _init() -> void:
	# These tests drive the classic controls.
	GameSettings.load_settings()
	GameSettings.control_scheme = "swipe"
	GameSettings.apply()
	_run.call_deferred()


func _run() -> void:
	await _test("drone spots a player in the open and its bolt hurts", _t_spot_and_hit)
	await _test("tall cover hides the player from a drone", _t_cover)
	await _test("pulse stuns a drone; a second pulse disables it", _t_pulse_stun_disable)
	await _test("pulse destroys an incoming bolt", _t_pulse_bolt)
	await _test("three hits kill; respawn restores health", _t_death)
	await _test("hunter follows a running player and fires", _t_hunter)
	print("\n%d passed, %d failed" % [_passes, _fails.size()])
	for f in _fails:
		print("  FAIL: ", f)
	quit(0 if _fails.is_empty() else 1)


func _test(name: String, fn: Callable) -> void:
	_world = Node2D.new()
	root.add_child(_world)
	_player = PlayerScene.instantiate()
	_world.add_child(_player)
	await physics_frame
	var err: String = await fn.call()
	for a in [&"move_left", &"move_right", &"jump", &"slide", &"pulse"]:
		Input.action_release(a)
	if err.is_empty():
		_passes += 1
		print("PASS  ", name)
	else:
		_fails.append("%s: %s" % [name, err])
		print("FAIL  ", name, " — ", err)
	_world.queue_free()
	await physics_frame


func _block(x: float, y: float, w: float, h: float) -> void:
	var b: RooftopSolid = RoofScene.instantiate()
	b.position = Vector2(x, y)
	_world.add_child(b)
	b.size = Vector2(w, h)


func _drone(at: Vector2, patrol := Vector2.ZERO) -> SentinelDrone:
	var d: SentinelDrone = DroneScene.instantiate()
	d.patrol_offset = patrol
	d.position = at
	_world.add_child(d)
	return d


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _pulse() -> void:
	Input.action_press(&"pulse")
	await physics_frame
	Input.action_release(&"pulse")


func _t_spot_and_hit() -> String:
	_block(-600, 0, 1400, 200)
	_player.respawn(Vector2(0, 0))
	_player.health.grant_invulnerability(0.0)
	await _frames(70)  # Respawn grace runs out.
	var d := _drone(Vector2(0, -300))
	var spotted := [false]
	d.spotted_player.connect(func() -> void: spotted[0] = true)
	var start_hp := _player.health.hp
	for i in 240:
		await physics_frame
		if _player.health.hp < start_hp:
			break
	if not spotted[0]:
		return "never spotted the player"
	if _player.health.hp >= start_hp:
		return "bolt never hit (state %s)" % SentinelDrone.State.keys()[d.state]
	return ""


func _t_cover() -> String:
	_block(-600, 0, 1400, 200)
	_block(-120, -400, 60, 400)  # Tall wall between drone and player.
	_player.respawn(Vector2(0, 0))
	var d := _drone(Vector2(-400, -200))
	await _frames(240)
	if d.state == SentinelDrone.State.ALERT or d.state == SentinelDrone.State.COOLDOWN:
		return "drone saw through the wall"
	if _player.health.hp < _player.health.max_hp:
		return "player was hit behind cover"
	return ""


func _t_pulse_stun_disable() -> String:
	_block(-600, 0, 1400, 200)
	_player.respawn(Vector2(0, 0))
	var d := _drone(Vector2(60, -150))
	await _frames(5)
	await _pulse()
	await _frames(2)
	if d.state != SentinelDrone.State.STUNNED:
		return "first pulse did not stun (state %s)" % SentinelDrone.State.keys()[d.state]
	await _frames(80)  # Wait out the pulse cooldown (1.1s).
	await _pulse()
	await _frames(2)
	if is_instance_valid(d) and d.state != SentinelDrone.State.DISABLED:
		return "second pulse did not disable (state %s)" % SentinelDrone.State.keys()[d.state]
	await _frames(90)
	if is_instance_valid(d):
		return "disabled drone was not removed"
	return ""


func _t_pulse_bolt() -> String:
	_block(-600, 0, 1400, 200)
	_player.respawn(Vector2(0, 0))
	await _frames(70)
	var b: Bolt = preload("res://scripts/combat/bolt.gd").new()
	b.direction = Vector2.LEFT
	b.speed = 300.0
	_world.add_child(b)
	b.global_position = Vector2(150, -46)
	await _frames(10)
	await _pulse()
	await _frames(30)
	if is_instance_valid(b):
		return "bolt survived the pulse"
	if _player.health.hp < _player.health.max_hp:
		return "player hurt despite pulsing the bolt"
	return ""


func _t_death() -> String:
	_block(-600, 0, 1400, 200)
	_player.respawn(Vector2(0, 0))
	await _frames(70)
	var died := [false]
	_player.health.died.connect(func() -> void: died[0] = true)
	for i in 3:
		_player.take_hit(_player.global_position + Vector2(50, 0))
		await _frames(70)  # Past the invulnerability window.
	if not died[0]:
		return "did not die after 3 hits (hp %d)" % _player.health.hp
	_player.respawn(Vector2(0, 0))
	if _player.health.hp != _player.health.max_hp:
		return "respawn did not restore health"
	return ""


func _t_hunter() -> String:
	_block(-1000, 0, 6000, 200)
	_player.respawn(Vector2(0, 0))
	await _frames(70)
	var h: ChaseHunter = HunterScene.instantiate()
	_world.add_child(h)
	h.activate(Vector2(-500, -300))
	Input.action_press(&"move_right")
	var start_hp := _player.health.hp
	var max_gap := 0.0
	for i in 60 * 5:
		await physics_frame
		max_gap = maxf(max_gap, _player.global_position.x - h.global_position.x)
	Input.action_release(&"move_right")
	if max_gap > 700.0:
		return "hunter fell too far behind (gap %.0f)" % max_gap
	# Standing still: the hunter should close in and land a shot.
	for i in 60 * 5:
		await physics_frame
		if _player.health.hp < start_hp:
			return ""
	return "hunter never hit a stationary player"
