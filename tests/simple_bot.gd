extends SceneTree
## Plays Level 1 with the Simple controls the way a player would: jump at
## walls and gaps, slide under low ceilings. Reports how far it got.
## godot --headless --path . --fixed-fps 60 --script res://tests/simple_bot.gd [-- level=2 classic]
## level=N picks the level (default 1); classic holds RUN with the swipe
## scheme instead of auto-run.

var LEVEL := "res://scenes/levels/level_01_rooftops.tscn"
var classic := false
## passive: no input at all while gliding (the glide must still make it).
var passive := false
var lvl: Level
var p: PlayerController
var _t := 0.0
## shots=PREFIX: save a frame every 0.5 s (run under a display, not headless).
var _shots := ""
var _shot_n := 0
var _best_x := -99999.0
var _respawns := 0
var _cool := 0.0
## linger=N: keep running N seconds after the finish (to record endings).
var _linger := 0.0
var _log_x := 0.0
var _hits := 0
## learner: in the training run, never act before the tutorial's prompt.
var _learner := false
## think=N: frames to look at a training prompt before answering it.
var _think := 0
## touch: answer training prompts with real screen touches (swipe / tap).
var _touch := false
## profile: report CPU ms per frame, render stats and per-frame drawers.
var _profile := false
var _prof_frames := 0
var _prof_usec := 0
var _prof_worst := 0
var _prof_last := 0
var _prof_draw := 0.0
var _prof_prims := 0.0
var _prof_nodes := 0.0
var _prof_samples := 0


func _init() -> void:
	GameSettings.load_settings()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("level="):
			LEVEL = Progress.LEVELS[int(a.substr(6)) - 1].scene
		elif a == "intro":
			Level.play_intro = true
		elif a.begins_with("linger="):
			_linger = float(a.substr(7))
		elif a.begins_with("scene="):
			LEVEL = a.substr(6)
		elif a.begins_with("until="):
			_until = float(a.substr(6))
		elif a == "touch":
			_touch = true
		elif a.begins_with("think="):
			_think = int(a.substr(6))
		elif a == "learner":
			_learner = true
			TutorialDirector.force = true
			GameSettings.tutorial = "always"
		elif a.begins_with("difficulty="):
			GameSettings.load_settings()
			GameSettings.difficulty = a.substr(11)
		elif a == "tutorial":
			TutorialDirector.force = true
			GameSettings.tutorial = "always"
		elif a == "classic":
			classic = true
		elif a == "passive":
			passive = true
		elif a == "nopulse":
			_nopulse = true
		elif a == "profile":
			_profile = true
		elif a.begins_with("shots="):
			_shots = a.substr(6)
		elif a.begins_with("hide="):
			_hide = a.substr(5).split(",")
	GameSettings.control_scheme = "swipe" if classic else "simple"
	GameSettings.apply()
	_run.call_deferred()


func _wave_close(pl: PlayerController) -> bool:
	for n in get_nodes_in_group(&"shockwaves"):
		var w := n as Mechatron.Shockwave
		if w == null or not w.alive():
			continue
		var fp := w.front()
		var ahead := (pl.global_position.x - fp.x) * w.dir
		if ahead > 0.0 and ahead < 150.0 and absf(pl.global_position.y - fp.y) < 30.0:
			return true
	return false


