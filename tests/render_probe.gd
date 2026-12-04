extends SceneTree
## Render cost by layer. Loads a level, puts Kael at x (and lets the game
## run so enemies act), then times frames with each top-level node hidden
## in turn. Run with a real renderer, not --headless:
##   godot --path . --script res://tests/render_probe.gd -- level=7 x=5200
var _lv: Level
var _x := -1.0
var _level := 7
var _frames := 90

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"level": _level = int(kv[1])
			"x": _x = float(kv[1])
	_go.call_deferred()

func _go() -> void:
	var path := ""
	for f in DirAccess.get_files_at("res://scenes/levels"):
		if f.begins_with("level_%02d" % _level) and f.ends_with(".tscn"):
			path = "res://scenes/levels/" + f
	_lv = (load(path) as PackedScene).instantiate() as Level
	root.add_child(_lv)
	for i in 30: await process_frame
	if _x >= 0.0 and _lv.player:
		var sp := _lv.player.global_position
		_lv.player.global_position = Vector2(_x, sp.y - 400)
		for i in 120: await process_frame
	paused = true
	var base := await _measure()
	print("BASE %.2f ms" % base)
	var names: Array[String] = []
	for c in _lv.get_children():
		if c is CanvasItem or c is CanvasLayer:
			names.append(c.name)
	for n in names:
		var node := _lv.get_node(NodePath(n))
		node.set(&"visible", false)
		var ms := await _measure()
		node.set(&"visible", true)
		base = await _measure()
		print("  without %-14s %.2f ms  (%+.2f vs %.2f)" % [n, ms, ms - base, base])
	# Enemies by kind.
	quit()

func _measure() -> float:
	for i in 10: await process_frame
	var t0 := Time.get_ticks_usec()
	for i in _frames: await process_frame
	return float(Time.get_ticks_usec() - t0) / _frames / 1000.0
