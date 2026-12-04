class_name Level
extends Node2D
## Shared level logic: spawn, checkpoints, fall-out respawn and a run timer.
## Checkpoints are found automatically anywhere under this node.

signal run_finished(time: float)
signal shards_changed(collected: int, total: int)
signal player_respawned
signal trick_done(trick_name: String, total: int)
## DATA paid into the wallet this run (new shards, unlocks are separate).
signal data_earned_changed(earned: int)

## Set by the opening sequence: play the run-in handoff when the level loads.
static var play_intro: bool = false

@export var player: PlayerController
@export var camera: FollowCamera
@export var spawn_point: Marker2D
## Falling below this Y respawns the player at the last checkpoint.
@export var kill_y: float = 600.0
## Title card for the drop-in intro (levels without the film hand-off).
@export var intro_title: String = ""
@export var intro_sub: String = ""
## How Kael arrives in the drop-in intro: running in, skydiving with a
## parachute, or flying in on a glider.
@export_enum("run", "parachute", "glider") var entrance: int = 0

var run_time: float = 0.0
var running: bool = true
var shards_total: int = 0
var shards_collected: int = 0
var tricks_performed: int = 0
var data_earned: int = 0
var _respawn_at: Vector2
var _stuck: float = 0.0


func _ready() -> void:
	GameSettings.load_settings()
	Audio.music(true)
	Audio.theme(false)
	Audio.solemn(false)
	Audio.set_intensity(0.0)
	if player == null:
		push_error("Level: no player assigned.")
		return
	_respawn_at = spawn_point.global_position if spawn_point != null else player.global_position
	player.respawn(_respawn_at)
	if camera != null:
		camera.snap()
	if player.health != null:
		player.health.died.connect(_on_player_died)
	player.trick_performed.connect(func(n: String) -> void:
		tricks_performed += 1
		trick_done.emit(n, tricks_performed))
	for cp in find_children("*", "Checkpoint", true, false):
		(cp as Checkpoint).activated.connect(_on_checkpoint)
	if play_intro:
		play_intro = false
		if has_node(^"Glass"):
			_intro()
		else:
			_drop_in()
	Engine.time_scale = GameSettings.pace()
	# Level 1 doubles as a guided training run on the first play.
	if TutorialDirector.wanted(self):
		var tut := TutorialDirector.new()
		tut.name = "Tutorial"
		tut.level = self
		add_child(tut)
	var lid := level_id()
	for sh in find_children("*", "DataShard", true, false):
		shards_total += 1
		(sh as DataShard).collected.connect(_on_shard)
		# Already taken on an earlier run: a ghost that pays nothing.
		(sh as DataShard).known = Store.shard_known(lid, sh.name)
	shards_changed.emit.call_deferred(shards_collected, shards_total)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if running:
		run_time += delta
	_update_music_intensity()
	if player.health != null and player.health.is_dead():
		return  # Game over is showing; nothing more to do here.
	if player.global_position.y > kill_y:
		# Medium / hard: the fall costs a life (not in the training run).
		if GameSettings.falls_hurt() and running and player.health != null and not has_node(^"Tutorial"):
			if player.health.fall_damage():
				return
		respawn_player()
	# Simple controls: if Kael is pinned against a wall he can't get over,
	# put him back at the checkpoint instead of running in place forever.
	if PlayerController.auto_run and running and player.input_enabled and player.engage == null \
			and player.state == PlayerController.State.GROUND and absf(player.velocity.x) < 15.0:
		_stuck += delta
		if _stuck > 1.6:
			_stuck = 0.0
			respawn_player()
	else:
		_stuck = 0.0


## Back to the last checkpoint after a fall (or from the pause menu).
## Health carries over: falling is not a way to heal.
func respawn_player() -> void:
	player.respawn(_respawn_at, false)
	if camera != null:
		camera.snap()
	player_respawned.emit()


## The last bar is gone: SENTINEL has scanned him and the run is over.
## The level has to be restarted from the beginning.
func _on_player_died() -> void:
	if not running:
		return
	running = false
	player.input_enabled = false
	player.scripted_input_x = 0.0
	var go := GameOverScreen.new()
	go.player = player
	add_child(go)


## Music rises while a drone is locked on or a chase is running.
func _update_music_intensity() -> void:
	var danger := false
	for n in get_tree().get_nodes_in_group(&"sentinels"):
		var d := n as SentinelDrone
		if d == null:
			continue
		if d is ChaseHunter:
			if (d as ChaseHunter).active:
				danger = true
		elif d.state == SentinelDrone.State.ALERT or d.state == SentinelDrone.State.COOLDOWN:
			danger = true
	Audio.set_intensity(1.0 if danger else 0.0)


func _on_checkpoint(cp: Checkpoint) -> void:
	_respawn_at = cp.global_position
	# Each new checkpoint gives back one bar.
	# Hard: no healing.
	if player.health != null and not player.health.is_dead() and GameSettings.difficulty != "hard":
		player.health.heal(1)


