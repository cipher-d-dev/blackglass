class_name Level
extends Node2D
## Shared level logic: spawn, checkpoints, fall-out respawn and a run timer.
## Checkpoints are found automatically anywhere under this node.

signal run_finished(time: float)
signal shards_changed(collected: int, total: int)
signal player_respawned
signal trick_done(trick_name: String, total: int)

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
	for sh in find_children("*", "DataShard", true, false):
		shards_total += 1
		(sh as DataShard).collected.connect(_on_shard)
	shards_changed.emit.call_deferred(shards_collected, shards_total)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if running:
		run_time += delta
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


func _on_checkpoint(cp: Checkpoint) -> void:
	_respawn_at = cp.global_position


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
