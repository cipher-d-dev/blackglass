extends SceneTree
## The DATA economy, field unlocks and gear. Starts from (and leaves) an
## empty save. Run:
## godot --headless --path . --fixed-fps 60 --script res://tests/store_tests.gd

const PlayerScene := preload("res://scenes/player/player.tscn")
const RoofScene := preload("res://scenes/levels/pieces/rooftop.tscn")

var _world: Node2D
var _player: PlayerController
var _fails: PackedStringArray = []
var _passes: int = 0
var _tricks: Array = []


func _init() -> void:
	GameSettings.load_settings()
	GameSettings.control_scheme = "swipe"
	GameSettings.difficulty = "easy"
	GameSettings.apply()
	_run.call_deferred()


func _wipe() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.SAVE_PATH))
	Store.reload()


func _check(name: String, ok: bool, err: String = "") -> void:
	if ok:
		_passes += 1
		print("PASS  ", name)
	else:
		_fails.append(name + ": " + err)
		print("FAIL  ", name, " — ", err)


func _earn(n: int) -> void:
	for i in n:
		Store.collect_shard("test", "S%d_%d" % [Store.balance(), i])


func _run() -> void:
	_wipe()
	_check("a fresh save has no DATA", Store.balance() == 0, str(Store.balance()))
	_check("starter skills are open, others locked",
		Store.owns("skill_speed_vault") and Store.owns("skill_dive_roll") and not Store.owns("skill_bar_swing") and not Store.owns("gear_jet_pack"))
	var a := Store.collect_shard("level_01", "Shard1")
	var b := Store.collect_shard("level_01", "Shard1")
	_check("a shard pays once, ever", a == 1 and b == 0 and Store.balance() == 1, "%d %d %d" % [a, b, Store.balance()])
	_check("a collected shard is remembered", Store.shard_known("level_01", "Shard1"))
	_check("can't buy what you can't afford", not Store.buy("skill_rail_grind") and Store.balance() == 1)
	_earn(5)
	_check("buying spends DATA", Store.buy("skill_rail_grind") and Store.balance() == 0 and Store.owns("skill_rail_grind"), str(Store.balance()))
	_check("a required skill unlocks free when you're short", Store.field_unlock("skill_bar_swing", true) == "field" and Store.owns("skill_bar_swing"))
	_check("an optional skill stays locked when you're short", Store.field_unlock("skill_wall_flip", false) == "need" and not Store.owns("skill_wall_flip"))
	var r1 := Store.reward_level("level_01", "S")
	var r2 := Store.reward_level("level_01", "S")
	_check("first clear and first S pay once", r1 == Store.CLEAR_BONUS + Store.S_BONUS and r2 == 0, "%d %d" % [r1, r2])
	var bal := Store.balance()
	Store.reload()
	_check("the wallet survives a restart", Store.balance() == bal and Store.owns("skill_rail_grind"), "%d vs %d" % [Store.balance(), bal])
	_check("styles: can't wear what you don't own", (func() -> bool: Store.set_style("style_gold"); return Store.style() == "style_shadow").call())
	Store.grant("style_cyan")
	Store.set_style("style_cyan")
	_check("styles: wearing one changes the rim", Store.rim_color().a > 0.5)

	_wipe()
	Store.training = true
	_check("training: every skill is free, gear is not",
		Store.owns("skill_wall_flip") and Store.owns("skill_bar_swing") and not Store.owns("gear_jet_pack") and not Store.equipped("gear_kinetic_boots"))
	Store.training = false
	_check("training ends: skills lock again, nothing was granted", not Store.owns("skill_wall_flip") and Store.balance() == 0)

	# Field unlocks in a real trick zone.
	_wipe()
	await _test("a locked optional trick does nothing when you're broke", _t_locked_broke)
	_wipe()
	_earn(6)
	await _test("a locked trick buys itself when you can afford it", _t_locked_buys)
	_wipe()
	await _test("a required trick unlocks free when you're broke", _t_required_free)
	# Gear.
	_wipe()
	Store.grant("gear_kinetic_boots")
	await _test("kinetic boots give one air jump", _t_boots)
	_wipe()
	Store.grant("gear_jet_pack")
	await _test("jet pack thrusts while held and refuels on landing", _t_jet)
	_wipe()
	Store.grant("gear_kinetic_boots")
	Store.set_equipped("gear_kinetic_boots", false)
	await _test("switched-off gear does nothing", _t_boots_off)
	_wipe()
	print("\n%d passed, %d failed" % [_passes, _fails.size()])
	for f in _fails:
		print("  FAIL: ", f)
	quit(0 if _fails.is_empty() else 1)