## Opening handoff, continuing the film: the camera starts tight on Kael
## inside the server room (letterboxed), he sprints and smashes through the
## glass, and the camera pulls out to the gameplay framing as he lands;
## control arrives mid-stride.
func _intro() -> void:
	running = false
	player.input_enabled = false
	player.scripted_input_x = 0.0
	var hud := get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	var ui := CinematicUI.new()
	ui.allow_skip = false
	add_child(ui)
	ui.letterbox(true, 0.01)
	ui.fade(1.0, 0.01)
	var bias := 110.0
	var zoom := Vector2.ONE
	if camera != null:
		bias = camera.vertical_bias
		zoom = camera.zoom
		camera.vertical_bias = 30.0
		camera.zoom = zoom * 2.3
		camera.snap()
	await get_tree().process_frame
	ui.fade(0.0, 0.35)
	await ui.wait(0.45)
	# He goes.
	player.scripted_input_x = 1.0
	var glass := get_node_or_null(^"Glass") as GlassPane
	var t := 0.0
	var pulled := false
	if glass != null:
		while not (glass.broken and player.global_position.x > glass.global_position.x + 60.0 and player.is_on_floor()) and t < 4.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			if glass.broken and not pulled and camera != null:
				pulled = true
				var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				tw.tween_property(camera, "zoom", zoom, 1.3)
				tw.tween_property(camera, "vertical_bias", bias, 1.3)
	else:
		await ui.wait(0.7)
	if camera != null and not pulled:
		camera.zoom = zoom
		camera.vertical_bias = bias
	ui.letterbox(false, 0.7)
	ui.caption("ESCAPE THE DISTRICT", "", 1.4, Color(0.75, 0.92, 1.0))
	await ui.wait(0.5)
	player.input_enabled = true
	player.scripted_input_x = 0.0
	running = true
	if hud != null:
		hud.visible = true
	await ui.wait(1.6)
	ui.queue_free()


## Intro for levels 2 and 3: letterboxed title card over a tight shot, Kael
## already running; the camera pulls out and control arrives mid-stride.
func _drop_in() -> void:
	running = false
	player.input_enabled = false
	player.scripted_input_x = 0.0
	var hud := get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	var ui := CinematicUI.new()
	ui.allow_skip = false
	add_child(ui)
	ui.letterbox(true, 0.01)
	ui.fade(1.0, 0.01)
	var bias := 110.0
	var zoom := Vector2.ONE
	if camera != null:
		bias = camera.vertical_bias
		zoom = camera.zoom
		camera.vertical_bias = 40.0
		camera.zoom = zoom * 1.8
		camera.snap()
	await get_tree().process_frame
	ui.fade(0.0, 0.6)
	if entrance != 0:
		# The title waits for touchdown: during the flight the camera sits on
		# Kael and his canopy, right where the centred title would go.
		await _fly_in(ui, zoom, bias)
		ui.letterbox(false, 0.6)
		ui.caption(intro_title, intro_sub, 2.2, Color(0.75, 0.92, 1.0))
		player.input_enabled = true
		running = true
		if hud != null:
			hud.visible = true
		await ui.wait(3.4)
		ui.queue_free()
		return
	ui.caption(intro_title, intro_sub, 2.2, Color(0.75, 0.92, 1.0))
	await ui.wait(1.2)
	player.scripted_input_x = 1.0
	if camera != null:
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(camera, "zoom", zoom, 1.2)
		tw.tween_property(camera, "vertical_bias", bias, 1.2)
	await ui.wait(0.8)
	ui.letterbox(false, 0.6)
	await ui.wait(0.3)
	player.input_enabled = true
	player.scripted_input_x = 0.0
	running = true
	if hud != null:
		hud.visible = true
	await ui.wait(1.6)
	ui.queue_free()


## Entrance by air: a skydive that opens into a parachute, or a glider
## run in from the left; the camera is wide while he flies and closes in
## as he lands. Returns once he is on the roof, running.
func _fly_in(ui: CinematicUI, zoom: Vector2, bias: float) -> void:
	var land := _respawn_at
	if camera != null:
		camera.zoom = zoom * 0.92
		camera.vertical_bias = 0.0
	if entrance == 1:
		player.global_position = land + Vector2(-560, -1900)
		player.velocity = Vector2(230, 200)
		player.freefall = true
		player.facing = 1
		player.reset_physics_interpolation()
		if camera != null:
			camera.snap()
		Audio.sfx(&"whoosh", null, -6.0)
		var t := 0.0
		while player.global_position.y < land.y - 560.0 and t < 4.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		player.start_glide(PlayerController.Glide.PARACHUTE)
	else:
		player.global_position = land + Vector2(-1200, -260)
		player.velocity = Vector2(480, 0)
		player.facing = 1
		player.reset_physics_interpolation()
		if camera != null:
			camera.snap()
		player.start_glide(PlayerController.Glide.GLIDER)
	# Hold the flight on course for the roof, then the landing.
	var t2 := 0.0
	while player.state == PlayerController.State.GLIDE and t2 < 9.0:
		await get_tree().physics_frame
		t2 += get_physics_process_delta_time()
	player.scripted_input_x = 1.0
	if camera != null:
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(camera, "zoom", zoom, 1.0)
		tw.tween_property(camera, "vertical_bias", bias, 1.0)
	await ui.wait(0.5)
	player.scripted_input_x = 0.0


func _on_shard(s: DataShard) -> void:
	shards_collected += 1
	shards_changed.emit(shards_collected, shards_total)
	var paid := Store.collect_shard(level_id(), s.name)
	if paid > 0:
		data_earned += paid
		data_earned_changed.emit(data_earned)


## This level's id ("level_04"), from its HUD.
func level_id() -> String:
	var hud := get_node_or_null(^"HUD")
	if hud != null and "level_id" in hud:
		return str(hud.get("level_id"))
	return name.to_lower()


func finish() -> void:
	if not running:
		return
	running = false
	# Cleared: nothing hunts him through the ending.
	get_tree().call_group(&"sentinels", &"stand_down")
	get_tree().call_group(&"mechs", &"stand_down")
	get_tree().call_group(&"bolts", &"fizzle")
	run_finished.emit(run_time)


func restart() -> void:
	get_tree().reload_current_scene()
