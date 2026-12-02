class_name Level
extends Node2D
## Shared level logic: spawn, checkpoints, fall-out respawn and a run timer.
## Checkpoints are found automatically anywhere under this node.

signal run_finished(time: float)
signal shards_changed(collected: int, total: int)
signal player_respawned
signal trick_done(trick_name: String, total: int)

## Set by the opening sequence: play the run-in handoff when the level loads.
static var play_intro: bool = false

@export var player: PlayerController
@export var camera: FollowCamera
@export var spawn_point: Marker2D
## Falling below this Y respawns the player at the last checkpoint.
@export var kill_y: float = 600.0

var run_time: float = 0.0
var running: bool = true
var shards_total: int = 0
var shards_collected: int = 0
var tricks_performed: int = 0
var _respawn_at: Vector2


func _ready() -> void:
	GameSettings.load_settings()
	Audio.music(true)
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
		_intro()
	for sh in find_children("*", "DataShard", true, false):
		shards_total += 1
		(sh as DataShard).collected.connect(_on_shard)
	shards_changed.emit.call_deferred(shards_collected, shards_total)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if running:
		run_time += delta
	_update_music_intensity()
	if player.global_position.y > kill_y:
		respawn_player()


func respawn_player() -> void:
	player.respawn(_respawn_at)
	if camera != null:
		camera.snap()
	player_respawned.emit()


func _on_player_died() -> void:
	# Short beat so the hit reads, then back to the checkpoint.
	player.input_enabled = false
	await get_tree().create_timer(0.6).timeout
	player.input_enabled = true
	respawn_player()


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


## Opening handoff: Castro is already running when the level appears; the
## letterbox slides away and control arrives mid-stride.
func _intro() -> void:
	running = false
	player.input_enabled = false
	player.scripted_input_x = 1.0
	player.velocity.x = player.tuning.max_run_speed
	var hud := get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = false
	var ui := CinematicUI.new()
	ui.allow_skip = false
	add_child(ui)
	ui.flash(0.6)  # Continue out of the film's white flash.
	await ui.letterbox(true, 0.01)
	# If the level opens inside a room with a window, run through it first.
	var glass := get_node_or_null(^"Glass") as GlassPane
	var t := 0.0
	if glass != null:
		# Through the window, out over the drop, and landed on the roof below.
		while not (glass.broken and player.global_position.x > glass.global_position.x + 60.0 and player.is_on_floor()) and t < 3.5:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
	else:
		await ui.wait(0.7)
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


func _on_shard(_s: DataShard) -> void:
	shards_collected += 1
	shards_changed.emit(shards_collected, shards_total)


func finish() -> void:
	if not running:
		return
	running = false
	run_finished.emit(run_time)


func restart() -> void:
	get_tree().reload_current_scene()
