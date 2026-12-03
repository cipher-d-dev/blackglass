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
var _best_x := -99999.0
var _respawns := 0
var _cool := 0.0
## linger=N: keep running N seconds after the finish (to record endings).
var _linger := 0.0
var _log_x := 0.0
var _hits := 0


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
		elif a == "classic":
			classic = true
		elif a == "passive":
			passive = true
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


func _run() -> void:
	lvl = (load(LEVEL) as PackedScene).instantiate() as Level
	root.add_child(lvl)
	await physics_frame
	p = lvl.player
	lvl.player_respawned.connect(func() -> void:
		_respawns += 1
		print("  respawn #%d at t=%.1f (best x %.0f)" % [_respawns, _t, _best_x]))
	p.hurt.connect(func(_hp: int) -> void:
		_hits += 1
		print("  hit at x %.0f (hp %d)" % [p.global_position.x, p.health.hp]))
	var glides := [0]
	p.glide_changed.connect(func(on: bool) -> void:
		if on:
			glides[0] += 1
			print("  glide at x %.0f y %.0f" % [p.global_position.x, p.global_position.y])
		else:
			print("  landed from glide at x %.0f y %.0f" % [p.global_position.x, p.global_position.y]))
	var boss := lvl.get_node_or_null(^"Enemies/Boss")
	if boss != null:
		boss.hp_changed.connect(func(hp: int) -> void: print("  boss hp %d at t=%.1f" % [hp, _t]))
		boss.defeated.connect(func() -> void: print("  boss defeated at t=%.1f" % _t))
	var done := [false]
	lvl.run_finished.connect(func(t: float) -> void: done[0] = true; print("FINISHED in %.2fs, respawns %d, hp %d, hits %d" % [t, _respawns, p.health.hp, _hits]))
	while _t < 150.0 and not done[0]:
		await physics_frame
		var d := 1.0 / 60.0
		_t += d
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
		for r in get_nodes_in_group(&"relays"):
			var rg := r as RelayGate
			if rg != null and not rg.opened and rg.global_position.x > p.global_position.x \
					and p.global_position.distance_to(rg.terminal_pos()) < 150.0:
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
