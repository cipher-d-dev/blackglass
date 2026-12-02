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


func _ready() -> void:
	rig = get_node_or_null(^"Rig") as RunnerRig
	if rig == null:
		rig = RunnerRig.new()
		rig.name = "Rig"
		add_child(rig)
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
		_phase = fposmod(_phase + delta * 2.6 * TAU, TAU)
		target = _run_cycle()
		rig.scarf_wind = lerpf(rig.scarf_wind, 1.0, 1.0 - exp(-4.0 * delta))
		rig.speed_lines = false
	else:
		rig.scarf_wind = lerpf(rig.scarf_wind, 0.15, 1.0 - exp(-2.0 * delta))
	var k := 1.0 - exp(-(30.0 if _running else blend_rate) * delta)
	for key: String in target:
		_angles[key] = lerpf(_angles.get(key, 0.0), target[key], k)
	rig.set_pose_angles(_angles)
	rig.position = Vector2(0, -rig.lowest_point() * rig_scale)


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
