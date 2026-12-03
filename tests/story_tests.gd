extends SceneTree
## Story sequence tests: opening plays + hands into Level 1, skip works,
## the level intro gives control back, the ending plays and shows results.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/story_tests.gd

const OPENING := "res://scenes/cinematics/opening.tscn"
const LEVEL := "res://scenes/levels/level_01_rooftops.tscn"

var _fails: PackedStringArray = []
var _passes: int = 0


func _init() -> void:
	# These tests drive the classic controls.
	GameSettings.load_settings()
	GameSettings.control_scheme = "swipe"
	GameSettings.apply()
	_run.call_deferred()


func _check(name: String, err: String) -> void:
	if err.is_empty():
		_passes += 1
		print("PASS  ", name)
	else:
		_fails.append("%s: %s" % [name, err])
		print("FAIL  ", name, " — ", err)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _load(path: String) -> Node:
	if current_scene != null:
		current_scene.queue_free()
		await process_frame
	var n: Node = (load(path) as PackedScene).instantiate()
	root.add_child(n)
	current_scene = n
	return n


func _wait_for_scene(path: String, max_frames: int) -> bool:
	for i in max_frames:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			return true
	return false


func _run() -> void:
	# 1. Opening plays through on its own and hands into Level 1 with the intro.
	await _load(OPENING)
	var ok := await _wait_for_scene(LEVEL, 60 * 70)
	_check("opening plays to the end and loads Level 1", "" if ok else "still in %s" % (current_scene.scene_file_path if current_scene else "nothing"))
	if ok:
		var lvl := current_scene as Level
		await _frames(5)
		var p := lvl.player
		var intro_running := not p.input_enabled
		await _frames(60)
		intro_running = intro_running and p.scripted_input_x > 0.0
		await _frames(60 * 4)
		_check("level intro runs in, then hands control back",
			"" if (intro_running and p.input_enabled and lvl.running) else "intro=%s input=%s running=%s" % [intro_running, p.input_enabled, lvl.running])

	# 2. Skip: holding a key for the skip time jumps straight to the level.
	await _load(OPENING)
	await _frames(30)
	var ui := current_scene.get("ui") as CinematicUI
	if ui != null:
		ui.skip()
	ok = await _wait_for_scene(LEVEL, 60 * 3)
	_check("skipping the opening goes straight to Level 1", "" if ok else "skip did not load the level")

	# 3. Ending: finish the level and check screens + results.
	var lvl2 := await _load(LEVEL) as Level
	var ending := lvl2.get_node("Ending") as EndingSequence
	ending.auto_continue = true
	await _frames(5)
	lvl2.player.respawn(Vector2(15400, -420))
	lvl2.finish()
	for i in 60 * 20:
		await process_frame
		if ending.finished:
			break
	var screens_on := true
	for path in ending.screens:
		var b := ending.get_node(path) as Billboard
		if b == null or b.mode != 0 or not b.show_silhouette:
			screens_on = false
	_check("ending switches screens to wanted notices and finishes",
		"" if (ending.finished and screens_on) else "finished=%s screens=%s" % [ending.finished, screens_on])
	_check("Castro stops near the end point", "" if absf(lvl2.player.global_position.x - ending.stop_x) < 120.0 else "x=%.0f" % lvl2.player.global_position.x)

	print("\n%d passed, %d failed" % [_passes, _fails.size()])
	for f in _fails:
		print("  FAIL: ", f)
	quit(0 if _fails.is_empty() else 1)
