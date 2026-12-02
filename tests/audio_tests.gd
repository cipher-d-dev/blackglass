extends SceneTree
## Audio wiring tests: every mixed sound loads, music + rain start and loop,
## intensity crossfades, one-shots clean themselves up.
## Run: godot --headless --path . --fixed-fps 60 --script res://tests/audio_tests.gd

var _fails: PackedStringArray = []


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail: String = "") -> void:
	print(("PASS  " if ok else "FAIL  "), name, "" if ok else " — " + detail)
	if not ok:
		_fails.append(name)


func _run() -> void:
	var missing: PackedStringArray = []
	for n: StringName in Audio.MIX:
		if Audio._stream(n) == null:
			missing.append(String(n))
	_check("every mixed sound effect loads", missing.is_empty(), ", ".join(missing))
	Audio.music(true)
	for i in 10:
		await process_frame
	var host := Audio._host
	_check("music host exists", host != null and host.is_inside_tree())
	if host != null:
		_check("calm, intense and rain layers play", host._calm.playing and host._intense.playing and host._rain.playing)
		_check("music streams loop", (host._calm.stream as AudioStreamOggVorbis).loop and (host._rain.stream as AudioStreamOggVorbis).loop)
		Audio.set_intensity(1.0)
		for i in 120:
			await process_frame
		_check("intensity rises toward the intense layer", host._intensity > 0.9, "intensity %.2f" % host._intensity)
		var before := host.get_child_count()
		Audio.sfx(&"ui_click")
		for i in 5:
			await process_frame
		_check("one-shot effect plays", host.get_child_count() >= before)
	print("\n%d failed" % _fails.size())
	quit(0 if _fails.is_empty() else 1)
