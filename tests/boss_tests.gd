extends SceneTree
## The Level 10 boss fight (HaleDuel + BossArena). Simulated players:
##   idle    — never acts: must lose
##   masher  — kicks constantly, never dodges: must lose on medium / hard
##   skilled — reads the tells (jump slams / low lasers, slide high lasers,
##             kick only while the vents glow): must win on every difficulty
## Plus: a kick on a guarding unit is blocked; RETRY FIGHT restores both.
## godot --headless --path . --fixed-fps 60 --script res://tests/boss_tests.gd

const LEVEL := "res://scenes/levels/level_10_core.tscn"

var _fails: PackedStringArray = []
var _passes: int = 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, err: String = "") -> void:
	if ok:
		_passes += 1
		print("PASS  ", name)
	else:
		_fails.append(name + ": " + err)
		print("FAIL  ", name, " — ", err)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## Play one fight. Returns [won, seconds, hits taken, boss hp left].
func _fight(difficulty: String, style: String, gauntlet: bool = false, limit: float = 150.0) -> Array:
	if not OS.get_cmdline_user_args().has("noseed"):
		seed(4242)  # The unit picks attacks at random: same fight every run.
	GameSettings.load_settings()
	GameSettings.difficulty = difficulty
	GameSettings.control_scheme = "simple"
	GameSettings.tutorial = "off"
	GameSettings.apply()
	Store.debug_equip = {"gear_pulse_gauntlet": gauntlet}
	var lvl := (load(LEVEL) as PackedScene).instantiate() as Level
	Level.play_intro = false
	root.add_child(lvl)
	await _frames(5)
	var arena := lvl.get_node(^"BossArena") as BossArena
	var boss := arena.boss
	var p := lvl.player
	lvl.running = true
	p.respawn(Vector2(arena.min_x + 120.0, arena.floor_y))
	var hits := [0]
	p.hurt.connect(func(_hp: int) -> void:
		hits[0] += 1
		if OS.get_cmdline_user_args().has("why"):
			print("    hit: mode %s attack %s mt %.2f | kael %s y %.0f dx %.0f" % [HaleDuel.Mode.keys()[boss.mode], boss.attack, boss._mt,
				PlayerController.State.keys()[p.state], p.global_position.y - arena.floor_y, p.global_position.x - boss.global_position.x]))
	var t := 0.0
	var acted := ""
	while t < limit:
		await physics_frame
		t += 1.0 / 60.0
		if boss.passive or p.health.is_dead():
			break
		if not arena.fighting:
			continue
		if OS.get_cmdline_user_args().has("pos") and int(t * 60.0) % 120 == 0:
			print("      t %.0f mode %s atk %s boss x %.0f kael x %.0f %s fighting %s" % [t, HaleDuel.Mode.keys()[boss.mode], boss.attack, boss.global_position.x, p.global_position.x, PlayerController.State.keys()[p.state], arena.fighting])
		if OS.get_cmdline_user_args().has("trace") and style == "skilled" and boss.attack == "beam_high" and (boss.mode == HaleDuel.Mode.BEAM or (boss.mode == HaleDuel.Mode.TELL and boss._tell_time() - boss._mt < 0.25)):
			print("      %s mt %.2f kael %s vx %.0f y %.0f short %s" % [HaleDuel.Mode.keys()[boss.mode], boss._mt, PlayerController.State.keys()[p.state], p.velocity.x, p.global_position.y - arena.floor_y, p._short])
		match style:
			"masher":
				p.kick()
			"skilled":
				var left := boss._tell_time() - boss._mt
				var key := "%s:%d:%s" % [boss.mode, boss.get_instance_id(), boss.attack]
				# Shockwaves: jump when one is about to reach him.
				for w in get_nodes_in_group(&"shockwaves"):
					if w.alive() and p.state == PlayerController.State.GROUND:
						var gap: float = (p.global_position.x - w.front().x) * w.dir
						if gap > 0.0 and gap < w.speed * 0.17:
							p.force_press(&"jump")
				if boss.mode == HaleDuel.Mode.TELL:
					if boss.attack == "slam" and left < 0.08 and acted != key:
						p.force_press(&"jump")
						acted = key
					elif boss.attack == "beam_low" and left < 0.1 and acted != key:
						p.force_press(&"jump")
						acted = key
					elif boss.attack == "beam_high" and left < 0.15 and acted != key:
						p.force_press(&"slide")
						acted = key
				elif boss.mode == HaleDuel.Mode.OPEN:
					acted = ""
					# Air kicks when there is time, ground kicks otherwise.
					if p.state == PlayerController.State.GROUND and boss._open_time() - boss._mt > 0.9 and randf() < 0.5:
						p.force_press(&"jump")
					elif p.state == PlayerController.State.AIR and p.velocity.y > -100.0:
						p.kick()
					else:
						p.kick()
	var won := boss.passive and not p.health.is_dead()
	var out := [won, t, hits[0], boss.hp]
	lvl.queue_free()
	paused = false
	Store.debug_equip = {}
	await _frames(2)
	return out


