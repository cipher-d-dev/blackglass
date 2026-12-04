extends SceneTree
## Frame-time spikes around enemies. Puts Kael (invulnerable, still) near x
## and logs every 0.25 s of real time: avg/max frame ms, mech states, and
## counts that could grow (nodes, audio players, mech dust).
##   godot --path . --script res://tests/spike_probe.gd -- level=10 x=6500 secs=20
var _lv: Level
var _x := 0.0
var _level := 10
var _secs := 20.0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"level": _level = int(kv[1])
			"x": _x = float(kv[1])
			"secs": _secs = float(kv[1])
	_go.call_deferred()

func _go() -> void:
	var path := ""
	for f in DirAccess.get_files_at("res://scenes/levels"):
		if f.begins_with("level_%02d" % _level) and f.ends_with(".tscn"):
			path = "res://scenes/levels/" + f
	_lv = (load(path) as PackedScene).instantiate() as Level
	root.add_child(_lv)
	for i in 30: await process_frame
	var p := _lv.player
	p.global_position = Vector2(_x, p.global_position.y - 300)
	if p.health: p.health.set(&"invulnerable", true)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var t0 := Time.get_ticks_usec()
	var win := Time.get_ticks_usec()
	var last := Time.get_ticks_usec()
	var n := 0; var sum := 0.0; var mx := 0.0
	while Time.get_ticks_usec() - t0 < int(_secs * 1e6):
		await process_frame
		if p.health and p.health.hp < 3: p.health.hp = 3
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now; n += 1; sum += ms; mx = maxf(mx, ms)
		if now - win > 250000:
			var states := []
			var dust := 0
			for m in get_nodes_in_group(&"mechs"):
				states.append(str(m.get(&"state")))
				var d = m.get(&"_dust")
				if d is Array: dust += (d as Array).size() + (m.get(&"_smoke") as Array).size()
			var vr := root.get_viewport_rid()
			print("t=%5.2f avg=%5.1f max=%5.1f proc=%.1f phys=%.1f rcpu=%.1f rgpu=%.1f setup=%.1f nodes=%d prims=%d draws=%d mech=%s fx=%d px=%.0f" % [
				(now - t0) / 1e6, sum / n, mx,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu(),
				RenderingServer.viewport_get_measured_render_time_gpu(vr),
				RenderingServer.get_frame_setup_time_cpu(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				",".join(states), dust, p.global_position.x])
			win = now; n = 0; sum = 0.0; mx = 0.0
	quit()
