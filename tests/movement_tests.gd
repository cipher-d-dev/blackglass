extends SceneTree
## Headless movement tests. Each test builds a tiny world, spawns the real
## player scene, drives it with InputMap actions and checks the outcome.
## Run:  godot --headless --path . --fixed-fps 60 --script res://tests/movement_tests.gd
## Exit code 0 = all passed.

const PlayerScene := preload("res://scenes/player/player.tscn")
const RoofScene := preload("res://scenes/levels/pieces/rooftop.tscn")

var _world: Node2D
var _player: PlayerController
var _failures: PackedStringArray = []
var _passes: int = 0
var _seen_states: Dictionary = {}


func _init() -> void:
	# These tests drive the classic controls.
	GameSettings.load_settings()
	GameSettings.control_scheme = "swipe"
	GameSettings.apply()
	_run_all.call_deferred()


func _run_all() -> void:
	await _test("run reaches top speed quickly", _t_run)
	await _test("jump height and variable jump", _t_jump)
	await _test("coyote time", _t_coyote)
	await _test("jump buffering", _t_buffer)
	await _test("slide passes under a low beam", _t_slide)
	await _test("slide-jump carries extra speed", _t_slide_jump)
	await _test("vault over a crate without stopping", _t_vault)
	await _test("wall-run up a cyan wall onto the roof", _t_wall_run)
	await _test("wall-jump climbs a shaft", _t_wall_jump)
	await _test("ledge grab onto a too-high ledge", _t_ledge)
	await _test("hard landing rolls when holding a direction", _t_roll)
	await _test("head bump under a low ceiling stops the rise", _t_head_bump)
	await _test("fuzzed input never embeds the player in geometry", _t_fuzz)
	print("\n%d passed, %d failed" % [_passes, _failures.size()])
	for f in _failures:
		print("  FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)


# --------------------------------------------------------------------------
# Harness
# --------------------------------------------------------------------------

func _test(name: String, fn: Callable) -> void:
	_setup()
	await physics_frame
	var err: String = await fn.call()
	_release_all()
	if err.is_empty():
		_passes += 1
		print("PASS  ", name)
	else:
		_failures.append("%s: %s" % [name, err])
		print("FAIL  ", name, " — ", err)
	_world.queue_free()
	await physics_frame


func _setup() -> void:
	_world = Node2D.new()
	root.add_child(_world)
	_player = PlayerScene.instantiate()
	_world.add_child(_player)
	_seen_states.clear()
	_player.state_changed.connect(func(_o: int, n: int) -> void: _seen_states[n] = true)


func _block(x: float, y: float, w: float, h: float, wall_run := false) -> void:
	var b: RooftopSolid = RoofScene.instantiate()
	b.position = Vector2(x, y)
	_world.add_child(b)
	b.size = Vector2(w, h)
	b.wall_run = wall_run


func _place(p: Vector2) -> void:
	_player.respawn(p)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _hold(action: StringName) -> void:
	Input.action_press(action)


func _release(action: StringName) -> void:
	Input.action_release(action)


func _tap(action: StringName, frames := 1) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)


func _release_all() -> void:
	for a in [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"slide", &"pulse"]:
		Input.action_release(a)


func _settle() -> void:
	await _frames(20)


func _saw(s: PlayerController.State) -> bool:
	return _seen_states.has(s)


# --------------------------------------------------------------------------
# Tests (return "" on success, or a failure message)
# --------------------------------------------------------------------------

func _t_run() -> String:
	_block(-200, 0, 4000, 200)
	_place(Vector2(0, 0))
	await _settle()
	_hold(&"move_right")
	var t95 := -1.0
	for i in 60:
		await physics_frame
		if t95 < 0.0 and _player.velocity.x >= 0.95 * _player.tuning.max_run_speed:
			t95 = float(i + 1) / 60.0
	if t95 < 0.0 or t95 > 0.2:
		return "took %.2fs to reach 95%% speed" % t95
	if absf(_player.velocity.x - _player.tuning.max_run_speed) > 1.0:
		return "top speed %.1f" % _player.velocity.x
	_release(&"move_right")
	await _frames(12)
	if absf(_player.velocity.x) > 1.0:
		return "did not stop within 0.2s (vx %.1f)" % _player.velocity.x
	return ""


