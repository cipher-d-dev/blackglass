extends SceneTree
## Touch input tests: swipe scheme (run zones, swipe up/down, tap) and the
## buttons scheme. Feeds synthetic touch events straight into TouchControls.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/touch_tests.gd

var _tc: TouchControls
var _fails: PackedStringArray = []
var _passes: int = 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail: String = "") -> void:
	if ok:
		_passes += 1
		print("PASS  ", name)
	else:
		_fails.append(name)
		print("FAIL  ", name, " — ", detail)


func _touch(i: int, p: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = pressed
	_tc._input(e)


func _drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	_tc._input(e)


func _frames(n: int) -> void:
	for k in n:
		await process_frame


func _run() -> void:
	GameSettings.load_settings()
	GameSettings.control_scheme = "swipe"
	_tc = TouchControls.new()
	_tc.force_visible = true
	root.add_child(_tc)
	_tc.size = Vector2(1280, 720)
	_tc.refresh_scheme()
	await _frames(2)

	# Run zones.
	_touch(0, Vector2(100, 600), true)
	_check("outer-left hold runs left", Input.is_action_pressed(&"move_left") and not Input.is_action_pressed(&"move_right"))
	_drag(0, Vector2(450, 600))
	_check("sliding the thumb inward turns to the right", Input.is_action_pressed(&"move_right") and not Input.is_action_pressed(&"move_left"))
	_touch(0, Vector2(450, 600), false)
	_check("lifting the thumb stops running", not Input.is_action_pressed(&"move_right") and not Input.is_action_pressed(&"move_left"))

	# Swipe up = jump, held while the finger stays down.
	_touch(1, Vector2(1000, 500), true)
	_drag(1, Vector2(1005, 470))
	_check("small drag does not jump yet", not Input.is_action_pressed(&"jump"))
	_drag(1, Vector2(1010, 440))
	_check("swipe up presses jump", Input.is_action_pressed(&"jump"))
	await _frames(5)
	_check("jump stays held while the finger is down", Input.is_action_pressed(&"jump"))
	_touch(1, Vector2(1010, 440), false)
	_check("lifting releases jump (short hop)", not Input.is_action_pressed(&"jump"))

	# Swipe down = slide (one press).
	_touch(2, Vector2(1000, 400), true)
	_drag(2, Vector2(998, 450))
	_check("swipe down presses slide", Input.is_action_pressed(&"slide"))
	await _frames(4)
	_check("slide is released automatically", not Input.is_action_pressed(&"slide"))
	_touch(2, Vector2(998, 450), false)

	# Tap = pulse.
	_touch(3, Vector2(1100, 300), true)
	_touch(3, Vector2(1102, 302), false)
	_check("tap presses pulse", Input.is_action_pressed(&"pulse"))
	await _frames(4)
	_check("pulse is released automatically", not Input.is_action_pressed(&"pulse"))

	# Running and jumping at the same time (two thumbs).
	_touch(4, Vector2(450, 600), true)
	_touch(5, Vector2(1000, 500), true)
	_drag(5, Vector2(1000, 440))
	_check("two thumbs: run right + jump together", Input.is_action_pressed(&"move_right") and Input.is_action_pressed(&"jump"))
	_touch(4, Vector2(450, 600), false)
	_touch(5, Vector2(1000, 440), false)

	# Buttons scheme.
	GameSettings.control_scheme = "buttons"
	_tc.refresh_scheme()
	var jump_center := Vector2(1280 - 120, 720 - 120)
	_touch(6, jump_center, true)
	_check("buttons scheme: jump button presses jump", Input.is_action_pressed(&"jump"))
	_touch(6, jump_center, false)
	_check("buttons scheme: releasing the button releases jump", not Input.is_action_pressed(&"jump"))
	GameSettings.control_scheme = "swipe"

	print("\n%d passed, %d failed" % [_passes, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