func _ray(a: Vector2, b: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	return p.get_world_2d().direct_space_state.intersect_ray(q)


func _process(_delta: float) -> bool:
	if not _profile or lvl == null:
		return false
	var now := Time.get_ticks_usec()
	if _prof_last > 0 and _t > 1.0:
		var dt := now - _prof_last
		_prof_usec += dt
		_prof_worst = maxi(_prof_worst, dt)
		_prof_frames += 1
		_win_usec += dt
		_win_frames += 1
		if _win_frames >= 150:
			print("TRACE t=%5.1f x=%6.0f ms=%.2f draws=%.0f prims=%.0f nodes=%.0f objs=%.0f vram=%.0fMB tex=%.0fMB mem=%.0fMB vps=%s" % [_t, p.global_position.x if p else 0.0,
				float(_win_usec) / _win_frames / 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, _vps()])
			_win_usec = 0
			_win_frames = 0
		if _prof_frames % 30 == 0:
			_prof_draw += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			_prof_prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			_prof_nodes += Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
			_prof_samples += 1
	_prof_last = now
	return false


## Live 3D SubViewports, with their pixel sizes.
func _vps() -> String:
	var out: Array[String] = []
	for n in root.find_children("*", "SubViewport", true, false):
		var vp := n as SubViewport
		if vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			out.append("%dx%d" % [vp.size.x, vp.size.y])
	return "%d[%s]" % [out.size(), ",".join(out)]


## Visible, processing canvas items by script, and SubViewports (3D renders).
func _census() -> String:
	var counts := {}
	var vps := 0
	for n in root.find_children("*", "", true, false):
		if n is SubViewport and (n as SubViewport).render_target_update_mode != SubViewport.UPDATE_DISABLED:
			vps += 1
		if n is CanvasItem and n.is_processing() and (n as CanvasItem).is_visible_in_tree():
			var sc := n.get_script() as Script
			var k := sc.resource_path.get_file() if sc != null else n.get_class()
			counts[k] = int(counts.get(k, 0)) + 1
	var parts: Array[String] = []
	for k in counts:
		parts.append("%s x%d" % [k, counts[k]])
	parts.sort()
	return "active subviewports %d | %s" % [vps, ", ".join(parts)]


var _reported := false
## until=N: stop after N seconds of game time (profiling sweeps).
var _until := 150.0
var _win_usec := 0
var _win_frames := 0
## hide=A,B: hide these top-level level nodes (to cost each layer).
var _hide: PackedStringArray = []
## nopulse: never pulse the relays (to look at a sealed door).
var _nopulse := false


func _finalize() -> void:
	_prof_report()


func _prof_report() -> void:
	if not _profile or _prof_frames == 0 or _reported:
		return
	_reported = true
	var smp := maxi(_prof_samples, 1)
	print("PROFILE cpu %.2f ms/frame avg, worst %.1f ms | draw calls %.0f, primitives %.0f, nodes %.0f" % [
		float(_prof_usec) / _prof_frames / 1000.0, _prof_worst / 1000.0, _prof_draw / smp, _prof_prims / smp, _prof_nodes / smp])


func _run() -> void:
	lvl = (load(LEVEL) as PackedScene).instantiate() as Level
	root.add_child(lvl)
	await physics_frame
	for h in _hide:
		var n := lvl.get_node_or_null(NodePath(h))
		if n != null:
			n.set(&"visible", false)
	p = lvl.player
	lvl.player_respawned.connect(func() -> void:
		_respawns += 1
		print("  respawn #%d at t=%.1f (best x %.0f)" % [_respawns, _t, _best_x]))
	p.hurt.connect(func(_hp: int) -> void:
		var ar := lvl.get_node_or_null(^"BossArena") as BossArena
		if ar != null and ar.fighting:
			print("    duel hit: %s %s mt %.2f kael %s y %.0f dx %.0f" % [HaleDuel.Mode.keys()[ar.boss.mode], ar.boss.attack, ar.boss._mt, PlayerController.State.keys()[p.state], p.global_position.y - ar.floor_y, p.global_position.x - ar.boss.global_position.x])
		_hits += 1
		print("  hit at x %.0f (hp %d)" % [p.global_position.x, p.health.hp]))
	var glides := [0]
	p.glide_changed.connect(func(on: bool) -> void:
		if on:
			glides[0] += 1
			print("  glide at x %.0f y %.0f" % [p.global_position.x, p.global_position.y])
		else:
			print("  landed from glide at x %.0f y %.0f" % [p.global_position.x, p.global_position.y]))
	p.health.died.connect(func() -> void: print("  GAME OVER at x %.0f t=%.1f" % [p.global_position.x, _t]))
	var boss := lvl.get_node_or_null(^"Enemies/Boss")
	if boss != null:
		boss.hp_changed.connect(func(hp: int) -> void: print("  boss hp %d at t=%.1f" % [hp, _t]))
		boss.defeated.connect(func() -> void: print("  boss defeated at t=%.1f" % _t))
	var tut0 := lvl.get_node_or_null(^"Tutorial") as TutorialDirector
	if tut0 != null:
		tut0.graduated.connect(func() -> void:
			print("  TUTORIAL GRADUATED at x %.0f t=%.1f" % [p.global_position.x, _t])
			create_timer(1.0, true, false, true).timeout.connect(func() -> void:
				print("  AFTER GRADUATION time_scale %.2f (pace %.2f)" % [Engine.time_scale, GameSettings.pace()])))
	var done := [false]
	lvl.run_finished.connect(func(t: float) -> void: done[0] = true; _prof_report(); print("FINISHED in %.2fs, respawns %d, hp %d, hits %d" % [t, _respawns, p.health.hp, _hits]))
	var censused := false
	while _t < _until and not done[0]:
		await physics_frame
		var d := 1.0 / 60.0
		_t += d
		if _shots != "" and _t > (_shot_n + 1) * 0.5:
			_shot_n += 1
			root.get_texture().get_image().save_png("%s_%03d.png" % [_shots, _shot_n])
		if _profile and not censused and _t > 20.0:
			censused = true
			print("CENSUS t=20 " + _census())
		var arena := lvl.get_node_or_null(^"BossArena") as BossArena
		if arena != null and arena.fighting:
			_duel(arena, p)
			continue
		var tut := lvl.get_node_or_null(^"Tutorial") as TutorialDirector
		if tut != null and tut.waiting_for != &"" and paused:
			# Frozen on a training prompt: answer it (a fresh press).
			var w := tut.waiting_for
			for i in _think:
				await process_frame
			if _touch:
				await _finger(w)
			else:
				Input.action_release(w)
				await process_frame
				Input.action_press(w)
				await process_frame
				Input.action_release(w)
			print("  tutorial: %s at x %.0f%s" % [w, p.global_position.x, " (touch)" if _touch else ""])
			continue
		if _learner and tut != null and tut.slowing():
			for act in [&"jump", &"slide", &"pulse"]:
				Input.action_release(act)
			continue
		_cool -= d
		_best_x = maxf(_best_x, p.global_position.x)
		if _best_x - _log_x > 1000.0:
			_log_x = _best_x
			print("  x %.0f at t=%.1f" % [_best_x, _t])
		if classic:
			# Steer like a player: forward on the ground, with the facing
			# (away from the wall just jumped off) in the air.
			var right := p.state == PlayerController.State.GROUND or p.facing > 0
			Input.action_press(&"move_right" if right else &"move_left")
			Input.action_release(&"move_left" if right else &"move_right")
		# Classic: a held jump is a full jump, so hold it while cooling down.
		if not classic or _cool <= 0.0:
			Input.action_release(&"jump")
		Input.action_release(&"slide")
		Input.action_release(&"pulse")
		if _cool > 0.0 or (passive and p.state == PlayerController.State.GLIDE):
			continue
		if p.state == PlayerController.State.VEHICLE:
			_drive(p.vehicle as Vehicle)
			continue
		# Mech shockwaves: hop them when the front is about to reach him.
		if p.state == PlayerController.State.GROUND and _wave_close(p):
			Input.action_press(&"jump")
			_cool = 0.35
			continue
		# Level 10: jump mortar shots that will land on him.
		if p.state == PlayerController.State.GROUND:
			var dodge := false
			for n in get_nodes_in_group(&"bolts"):
				var m := n as Missile
				if m == null:
					continue
				var tl := m.time_to_impact()
				if tl > 0.0 and tl < 0.3 and absf(p.global_position.x + p.velocity.x * tl - m.target.x) < m.radius + 30.0:
					dodge = true
			if dodge and not passive:
				print("  mortar dodge at x %.0f" % p.global_position.x)
				Input.action_press(&"jump")
				_cool = 0.35
				continue
		# Level 10: pulse a sealed relay door from beside its terminal.
		for r in ([] if _nopulse else get_nodes_in_group(&"relays")):
			var rg := r as RelayGate
			var pa := p.get_node_or_null(^"PulseAbility") as PulseAbility
			if rg != null and not rg.opened and (pa == null or pa.is_ready()) \
					and rg.pulse_reach(p.global_position + Vector2(0, -50)):
				Input.action_press(&"pulse")
				print("  relay pulse at x %.0f" % p.global_position.x)
				_cool = 0.2
				break
		if _cool > 0.0:
			continue
		if grounded_now(p):
			var g := _gate_ahead(p)
			if g != null:
				Input.action_press(&"slide" if g.gap > 0.0 else &"jump")
				print("  gate at %.0f: %s from x %.0f" % [g.global_position.x, "slide" if g.gap > 0.0 else "jump", p.global_position.x])
				_cool = 0.35
				continue
		var z := p.active_trick_zone
		if z != null and is_instance_valid(z) and z.can_trigger(p):
			Input.action_press(&"jump" if z.gesture() == TrickZone.Gesture.UP else &"slide")
			_cool = 0.4
			continue
		var o := p.global_position
		var f := float(p.facing)
		var grounded := p.state == PlayerController.State.GROUND
		var wall := not _ray(o + Vector2(0, -40), o + Vector2(f * 70, -40)).is_empty()
		var low := not _ray(o + Vector2(f * 60, -10), o + Vector2(f * 60, -70)).is_empty() and _ray(o + Vector2(f * 60, -5), o + Vector2(f * 60, 0)).is_empty()
		var gap := _ray(o + Vector2(f * 55, -5), o + Vector2(f * 55, 120)).is_empty()
		var at_wall := p.state == PlayerController.State.WALL_SLIDE or p.state == PlayerController.State.WALL_RUN
		if grounded and low:
			Input.action_press(&"slide")
			_cool = 0.3
		elif (grounded and (wall or gap)) or (at_wall and p.state_time > 0.15):
			Input.action_press(&"jump")
			_cool = 0.25
	if not done[0]:
		print("NOT FINISHED: best x %.0f, respawns %d (finish x %.0f), now at %s state %s" % [_best_x, _respawns, (lvl.get_node(^"Finish") as Node2D).global_position.x, p.global_position, PlayerController.State.keys()[p.state]])
	var l := 0.0
	while l < _linger:
		await physics_frame
		l += 1.0 / 60.0
	quit()


## Driving: hop barriers, gaps and shockwaves at a lookahead that grows with
## speed; boost up ramps.
func _drive(v: Vehicle) -> void:
	if v == null or not v.is_on_floor():
		return
	var o := v.global_position
	var look := 60.0 + v.velocity.x * 0.12
	var front := o.x + v._wheelbase() * 0.5
	var hit := _ray(Vector2(o.x, o.y - 24), Vector2(front + look, o.y - 24))
	var wall := not hit.is_empty() and (hit.normal as Vector2).x < -0.9  # Not ramps.
	var gap := _ray(Vector2(front + look * 0.4, o.y - 20), Vector2(front + look * 0.4, o.y + 200)).is_empty()
	var wave := false
	for n in get_nodes_in_group(&"shockwaves"):
		var w := n as Mechatron.Shockwave
		if w != null and w.alive():
			if (w.front().x - front) < look * 0.8 and w.front().x > o.x - 60 and absf(w.front().y - o.y) < 40:
				wave = true
	if wall or gap or wave:
		Input.action_press(&"jump")
		_cool = 0.3
		print("  hop at x %.0f (%s)" % [o.x, "wall" if wall else ("gap" if gap else "wave")])
	elif v.get_floor_normal().x < -0.1:
		Input.action_press(&"slide")
		_cool = 0.3


## A real finger: down, drag (swipe) or not (tap), up, as touch events.
func _finger(action: StringName) -> void:
	var at := Vector2(1500, 500)
	var ev := InputEventScreenTouch.new()
	ev.index = 3
	ev.position = at
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	if action != &"pulse":
		var dir := -1.0 if action == &"jump" else 1.0
		for i in 4:
			var d := InputEventScreenDrag.new()
			d.index = 3
			d.position = at + Vector2(0, dir * 30.0 * (i + 1))
			Input.parse_input_event(d)
			at = d.position
			await process_frame
	var up := InputEventScreenTouch.new()
	up.index = 3
	up.position = at
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame
	await process_frame


func grounded_now(pl: PlayerController) -> bool:
	return pl.state == PlayerController.State.GROUND


## A scan gate coming up: slide under high ones, jump low ones.
func _gate_ahead(pl: PlayerController) -> ScanGate:
	for n in get_nodes_in_group(&"scan_gates"):
		var g := n as ScanGate
		var dx := (g.global_position.x - pl.global_position.x) * pl.facing
		var lead := 70.0 if g.gap > 0.0 else 95.0
		if dx > lead - 30.0 and dx < lead and absf(g.global_position.y - pl.global_position.y) < 40.0:
			return g
	return null


## Boss arena: read the tells like a careful player.
var _duel_acted: String = ""
func _duel(arena: BossArena, p: PlayerController) -> void:
	var boss := arena.boss
	if boss.passive:
		return
	for w in get_nodes_in_group(&"shockwaves"):
		if w.alive() and p.state == PlayerController.State.GROUND:
			var gap: float = (p.global_position.x - w.front().x) * w.dir
			if gap > 0.0 and gap < w.speed * 0.17:
				p.force_press(&"jump")
	var left := boss._tell_time() - boss._mt
	var key := "%d:%s:%d" % [boss.mode, boss.attack, int(boss.hp)]
	if boss.mode == HaleDuel.Mode.TELL:
		if boss.attack == "slam" and left < 0.08 and _duel_acted != key:
			p.force_press(&"jump")
			_duel_acted = key
		elif boss.attack == "beam_low" and left < 0.1 and _duel_acted != key:
			p.force_press(&"jump")
			_duel_acted = key
		elif boss.attack == "beam_high" and left < 0.15 and _duel_acted != key:
			p.force_press(&"slide")
			_duel_acted = key
	elif boss.mode == HaleDuel.Mode.OPEN:
		_duel_acted = ""
		p.kick()