func _t_jump() -> String:
	_block(-200, 0, 800, 200)
	_place(Vector2(0, 0))
	await _settle()
	var start_y := _player.global_position.y
	_hold(&"jump")
	var peak := start_y
	for i in 60:
		await physics_frame
		peak = minf(peak, _player.global_position.y)
	_release(&"jump")
	var full := start_y - peak
	await _frames(60)
	await _tap(&"jump", 2)
	peak = _player.global_position.y
	for i in 40:
		await physics_frame
		peak = minf(peak, _player.global_position.y)
	var short := start_y - peak
	var target := _player.tuning.jump_height
	if full < target * 0.9 or full > target * 1.25:
		return "full jump %.0fpx (target %.0f)" % [full, target]
	if short > full * 0.55:
		return "tap jump %.0fpx is not much lower than full %.0fpx" % [short, full]
	return ""


func _t_coyote() -> String:
	_block(-400, 0, 400, 200)
	_place(Vector2(-60, 0))
	await _settle()
	_hold(&"move_right")
	while _player.is_on_floor():
		await physics_frame
	await _frames(4)  # ~0.067s after leaving the ledge
	await _tap(&"jump", 3)
	if _player.velocity.y > -300.0:
		return "no jump after walking off ledge (vy %.0f)" % _player.velocity.y
	return ""


func _t_buffer() -> String:
	_block(-200, 0, 800, 200)
	_place(Vector2(0, -200))
	# Press jump while still falling, a few frames before touching down.
	while _player.global_position.y < -30.0:
		await physics_frame
	_hold(&"jump")  # Pressed ~3 frames before touchdown, held through it.
	await _frames(8)
	if _player.velocity.y > -300.0:
		return "buffered jump did not fire on landing (vy %.0f)" % _player.velocity.y
	return ""


func _t_slide() -> String:
	_block(-200, 0, 2000, 200)
	_block(500, -304, 300, 260)  # Bottom edge 44px above the floor.
	_place(Vector2(0, 0))
	await _settle()
	_hold(&"move_right")
	while _player.global_position.x < 360.0:
		await physics_frame
	await _tap(&"slide", 2)
	await _frames(80)
	if _player.global_position.x < 820.0:
		return "stuck at x=%.0f state=%s" % [_player.global_position.x, PlayerController.State.keys()[_player.state]]
	if not _saw(PlayerController.State.SLIDE):
		return "never slid"
	await _frames(30)
	if _player.state != PlayerController.State.GROUND:
		return "did not return to standing (state %s)" % PlayerController.State.keys()[_player.state]
	return ""


func _t_slide_jump() -> String:
	_block(-200, 0, 3000, 200)
	_place(Vector2(0, 0))
	await _settle()
	_hold(&"move_right")
	await _frames(40)
	await _tap(&"slide", 2)
	await _frames(3)
	await _tap(&"jump", 2)
	await _frames(2)
	var vx := _player.velocity.x
	if vx < _player.tuning.max_run_speed * 1.15:
		return "slide-jump speed %.0f not above run speed" % vx
	return ""


func _t_vault() -> String:
	_block(-200, 0, 2000, 200)
	_block(500, -45, 50, 45)
	_place(Vector2(0, 0))
	await _settle()
	_hold(&"move_right")
	await _frames(100)
	if _player.global_position.x < 650.0:
		return "blocked at x=%.0f" % _player.global_position.x
	if not _saw(PlayerController.State.VAULT):
		return "crossed without vaulting"
	return ""


func _t_wall_run() -> String:
	_block(-200, 0, 900, 300)
	_block(700, -290, 400, 590, true)
	_place(Vector2(200, 0))
	await _settle()
	_hold(&"move_right")
	while _player.global_position.x < 610.0:
		await physics_frame
	await _tap(&"jump", 8)
	var on_roof := false
	for i in 90:
		await physics_frame
		if _player.is_on_floor() and _player.global_position.y < -280.0:
			on_roof = true
			break
	if not _saw(PlayerController.State.WALL_RUN):
		return "never wall-ran"
	if not on_roof:
		return "did not reach the roof (y=%.0f, state %s)" % [_player.global_position.y, PlayerController.State.keys()[_player.state]]
	return ""


