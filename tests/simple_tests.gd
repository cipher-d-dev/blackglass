extends SceneTree
## Simple (auto-run) controls. Run:
## godot --headless --path . --fixed-fps 60 --script res://tests/simple_tests.gd

const LEVEL := "res://scenes/levels/level_01_rooftops.tscn"

var _fails: PackedStringArray = []
var _passes: int = 0


func _init() -> void:
	GameSettings.load_settings()
	GameSettings.control_scheme = "simple"
	GameSettings.apply()
	_run.call_deferred()


func _check(name: String, ok: bool, err: String = "") -> void:
	if ok:
		_passes += 1
		print("PASS  ", name)
	else:
		_fails.append(name + ": " + err)
		print("FAIL  ", name, " — ", err)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	var lvl := (load(LEVEL) as PackedScene).instantiate() as Level
	root.add_child(lvl)
	await _frames(5)
	var p := lvl.player
	var x0 := p.global_position.x
	await _frames(60)
	_check("runs forward with no input", p.global_position.x - x0 > 150.0, "moved %.0f" % (p.global_position.x - x0))
	Input.action_press(&"move_left")
	await _frames(20)
	_check("holding left still runs right", p.velocity.x > 100.0, "vx %.0f" % p.velocity.x)
	Input.action_release(&"move_left")
	# A tap of jump gives the same full jump as a long hold.
	await _frames(30)
	var y0 := p.global_position.y
	var top := y0
	Input.action_press(&"jump")
	await _frames(2)
	Input.action_release(&"jump")
	for i in 60:
		await physics_frame
		top = minf(top, p.global_position.y)
	_check("a quick tap still gives a full jump", y0 - top > 100.0, "rise %.0f" % (y0 - top))
	# Touch: the left half of the screen is not a run zone in simple mode.
	var tc := lvl.find_children("*", "TouchControls", true, false)
	if tc.size() > 0:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = Vector2(100, 500)
		ev.pressed = true
		(tc[0] as Node)._input(ev)
		_check("touch on the left doesn't press move_left", not Input.is_action_pressed(&"move_left"))
		ev.pressed = false
		(tc[0] as Node)._input(ev)
	print("%d passed, %d failed" % [_passes, _fails.size()])
	for f in _fails:
		print("  FAIL: ", f)
	quit(1 if _fails.size() > 0 else 0)
