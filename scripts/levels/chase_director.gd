class_name ChaseDirector
extends Node
## Runs a chase between two x positions: launches the hunter when the player
## passes start_x, calls it off at end_x, and resets it if the player
## respawns so the chase restarts cleanly.

signal chase_started
signal chase_ended

@export var level: Level
@export var hunter: ChaseHunter
@export var start_x: float = 0.0
@export var end_x: float = 1000.0

var running: bool = false
var finished: bool = false


func _ready() -> void:
	if level == null or hunter == null:
		push_error("ChaseDirector: level and hunter must be assigned.")
		set_physics_process(false)
		return
	level.player_respawned.connect(_on_respawn)


func _physics_process(_delta: float) -> void:
	var p := level.player
	if p == null:
		return
	var x := p.global_position.x
	if not running and not finished and x > start_x and x < end_x - 200.0:
		running = true
		hunter.activate(p.global_position + Vector2(-560.0, -320.0))
		chase_started.emit()
	elif running and x >= end_x:
		running = false
		finished = true
		hunter.deactivate()
		chase_ended.emit()


func _on_respawn() -> void:
	if finished:
		return
	running = false
	hunter.reset_to(level.player.global_position + Vector2(-800.0, -400.0))
