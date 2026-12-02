extends SceneTree
## Performance probe: runs Level 1 with scripted input and reports average
## CPU time per frame (process + physics), draw calls and canvas items.
## GPU cost can't be measured here (no GPU); this shows CPU-side work.
## Run: godot --path . --script res://tests/perf_probe.gd  (windowed, for draw stats)

var _samples: Array[Dictionary] = []

func _init() -> void:
	var lvl: Level = (load("res://scenes/levels/level_01_rooftops.tscn") as PackedScene).instantiate()
	root.add_child(lvl)
	current_scene = lvl
	_go.call_deferred(lvl)

func _go(lvl: Level) -> void:
	for i in 30: await process_frame
	var spots := [Vector2(-900, -160), Vector2(4000, 40), Vector2(7400, -160), Vector2(10300, -620), Vector2(12500, -360)]
	for s in spots:
		lvl.player.respawn(s)
		lvl.camera.snap()
		Input.action_press(&"move_right")
		var proc := 0.0
		var phys := 0.0
		var draws := 0.0
		var objs := 0.0
		for i in 120:
			await process_frame
			proc += Performance.get_monitor(Performance.TIME_PROCESS)
			phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		Input.action_release(&"move_right")
		print("x=%6d  process %.2f ms  physics %.2f ms  draw calls %d  objects %d" % [int(s.x), proc / 120.0 * 1000.0, phys / 120.0 * 1000.0, int(draws / 120.0), int(objs / 120.0)])
	print("nodes: ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	quit()
