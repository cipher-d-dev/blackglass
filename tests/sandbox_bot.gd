extends SceneTree
## Plays the movement sandbox start to finish with scripted inputs, to prove
## the course is completable (and to record demo footage with --write-movie).
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/sandbox_bot.gd
## Exit code 0 = reached the finish.

const TIMEOUT_FRAMES := 60 * 60

var _level: Level
var _p: PlayerController
var _dir: int = 1
var _jump_frames: int = 0
var _finished: bool = false
var _log_states: Dictionary = {}


func _init() -> void:
	# These tests drive the classic controls.
	GameSettings.load_settings()
	GameSettings.control_scheme = "swipe"
	GameSettings.apply()
	var scene: PackedScene = load("res://scenes/levels/movement_sandbox.tscn")
	_level = scene.instantiate()
	root.add_child(_level)
	_p = _level.get_node("Player")
	if OS.get_cmdline_user_args().has("clean"):
		# Recording mode: hide dev overlays.
		(_level.get_node("Debug") as DebugOverlay).start_visible = false
		(_level.get_node("HUD/Touch") as Control).set_script(null)
		_level.get_node("HUD/Touch").queue_free()
	_level.run_finished.connect(func(t: float) -> void:
		_finished = true
		print("FINISHED in %.2fs" % t))
	_p.state_changed.connect(func(_o: int, n: int) -> void: _log_states[PlayerController.State.keys()[n]] = true)
	_drive.call_deferred()


func _set_dir(d: int) -> void:
	_dir = d
	Input.action_release(&"move_left")
	Input.action_release(&"move_right")
	if d > 0:
		Input.action_press(&"move_right")
	elif d < 0:
		Input.action_press(&"move_left")


func _jump(hold: int) -> void:
	Input.action_press(&"jump")
	_jump_frames = hold


func _slide() -> void:
	Input.action_press(&"slide")
	await physics_frame
	Input.action_release(&"slide")


func _drive() -> void:
	for i in 20:
		await physics_frame
	_set_dir(1)
	var done := {}
	var deaths := 0
	for frame in TIMEOUT_FRAMES:
		await physics_frame
		if _jump_frames > 0:
			_jump_frames -= 1
			if _jump_frames == 0:
				Input.action_release(&"jump")
		if _finished:
			break
		var x := _p.global_position.x
		var y := _p.global_position.y
		if _p.global_position.y > _level.kill_y - 5.0:
			deaths += 1
		var st := _p.state
		var grounded := st == PlayerController.State.GROUND

		# Section triggers (each fires once, keyed by name).
		if grounded and x > 940 and x < 1000 and not done.has("gap"):
			done["gap"] = true; _jump(14)
		elif grounded and x > 1490 and x < 1580 and y > -20 and not done.has("step"):
			done["step"] = true; _jump(14)
		elif grounded and x > 2140 and x < 2230 and not done.has("slide"):
			done["slide"] = true; _slide()
		elif grounded and x > 2925 and y > -120 and x < 3000 and not done.has("wallrun"):
			done["wallrun"] = true; _jump(10)
		elif grounded and x > 3830 and x < 3895 and y > -110 and not done.has("shaft"):
			done["shaft"] = true; _jump(10)
		# Shaft: wall-jump between ShaftLeft (right face x=3780) and ShaftRight (left face x=3900).
		elif x > 3700 and x < 3920 and y > -600 and y < -60:
			if st == PlayerController.State.WALL_SLIDE or (st == PlayerController.State.AIR and _p.velocity.y > -150 and _p._wall_near() != 0):
				var wall := _p.wall_dir if st == PlayerController.State.WALL_SLIDE else _p._wall_near()
				if _jump_frames == 0:
					_jump(10)
					_set_dir(-wall)
			elif st == PlayerController.State.AIR and y < -470:
				_set_dir(1)
		elif grounded and x > 4400 and x < 4450 and y < -500 and not done.has("slidejump"):
			done["slidejump"] = true; _slide()
		elif st == PlayerController.State.SLIDE and x > 4505 and x < 4545 and not done.has("sj_jump"):
			done["sj_jump"] = true; _jump(24)
		elif grounded and x > 5215 and x < 5260 and y < -500 and not done.has("ledge"):
			done["ledge"] = true; _jump(16)
		if _dir != 1 and (x > 3925 or y < -560):
			_set_dir(1)
	for a in [&"move_left", &"move_right", &"jump", &"slide"]:
		Input.action_release(a)
	print("states seen: ", _log_states.keys())
	print("final position: ", _p.global_position.round(), "  falls: ", deaths)
	quit(0 if _finished else 1)
