class_name RigActor
extends Node2D
## A RunnerRig puppet for story scenes. pose() blends to a named pose;
## move_to() runs to a point with the gameplay run cycle; face() turns.
## Origin = feet (the rig is planted automatically).

@export var rig_scale: float = 1.2
@export var blend_rate: float = 10.0

var rig: RunnerRig
var _target: Dictionary = RunnerRig.POSES["idle"].duplicate()
var _angles: Dictionary = RunnerRig.POSES["idle"].duplicate()
var _running: bool = false
var _phase: float = 0.0
var _facing: int = 1
## "run" or "walk" while cycling.
var cycle_mode: String = "run"
## Cycles per second of the run / walk loop.
var cycle_rate: float = 2.6


func _init() -> void:
	# Build the rig immediately so callers can style it before _ready runs
	# (a stage that isn't in the tree yet delays _ready).
	rig = RunnerRig.new()
	rig.name = "Rig"
	add_child(rig)


func _ready() -> void:
	var existing := get_node_or_null(^"Rig") as RunnerRig
	if existing != null:
		rig = existing
	rig.animate = true
	rig.scarf_wind = 0.2
	_apply_scale()


func face(dir: int) -> void:
	_facing = 1 if dir >= 0 else -1
	_apply_scale()


func pose(pose_name: String, rate: float = 10.0) -> void:
	_running = false
	blend_rate = rate
	_target = RunnerRig.POSES.get(pose_name, RunnerRig.POSES["idle"]).duplicate()


func snap_pose(pose_name: String) -> void:
	pose(pose_name)
	_angles = _target.duplicate()
	rig.set_pose_angles(_angles)


## Loop the run or walk cycle in place (tracking shots move the world instead).
func cycle(mode: String = "run", rate: float = 2.6) -> void:
	cycle_mode = mode
	cycle_rate = rate
	_running = true


## Silhouette look for a shot: rim colours follow that shot's backlight.
func light(warm: Color, cool: Color) -> void:
	rig.rim_warm = warm
	rig.rim_cool = cool


## Run to a point (global), then settle into `end_pose`.
func move_to(point: Vector2, time: float, end_pose: String = "idle") -> void:
	face(1 if point.x >= global_position.x else -1)
	_running = true
	var tw := create_tween()
	tw.tween_property(self, "global_position", point, time)
	await tw.finished
	pose(end_pose)


func _apply_scale() -> void:
	if rig != null:
		rig.scale = Vector2(rig_scale * float(_facing), rig_scale)


func _process(delta: float) -> void:
	if rig == null:
		return
	var target := _target
	if _running:
		_phase = fposmod(_phase + delta * cycle_rate * TAU, TAU)
		target = _run_cycle() if cycle_mode == "run" else _walk_cycle()
		rig.scarf_wind = lerpf(rig.scarf_wind, 1.0, 1.0 - exp(-4.0 * delta))
		rig.speed_lines = false
	else:
		rig.scarf_wind = lerpf(rig.scarf_wind, 0.15, 1.0 - exp(-2.0 * delta))
	var k := 1.0 - exp(-(30.0 if _running else blend_rate) * delta)
	for key: String in target:
		_angles[key] = lerpf(_angles.get(key, 0.0), target[key], k)
	rig.set_pose_angles(_angles)
	_apply_scale()  # rig_scale may be tweened (perspective moves).
	rig.position = Vector2(0, -rig.lowest_point() * rig_scale)


func _walk_cycle() -> Dictionary:
	var s := sin(_phase)
	var c := cos(_phase)
	return {
		"torso": 4.0, "head": -2.0 + 2.0 * s,
		"thigh_near": 8.0 + 24.0 * s, "shin_near": 8.0 + 24.0 * s - (6.0 + 30.0 * maxf(0.0, c)),
		"thigh_far": 8.0 - 24.0 * s, "shin_far": 8.0 - 24.0 * s - (6.0 + 30.0 * maxf(0.0, -c)),
		"arm_near": -18.0 * s, "fore_near": -18.0 * s + 20.0,
		"arm_far": 18.0 * s, "fore_far": 18.0 * s + 20.0,
	}


func _run_cycle() -> Dictionary:
	var s := sin(_phase)
	var c := cos(_phase)
	var thigh_near := 22.0 + 58.0 * s
	var thigh_far := 22.0 - 58.0 * s
	return {
		"torso": 20.0 + 2.0 * absf(s), "head": -10.0,
		"thigh_near": thigh_near, "shin_near": thigh_near - (20.0 + 95.0 * maxf(0.0, c)),
		"thigh_far": thigh_far, "shin_far": thigh_far - (20.0 + 95.0 * maxf(0.0, -c)),
		"arm_near": 10.0 - 62.0 * s, "fore_near": 10.0 - 62.0 * s + 80.0 + 25.0 * s,
		"arm_far": 10.0 + 62.0 * s, "fore_far": 10.0 + 62.0 * s + 80.0 - 25.0 * s,
	}
