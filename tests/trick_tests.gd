extends SceneTree
## Headless trick-system tests.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/trick_tests.gd

const PlayerScene := preload("res://scenes/player/player.tscn")
const RoofScene := preload("res://scenes/levels/pieces/rooftop.tscn")

var _world: Node2D
var _player: PlayerController
var _fails: PackedStringArray = []
var _passes: int = 0
var _tricks: Array = []


func _init() -> void:
	Store.unlock_all = true  # Mechanics, not the economy.
	# These tests drive the classic controls.
	GameSettings.load_settings()
	GameSettings.control_scheme = "swipe"
	GameSettings.apply()
	_run.call_deferred()


func _run() -> void:
	await _test("speed vault clears a tall barrier on UP", _t_speed_vault)
	await _test("wrong gesture does nothing", _t_wrong_gesture)
	await _test("dive roll passes through a window in a wall on DOWN", _t_dive)
	await _test("bar swing crosses a gap too wide to jump", _t_bar_swing)
	await _test("missing a mandatory trick repositions without damage", _t_soft_fail)
	await _test("rail grind exits at grind speed", _t_grind)
	await _test("wall flip lands on top of a tall block", _t_wall_flip)
	print("\n%d passed, %d failed" % [_passes, _fails.size()])
	for f in _fails:
		print("  FAIL: ", f)
	quit(0 if _fails.is_empty() else 1)


func _test(name: String, fn: Callable) -> void:
	_world = Node2D.new()
	root.add_child(_world)
	_player = PlayerScene.instantiate()
	_world.add_child(_player)
	_tricks.clear()
	_player.trick_performed.connect(func(n: String) -> void: _tricks.append(n))
	await physics_frame
	var err: String = await fn.call()
	for a in [&"move_left", &"move_right", &"jump", &"slide", &"move_down"]:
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


func _zone(at: Vector2, trick: TrickZone.Trick, span: Vector2, mandatory := false) -> TrickZone:
	var z := TrickZone.new()
	z.trick = trick
	z.span = span
	z.mandatory = mandatory
	z.position = at
	_world.add_child(z)
	return z


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## Run right from x0 and press `action` once the player is `before` px from `x`.
func _run_and_press(x0: float, y: float, x: float, before: float, action: StringName, frames: int) -> void:
	_player.respawn(Vector2(x0, y))
	await _frames(15)
	Input.action_press(&"move_right")
	var pressed := false
	for i in frames:
		await physics_frame
		if not pressed and _player.global_position.x >= x - before:
			Input.action_press(action)
			pressed = true
		elif pressed:
			Input.action_release(action)


func _t_speed_vault() -> String:
	_block(-400, 0, 1600, 200)
	_block(400, -110, 40, 110)
	_zone(Vector2(300, 0), TrickZone.Trick.SPEED_VAULT, Vector2(200, 110))
	await _run_and_press(0, 0, 300, 40, &"jump", 90)
	if _tricks.is_empty():
		return "no trick performed"
	if _player.global_position.x < 520.0:
		return "did not clear the barrier (x=%.0f)" % _player.global_position.x
	return ""


func _t_wrong_gesture() -> String:
	_block(-400, 0, 1600, 200)
	_zone(Vector2(300, 0), TrickZone.Trick.SPEED_VAULT, Vector2(200, 110))
	await _run_and_press(0, 0, 300, 40, &"slide", 60)
	return "" if _tricks.is_empty() else "trick fired on the wrong gesture"


func _t_dive() -> String:
	_block(-400, 0, 1600, 200)
	_block(500, -60, 60, 60)     # Below the window.
	_block(500, -600, 60, 490)   # Above the window (opening y -110..-60).
	_zone(Vector2(350, 0), TrickZone.Trick.DIVE_ROLL, Vector2(300, 85), true)
	await _run_and_press(0, 0, 350, 40, &"slide", 100)
	if _tricks.is_empty():
		return "no trick performed"
	if _player.global_position.x < 600.0:
		return "did not get through the wall (x=%.0f)" % _player.global_position.x
	return ""


func _t_bar_swing() -> String:
	_block(-600, 0, 800, 300)       # Take-off roof ends at x=200.
	_block(760, 0, 800, 300)        # 560 px gap.
	_zone(Vector2(190, 0), TrickZone.Trick.BAR_SWING, Vector2(420, 0), true)
	await _run_and_press(-200, 0, 190, 30, &"slide", 150)
	if _tricks.is_empty():
		return "no trick performed"
	if not _player.is_on_floor() or _player.global_position.x < 760.0:
		return "did not land across (pos %s)" % _player.global_position.round()
	return ""


func _t_soft_fail() -> String:
	_block(-600, 0, 800, 300)
	_block(760, 0, 800, 300)
	var z := _zone(Vector2(190, 0), TrickZone.Trick.BAR_SWING, Vector2(420, 0), true)
	_player.respawn(Vector2(-200, 0))
	await _frames(70)
	var hp := _player.health.hp
	Input.action_press(&"move_right")
	var repositioned := false
	for i in 200:
		await physics_frame
		if _player.global_position.y > 400.0:
			return "fell past the catch (no soft fail)"
		if i > 30 and _player.global_position.x < 0.0 and _player.global_position.y < 50.0:
			repositioned = true
			break
	if not repositioned:
		return "not put back before the spot (pos %s)" % _player.global_position.round()
	if _player.health.hp != hp:
		return "soft fail cost health"
	return ""


func _t_grind() -> String:
	_block(-400, 0, 400, 200)
	_block(0, 0, 600, 20)   # The rail.
	_block(600, 0, 1200, 200)
	_zone(Vector2(20, 0), TrickZone.Trick.RAIL_GRIND, Vector2(500, 0))
	await _run_and_press(-300, 0, 20, 40, &"slide", 75)
	if _tricks.is_empty():
		return "no trick performed"
	await _frames(1)
	if absf(_player.velocity.x) < 600.0 and _player.state != PlayerController.State.TRICK:
		return "exit speed %.0f" % _player.velocity.x
	return ""


func _t_wall_flip() -> String:
	_block(-400, 0, 1600, 200)
	_block(320, -230, 300, 230)  # Too tall to jump onto.
	_zone(Vector2(170, 0), TrickZone.Trick.WALL_FLIP, Vector2(190, 230))
	await _run_and_press(-100, 0, 170, 40, &"jump", 50)
	var on_top := false
	for i in 40:
		await physics_frame
		if _player.is_on_floor() and _player.global_position.y <= -225.0:
			on_top = true
	if _tricks.is_empty():
		return "no trick performed"
	if not on_top:
		return "never stood on top (y=%.0f)" % _player.global_position.y
	return ""