func _t_wall_jump() -> String:
	_block(-300, 0, 1000, 300)
	_block(0, -900, 80, 780)      # left wall, bottom 120 above floor
	_block(200, -560, 400, 560)   # right wall (120px gap)
	_place(Vector2(140, 0))
	await _settle()
	var dir := 1
	_hold(&"move_right")
	await _tap(&"jump", 10)
	for i in 14:
		await _frames(8)
		# Press toward the wall we're on, then jump off it.
		_release(&"move_right" if dir == 1 else &"move_left")
		_hold(&"move_left" if dir == 1 else &"move_right")
		dir = -dir
		await _tap(&"jump", 6)
		if _player.global_position.y < -560.0:
			break
	await _frames(40)
	if not _saw(PlayerController.State.WALL_SLIDE) and not _seen_states.is_empty() and _player.global_position.y > -300.0:
		return "never wall-slid"
	if _player.global_position.y > -400.0:
		return "only climbed to y=%.0f" % _player.global_position.y
	return ""


func _t_ledge() -> String:
	_block(-200, 0, 900, 300)
	_block(500, -200, 400, 500)  # 200px: higher than a jump.
	_place(Vector2(300, 0))
	await _settle()
	_hold(&"move_right")
	await _frames(10)
	await _tap(&"jump", 20)
	await _frames(80)
	if not _saw(PlayerController.State.LEDGE_HANG) and not _saw(PlayerController.State.LEDGE_CLIMB):
		return "never grabbed the ledge (y=%.0f)" % _player.global_position.y
	if _player.global_position.y > -195.0:
		return "not on top (y=%.0f)" % _player.global_position.y
	return ""


func _t_roll() -> String:
	_block(-200, 0, 2000, 300)
	_place(Vector2(0, -600))
	_hold(&"move_right")
	await _frames(90)
	if not _saw(PlayerController.State.ROLL):
		return "no roll after a %dpx drop" % 600
	return ""


func _t_head_bump() -> String:
	_block(-200, 0, 800, 200)
	_block(-100, -220, 400, 40)  # Ceiling 220 above the floor (head top hits at ~138 rise).
	_place(Vector2(100, 0))
	await _settle()
	var bumped := [false]
	_player.head_bumped.connect(func() -> void: bumped[0] = true)
	_hold(&"jump")
	await _frames(40)
	_release(&"jump")
	if not bumped[0]:
		return "no head_bumped signal"
	var top := _player.global_position.y - PlayerController.STAND_SIZE.y
	if top < -221.0:
		return "body top went into the ceiling (top %.0f)" % top
	await _frames(40)
	if not _player.is_on_floor():
		return "did not fall back down"
	return ""


func _t_fuzz() -> String:
	# Random input across a small obstacle course; the player must never end
	# up overlapping solid geometry while standing.
	_block(-400, 0, 3000, 300)
	_block(300, -150, 60, 40)
	_block(600, -300, 200, 256)
	_block(900, -200, 300, 500, true)
	_block(1300, -600, 80, 520)
	_block(1500, -400, 300, 700)
	_block(1900, -60, 300, 16)
	_place(Vector2(0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var actions := [&"move_left", &"move_right", &"jump", &"slide", &"move_up", &"move_down"]
	var embedded := 0
	for i in 60 * 40:
		if i % 7 == 0:
			for a in actions:
				if rng.randf() < 0.3:
					Input.action_press(a)
				else:
					Input.action_release(a)
		await physics_frame
		if _player.state == PlayerController.State.LEDGE_HANG or _player.state == PlayerController.State.LEDGE_CLIMB:
			continue
		var q := PhysicsShapeQueryParameters2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(20, 26)
		q.shape = shape
		q.transform = Transform2D(0.0, _player.global_position + Vector2(0, -16))
		q.collision_mask = 1
		if not _player.get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty():
			embedded += 1
			if embedded > 3:
				return "embedded at %s (state %s)" % [_player.global_position, PlayerController.State.keys()[_player.state]]
		else:
			embedded = 0
		if _player.global_position.y > 2000.0:
			_place(Vector2(0, 0))
	return ""
