class_name EndingSequence
extends Node
## Level ending, played when the run finishes: Kael runs out and stops,
## the screens ahead switch to wanted notices, (Level 1 only) the device
## wakes with the Stage 2 countdown, a title card, then the results.
## CONTINUE goes to the next level, or to level select after the last.

const SELECT_SCENE := "res://scenes/main/level_select.tscn"
const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")

@export var level: Level
@export var camera: FollowCamera
## Where Kael stops running.
@export var stop_x: float = 15950.0
## Camera focus while the screens light up.
@export var look_at: Vector2 = Vector2(16200, -620)
## Billboards that switch to wanted notices.
@export var screens: Array[NodePath] = []
## Tests / recordings: don't wait for a tap at the end.
@export var auto_continue: bool = false
## Level 1: the device wakes with the Stage 2 countdown.
@export var device: bool = true
@export var kicker: String = "DISTRICT 01  ·  CENTRAL"
@export var outro_title: String = "HALCYON"
@export var outro_sub: String = "NEXT  ·  THE TRANSIT YARDS"
## Camera move while the screens light up, relative to Kael.
@export var camera_offset: Vector2 = Vector2(260, -230)
## Rank thresholds in seconds: S under x, A under y, B under z.
@export var par: Vector3 = Vector3(45, 60, 80)

var ui: CinematicUI
## The results screen's headline.
var results_title: String = "ESCAPED"
var finished: bool = false


func _ready() -> void:
	if level == null:
		push_error("EndingSequence: no level assigned.")
		return
	level.run_finished.connect(_play)


func _play(run_time: float) -> void:
	# The ending is a cinematic: it always plays at full speed.
	Engine.time_scale = 1.0
	var p := level.player
	p.input_enabled = false
	p.scripted_input_x = 1.0
	var hud := level.get_node_or_null(^"HUD") as CanvasLayer
	ui = CinematicUI.new()
	ui.allow_skip = false
	level.add_child(ui)
	ui.letterbox(true, 0.6)
	if hud != null:
		var tw := create_tween()
		tw.tween_interval(0.3)
		tw.tween_callback(func() -> void: hud.visible = false)

	# Run out to the stop point, then stand.
	var t := 0.0
	while p.global_position.x < stop_x and t < 4.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	p.scripted_input_x = 0.0
	await ui.wait(0.4)

	# Camera eases up and ahead of him: the next district, its screens.
	if camera != null:
		camera.target = null
		var ct := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
		ct.tween_property(camera, "global_position", p.global_position + camera_offset, 1.8)
	await ui.wait(1.0)
	for path in screens:
		var b := get_node_or_null(path) as Billboard
		if b == null:
			continue
		b.mode = 0
		b.lines = PackedStringArray(["UNCLEARED", "PERSON"])
		b.show_silhouette = true
		Audio.sfx(&"lock_on", null, -8.0)
		await ui.wait(0.3)
	await ui.wait(1.0)

	var countdown := -1.0
	if device:
		# The device wakes: Stage 2 is coming.
		var dev := DeviceReadout.new()
		ui.add_child(dev)
		dev.show_device()
		Audio.set_intensity(0.0)
		Audio.sfx(&"device_beep")
		await ui.wait(3.0)
		var fade := create_tween()
		fade.tween_property(dev, "modulate:a", 0.0, 0.5)
		await ui.wait(0.6)
		countdown = dev.countdown_remaining()
	Audio.set_intensity(0.0)
	Audio.theme(true)
	await ui.caption(outro_title, outro_sub, 2.2)
	ui.letterbox(false, 0.4)
	await _show_results(run_time, countdown)
	finished = true


func _show_results(run_time: float, countdown: float) -> void:
	var hud := level.get_node_or_null(^"HUD")
	var level_id := "level_01"
	if hud != null and "level_id" in hud:
		level_id = str(hud.get("level_id"))
	var cfg := ConfigFile.new()
	var best := -1.0
	if cfg.load(RunHUD.SAVE_PATH) == OK:
		best = float(cfg.get_value("best", level_id, -1.0))
	var rs := ResultsScreen.new()
	rs.run_time = run_time
	rs.best_time = best
	rs.new_record = best >= 0.0 and absf(best - run_time) < 0.001
	rs.shards = level.shards_collected
	rs.shards_total = level.shards_total
	rs.tricks = level.tricks_performed
	rs.countdown = countdown
	rs.kicker = kicker
	rs.title_text = results_title
	rs.par = par
	var rank := ResultsScreen.rank_for(run_time, rs.shards, rs.shards_total, par)
	rs.unlocked_next = Progress.complete(level_id, rank)
	rs.data_earned = level.data_earned + Store.reward_level(level_id, rank)
	var next := Progress.next_scene(level_id)
	rs.continue_text = "NEXT LEVEL" if next != "" else "LEVELS"
	ui.add_child(rs)
	rs.retry_pressed.connect(func() -> void:
		await ui.fade(1.0, 0.4)
		get_tree().reload_current_scene())
	rs.continue_pressed.connect(func() -> void:
		await ui.fade(1.0, 0.5)
		if next != "":
			Level.play_intro = true
			SceneLoader.go(get_tree(), next)
		else:
			SceneLoader.go(get_tree(), SELECT_SCENE))
	await rs.reveal()
