class_name PlayerAudio
extends Node
## Turns the courier's movement into sound: footsteps on the run cycle,
## jumps, landings, slides, rolls, vaults, tricks, head bumps, hits, pulse
## and death. Listens to signals only; no gameplay logic here.

@export var player: PlayerController

var _step_phase: float = 0.0
var _step_index: int = 0


func _ready() -> void:
	if player == null:
		player = get_parent() as PlayerController
	if player == null:
		return
	player.jumped.connect(func(kind: StringName) -> void:
		Audio.sfx(&"whoosh" if kind == &"wall" else &"jump", player.global_position))
	player.landed.connect(func(impact: float) -> void:
		if impact > 900.0:
			Audio.sfx(&"land_hard", player.global_position)
		elif impact > 250.0:
			Audio.sfx(&"land", player.global_position, linear_to_db(clampf(impact / 900.0, 0.35, 1.0))))
	player.head_bumped.connect(func() -> void: Audio.sfx(&"head_bump", player.global_position))
	player.trick_performed.connect(func(_n: String) -> void: Audio.sfx(&"trick"))
	player.hurt.connect(func(_hp: int) -> void: Audio.sfx(&"hurt"))
	player.vaulted.connect(func() -> void: Audio.sfx(&"whoosh", player.global_position, -3.0))
	player.state_changed.connect(_on_state)
	if player.health != null:
		player.health.died.connect(func() -> void: Audio.sfx(&"death"))
	var pulse := player.get_node_or_null(^"Pulse") as PulseAbility
	if pulse != null:
		pulse.pulsed.connect(func(_hits: int) -> void: Audio.sfx(&"pulse"))


func _on_state(_old: PlayerController.State, new: PlayerController.State) -> void:
	match new:
		PlayerController.State.SLIDE:
			Audio.sfx(&"slide", player.global_position)
		PlayerController.State.ROLL:
			Audio.sfx(&"whoosh", player.global_position, -2.0, 0.15)
		PlayerController.State.LEDGE_CLIMB:
			Audio.sfx(&"step_1", player.global_position)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var running := player.state == PlayerController.State.GROUND and absf(player.velocity.x) > 60.0
	var wall_running := player.state == PlayerController.State.WALL_RUN
	if not running and not wall_running:
		_step_phase = 0.0
		return
	# Two steps per run cycle, matching the animator's stride length.
	var speed := absf(player.velocity.x) if running else absf(player.velocity.y)
	_step_phase += speed * delta / 87.5
	if _step_phase >= 1.0:
		_step_phase -= 1.0
		_step_index = (_step_index + 1) % 3
		Audio.sfx(StringName("step_%d" % _step_index), player.global_position, 0.0, 0.1)
