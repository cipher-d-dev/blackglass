extends SceneTree
## Plays Level 1 along the main route with scripted inputs to prove it can be
## completed. Also used to record footage (--write-movie ... -- clean).
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/level01_bot.gd
## Exit code 0 = finished.

const SCENE := "res://scenes/levels/level_01_rooftops.tscn"
const TIMEOUT_FRAMES := 60 * 240

## name, x_min, x_max, floor_y, action ("jump"/"slide"/"slidejump"), jump hold frames
## name, x_min, x_max, floor_y, action ("jump" / "slide"), jump hold frames, any_state
const TRIGGERS: Array = [
	["s1_gap", 1030, 1080, 0, "jump", 14, false],
	["s1_dive", 1330, 1400, 0, "slide", 0, false],
	["s1_step", 1790, 1840, 0, "jump", 20, false],
	["s1_drop", 2330, 2380, -100, "jump", 12, false],
	["s1_slide", 2860, 2900, 60, "slide", 0, false],
	["s1_gap2", 3320, 3350, 60, "jump", 14, false],
	["s2_gap", 4330, 4370, 40, "jump", 14, false],
	["s2_vault", 4610, 4660, 0, "jump", 14, false],
	["s2_gap2", 5050, 5090, 0, "jump", 16, false],
	["s3_station", 5890, 5930, -40, "jump", 22, false],
	["s3_gantry", 6550, 6590, -160, "slide", 0, false],
	["s3_gap", 6935, 6965, -160, "jump", 22, false],
	["s3_grind", 7280, 7310, -160, "slide", 0, true],
	["s3_gap2", 7760, 7830, -160, "jump", 20, false],
	["s3_fallback", 8470, 8520, 120, "jump", 10, false],
	["s4_shaft", 9120, 9150, -160, "jump", 12, false],
	["s5_vault", 10560, 10600, -620, "jump", 14, false],
	["s5_vent", 10820, 10850, -620, "jump", 20, false],
	["s5_cover", 11070, 11100, -620, "jump", 20, false],
	["s5_gap", 11330, 11370, -620, "jump", 14, false],
	["s6_beam", 11760, 11800, -480, "slide", 0, false],
	["s6_gap1", 12010, 12050, -480, "jump", 14, false],
	["s6_gap2", 12790, 12830, -360, "jump", 14, false],
	["s6_swing", 13650, 13720, -220, "slide", 0, false],
	["s7_flip", 14500, 14560, -220, "jump", 10, false],
	["s7_wall", 14860, 14895, -450, "jump", 14, false],
]

var _level: Level
var _p: PlayerController
var _jump_frames: int = 0
var _finished: bool = false
var _states: Dictionary = {}
var _pending_jump_after_slide: int = 0


func _init() -> void:
	# These tests drive the classic controls.
	GameSettings.load_settings()
	GameSettings.control_scheme = "swipe"
	GameSettings.apply()
	_level = (load(SCENE) as PackedScene).instantiate()
	root.add_child(_level)
	_p = _level.get_node("Player")
	if OS.get_cmdline_user_args().has("clean"):
		_level.get_node("HUD/Touch").queue_free()
	_level.run_finished.connect(func(t: float) -> void:
		_finished = true
		print("FINISHED in %.2fs, data %d/%d, tricks %d" % [t, _level.shards_collected, _level.shards_total, _level.tricks_performed]))
	_p.trick_performed.connect(func(n: String) -> void: print("  trick: ", n, " at x=", int(_p.global_position.x)))
	_p.hurt.connect(func(hp: int) -> void: print("  hurt at x=", int(_p.global_position.x), " hp=", hp))
	_p.state_changed.connect(func(_o: int, n: int) -> void: _states[PlayerController.State.keys()[n]] = true)
	_drive.call_deferred()


func _hold_dir(d: int) -> void:
	Input.action_release(&"move_left")
	Input.action_release(&"move_right")
	if d > 0:
		Input.action_press(&"move_right")
	elif d < 0:
		Input.action_press(&"move_left")


func _jump(hold: int) -> void:
	Input.action_press(&"jump")
	_jump_frames = hold


func _drive() -> void:
	for i in 20:
		await physics_frame
	_hold_dir(1)
	var done := {}
	var respawns := 0
	var last_pos := _p.global_position
	_p.respawned.connect(func() -> void:
		respawns += 1
		# Re-arm triggers ahead of the respawn point.
		for t: Array in TRIGGERS:
			if float(t[1]) > _p.global_position.x:
				done.erase(t[0]))
	for frame in TIMEOUT_FRAMES:
		await physics_frame
		if Input.is_action_pressed(&"slide"):
			Input.action_release(&"slide")
		if _jump_frames > 0:
			_jump_frames -= 1
			if _jump_frames == 0:
				Input.action_release(&"jump")
		if _finished:
			break
		var x := _p.global_position.x
		var y := _p.global_position.y
		var st := _p.state
		var grounded := st == PlayerController.State.GROUND or st == PlayerController.State.SLIDE or st == PlayerController.State.ROLL

		if _pending_jump_after_slide > 0:
			_pending_jump_after_slide -= 1
			if _pending_jump_after_slide == 0:
				_jump(24)

		for t: Array in TRIGGERS:
			var name: String = t[0]
			if done.has(name) or (not grounded and not bool(t[6])):
				continue
			if x >= float(t[1]) and x <= float(t[2]) and absf(y - float(t[3])) < 12.0:
				done[name] = true
				match String(t[4]):
					"jump": _jump(int(t[5]))
					"slide": Input.action_press(&"slide")
					"slidejump":
						Input.action_press(&"slide")
						_pending_jump_after_slide = 15

		# Pulse anything dangerous that gets close (drones, bolts, the hunter).
		var pulse := _p.get_node(^"Pulse") as PulseAbility
		if pulse.is_ready():
			for n in get_nodes_in_group(PulseAbility.TARGET_GROUP):
				var t2 := n as Node2D
				if t2 != null and t2.is_visible_in_tree() and t2.global_position.distance_to(pulse.global_position) < 170.0:
					Input.action_press(&"pulse")
					break
		elif Input.is_action_pressed(&"pulse"):
			Input.action_release(&"pulse")

		# Wall-jump shaft between S4_ShaftLeft (face x=9080) and S4_Tower (face x=9200).
		if x > 9060 and x < 9215 and y < -170 and y > -720:
			var on_wall := st == PlayerController.State.WALL_SLIDE
			var near := _p._wall_near()
			if (on_wall or (st == PlayerController.State.AIR and _p.velocity.y > -150 and near != 0)) and _jump_frames == 0:
				var wall := _p.wall_dir if on_wall else near
				_jump(10)
				_hold_dir(-wall)
			elif st == PlayerController.State.AIR and y < -600:
				_hold_dir(1)
		elif x >= 9215 or y <= -700:
			_hold_dir(1)

		if frame % 600 == 0 and frame > 0:
			if _p.global_position.distance_to(last_pos) < 20.0:
				print("STUCK at ", _p.global_position.round(), " state ", PlayerController.State.keys()[st])
				break
			last_pos = _p.global_position

	for a in [&"move_left", &"move_right", &"jump", &"slide"]:
		Input.action_release(a)
	print("states: ", _states.keys())
	print("final: ", _p.global_position.round(), "  respawns: ", respawns, "  hp: ", _p.health.hp, "  tricks: ", _level.tricks_performed, "  triggers fired: ", done.size(), "/", TRIGGERS.size())
	quit(0 if _finished else 1)
