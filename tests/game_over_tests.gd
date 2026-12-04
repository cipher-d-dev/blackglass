extends SceneTree
## Health and game over. Run:
## godot --headless --path . --fixed-fps 60 --script res://tests/game_over_tests.gd

const LEVEL := "res://scenes/levels/level_01_rooftops.tscn"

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


func _hit(p: PlayerController) -> void:
	p.health._invuln = 0.0
	p.take_hit(p.global_position + Vector2(-50, 0))
	await _frames(2)


func _level(difficulty: String) -> Level:
	GameSettings.difficulty = difficulty
	var lvl := (load(LEVEL) as PackedScene).instantiate() as Level
	root.add_child(lvl)
	await _frames(5)
	lvl.running = true
	return lvl


func _run() -> void:
	GameSettings.load_settings()
	GameSettings.tutorial = "off"
	# Medium: a fall costs a life; the last life on a fall ends the run.
	var m := await _level("medium")
	var mh := m.player.health
	m.player.global_position.y = m.kill_y + 50.0
	await _frames(3)
	_check("medium: a fall costs a life and respawns", mh.hp == mh.max_hp - 1 and m.player.global_position.y < m.kill_y,
		"hp %d y %.0f" % [mh.hp, m.player.global_position.y])
	var cpm: Checkpoint = m.find_children("*", "Checkpoint", true, false)[1]
	cpm._on_body_entered(m.player)
	_check("medium: a checkpoint still heals", mh.hp == mh.max_hp, "hp %d" % mh.hp)
	for i in mh.max_hp:
		m.player.global_position.y = m.kill_y + 50.0
		await _frames(3)
	_check("medium: falling on the last life is game over", mh.is_dead() and not m.running, "hp %d running %s" % [mh.hp, m.running])
	m.free()
	paused = false
	# Hard: 2 lives, checkpoints don't heal, Sentinels tuned up.
	var hd := await _level("hard")
	var hh := hd.player.health
	_check("hard: two lives", hh.max_hp == 2, "max %d" % hh.max_hp)
	await _hit(hd.player)
	var cph: Checkpoint = hd.find_children("*", "Checkpoint", true, false)[1]
	cph._on_body_entered(hd.player)
	_check("hard: checkpoints don't heal", hh.hp == 1, "hp %d" % hh.hp)
	var dr := hd.find_children("*", "SentinelDrone", true, false)
	_check("hard: faster lasers", dr.size() > 0 and absf((dr[0] as SentinelDrone).bolt_speed - 540.0 * 1.6) < 1.0,
		"bolt %.0f" % ((dr[0] as SentinelDrone).bolt_speed if dr.size() > 0 else -1.0))
	hd.free()
	paused = false

	# Easy: the original rules.
	var lvl := await _level("easy")
	var p := lvl.player
	var h := p.health
	await _hit(p)
	_check("a hit costs one bar", h.hp == h.max_hp - 1, "hp %d" % h.hp)
	# Fall out of the world: back to the checkpoint, health kept.
	p.global_position.y = lvl.kill_y + 50.0
	await _frames(3)
	_check("a fall respawns at the checkpoint", p.global_position.y < lvl.kill_y, "y %.0f" % p.global_position.y)
	_check("a fall does not refill health", h.hp == h.max_hp - 1, "hp %d" % h.hp)
	# A new checkpoint gives one bar back.
	var cp: Checkpoint = lvl.find_children("*", "Checkpoint", true, false)[1]
	cp._on_body_entered(p)
	_check("a new checkpoint gives back a bar", h.hp == h.max_hp, "hp %d" % h.hp)
	# Three hits end the run.
	for i in 3:
		await _hit(p)
	await _frames(5)
	var go := lvl.find_children("*", "GameOverScreen", true, false)
	_check("three hits: the run is over", h.is_dead() and not lvl.running and not go.is_empty(),
		"dead %s running %s screen %d" % [h.is_dead(), lvl.running, go.size()])
	_check("no control after game over", not p.input_enabled, "")
	for i in 120:
		await process_frame
	_check("game over menu shows and pauses", paused and Engine.time_scale == 1.0, "paused %s ts %.2f" % [paused, Engine.time_scale])
	paused = false
	print("\n%d passed, %d failed" % [_passes, _fails.size()])
	for f in _fails:
		print("  FAIL: ", f)
	quit(0 if _fails.is_empty() else 1)
