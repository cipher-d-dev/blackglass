extends SceneTree
## Plays Level 1 with the Simple controls the way a player would: jump at
## walls and gaps, slide under low ceilings. Reports how far it got.
## godot --headless --path . --fixed-fps 60 --script res://tests/simple_bot.gd

const LEVEL := "res://scenes/levels/level_01_rooftops.tscn"
var lvl: Level
var p: PlayerController
var _t := 0.0
var _best_x := -99999.0
var _respawns := 0
var _cool := 0.0
var _log_x := 0.0


func _init() -> void:
	GameSettings.load_settings()
	GameSettings.control_scheme = "simple"
	GameSettings.apply()
	_run.call_deferred()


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
	var done := [false]
	lvl.run_finished.connect(func(t: float) -> void: done[0] = true; print("FINISHED in %.2fs, respawns %d" % [t, _respawns]))
	while _t < 150.0 and not done[0]:
		await physics_frame
		var d := 1.0 / 60.0
		_t += d
		_cool -= d
		_best_x = maxf(_best_x, p.global_position.x)
		if _best_x - _log_x > 1000.0:
			_log_x = _best_x
			print("  x %.0f at t=%.1f" % [_best_x, _t])
		Input.action_release(&"jump")
		Input.action_release(&"slide")
		if _cool > 0.0:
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
		print("NOT FINISHED: best x %.0f, respawns %d (finish ~15700), now at %s state %s" % [_best_x, _respawns, p.global_position, PlayerController.State.keys()[p.state]])
	quit()