func _run() -> void:
	# Blocked while guarding.
	GameSettings.difficulty = "medium"
	var lvl := (load(LEVEL) as PackedScene).instantiate() as Level
	root.add_child(lvl)
	await _frames(5)
	var arena := lvl.get_node(^"BossArena") as BossArena
	lvl.running = true
	lvl.player.respawn(Vector2(arena.start_x + 40.0, arena.floor_y))
	await _frames(20)
	_check("the arena seals when Kael enters", arena.fighting and lvl.player.engage == arena.boss, "fighting %s" % arena.fighting)
	var hp0 := arena.boss.hp
	_check("a kick on a guarding unit is blocked", arena.boss.kick_hit(lvl.player, false) == "block" and arena.boss.hp == hp0, "hp %d" % arena.boss.hp)
	arena.boss._go(HaleDuel.Mode.OPEN)
	_check("a kick while the vents glow hurts it", arena.boss.kick_hit(lvl.player, true) == "hit" and arena.boss.hp == hp0 - 2, "hp %d" % arena.boss.hp)
	lvl.player.health.damage(1)
	arena.retry()
	_check("retry fight restores both", arena.boss.hp == arena.boss.max_hp and lvl.player.health.hp == lvl.player.health.max_hp, "")
	lvl.queue_free()
	await _frames(2)

	var r := await _fight("medium", "idle", false, 60.0)
	print("  idle/medium: ", r)
	_check("medium: doing nothing loses", not r[0] and r[2] >= 3, str(r))
	for d in ["medium", "hard"]:
		r = await _fight(d, "masher", false, 90.0)
		print("  masher/%s: " % d, r)
		_check("%s: mashing kick without dodging loses" % d, not r[0], str(r))
	for d in ["easy", "medium", "hard"]:
		r = await _fight(d, "skilled")
		print("  skilled/%s: " % d, r)
		_check("%s: a skilled player wins" % d, r[0], str(r))
	r = await _fight("hard", "skilled", true)
	print("  skilled/hard + gauntlet: ", r)
	# Gauntlet: double damage (deterministic check).
	GameSettings.difficulty = "medium"
	var lv2 := (load(LEVEL) as PackedScene).instantiate() as Level
	root.add_child(lv2)
	await _frames(5)
	var b2 := (lv2.get_node(^"BossArena") as BossArena).boss
	b2._go(HaleDuel.Mode.OPEN)
	Store.debug_equip = {"gear_pulse_gauntlet": true}
	var h0 := b2.hp
	b2.kick_hit(lv2.player, true)
	Store.debug_equip = {}
	_check("the Pulse Gauntlet doubles kick damage", h0 - b2.hp == 4, "dealt %d" % (h0 - b2.hp))
	lv2.queue_free()
	await _frames(2)

	print("\n%d passed, %d failed" % [_passes, _fails.size()])
	for f in _fails:
		print("  FAIL: ", f)
	quit(0 if _fails.is_empty() else 1)