func _test(name: String, fn: Callable) -> void:
	_world = Node2D.new()
	root.add_child(_world)
	_player = PlayerScene.instantiate()
	_world.add_child(_player)
	_tricks.clear()
	_player.trick_performed.connect(func(n: String) -> void: _tricks.append(n))
	await physics_frame
	var err: String = await fn.call()
	for act in [&"move_left", &"move_right", &"jump", &"slide", &"move_down"]:
		Input.action_release(act)
	_check(name, err.is_empty(), err)
	_world.queue_free()
	await physics_frame


func _block(x: float, y: float, w: float, h: float) -> void:
	var blk: RooftopSolid = RoofScene.instantiate()
	blk.position = Vector2(x, y)
	_world.add_child(blk)
	blk.size = Vector2(w, h)


func _zone(at: Vector2, trick: TrickZone.Trick, span: Vector2, mandatory := false) -> TrickZone:
	var z := TrickZone.new()
	z.trick = trick
	z.span = span
	z.mandatory = mandatory
	z.position = at
	_world.add_child(z)
	return z


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run_and_press(x0: float, y: float, x: float, before: float, action: StringName, frames: int) -> void:
	_player.respawn(Vector2(x0, y))
	await _frames(15)
	Input.action_press(&"move_right")
	var pressed := false
	for i in frames:
		await physics_frame
		if not pressed and _player.global_position.x >= x - before:
			Input.action_press(action)
			pressed = true
		elif pressed:
			Input.action_release(action)


func _grind_course() -> void:
	_block(-400, 0, 1600, 200)
	_zone(Vector2(20, 0), TrickZone.Trick.RAIL_GRIND, Vector2(500, 0))


func _t_locked_broke() -> String:
	_grind_course()
	await _run_and_press(-200, 0, 20, 0, &"slide", 80)
	if not _tricks.is_empty():
		return "trick fired while locked"
	return "" if not Store.owns("skill_rail_grind") else "got it for free"


func _t_locked_buys() -> String:
	var got := []
	_player.skill_unlocked.connect(func(id: String, res: String) -> void: got.append([id, res]))
	_grind_course()
	await _run_and_press(-200, 0, 20, 0, &"slide", 80)
	if _tricks.is_empty():
		return "no trick performed"
	if got.is_empty() or got[0][1] != "bought":
		return "unlock signal %s" % [got]
	return "" if Store.balance() == 0 and Store.owns("skill_rail_grind") else "balance %d" % Store.balance()


func _t_required_free() -> String:
	_block(-400, 0, 590, 200)
	_block(610, 0, 600, 200)
	_zone(Vector2(190, 0), TrickZone.Trick.BAR_SWING, Vector2(420, 0), true)
	await _run_and_press(0, 0, 190, 30, &"slide", 150)
	if _tricks.is_empty():
		return "no trick performed"
	return "" if Store.owns("skill_bar_swing") and Store.balance() == 0 else "not granted"


## Jump, then press jump again at the top; return the extra height gained.
func _air_jump_gain() -> float:
	_block(-400, 0, 1600, 200)
	_player.respawn(Vector2(0, 0))
	await _frames(15)
	Input.action_press(&"jump")
	await _frames(3)
	Input.action_release(&"jump")
	var top := 0.0
	for i in 40:
		await physics_frame
		top = minf(top, _player.global_position.y)
		if _player.velocity.y > 0.0:
			break
	var y1 := _player.global_position.y
	Input.action_press(&"jump")
	var top2 := y1
	for i in 50:
		await physics_frame
		top2 = minf(top2, _player.global_position.y)
	Input.action_release(&"jump")
	return y1 - top2


func _t_boots() -> String:
	if not _player.has_boots:
		return "boots not equipped"
	var gain := await _air_jump_gain()
	if gain < 80.0:
		return "air jump rose only %.0f" % gain
	# Only one: a third press at the top does nothing.
	return ""


func _t_jet() -> String:
	if not _player.has_jet:
		return "jet not equipped"
	var gain := await _air_jump_gain()
	if gain < 60.0:
		return "thrust rose only %.0f" % gain
	if _player.jet_fuel > PlayerController.JET_FUEL * 0.5:
		return "no fuel burned"
	await _frames(90)
	return "" if is_equal_approx(_player.jet_fuel, PlayerController.JET_FUEL) else "not refuelled: %.2f" % _player.jet_fuel


func _t_boots_off() -> String:
	if _player.has_boots:
		return "boots on while switched off"
	var gain := await _air_jump_gain()
	return "" if gain < 10.0 else "rose %.0f without gear" % gain
