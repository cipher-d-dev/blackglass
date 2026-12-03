class_name SilhouetteCrowd
extends Node2D
## Many mocap silhouettes in ONE render: every member shares a SubViewport
## and an orthographic side camera (one texture, one draw call).
## Origin = left end of the crowd's ground line.

@export var width_px: float = 1600.0
@export var px_per_unit: float = 40.0
@export var height_units: float = 2.6
@export var res_scale: float = 1.0
@export var body_color: Color = Color(0.016, 0.022, 0.032)
@export var rim_color: Color = Color(1, 1, 1, 0.0)

var members: Array[Dictionary] = []
var _vp: SubViewport
var _sprite: Sprite2D
var _warm: int = 0
var _mat: ShaderMaterial
const GROUND := 0.15  # metres of view below the feet


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	# Budget phone GPUs (e.g. PowerVR) render MSAA in SubViewports as garbage.
	_vp.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("mobile") else Viewport.MSAA_4X
	_vp.size = Vector2i(int(width_px * res_scale), int(height_units * px_per_unit * res_scale))
	add_child(_vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = height_units
	cam.rotation_degrees = Vector3(0, -90, 0)
	cam.position = Vector3(-10.0, height_units * 0.5 - GROUND, width_px * 0.5 / px_per_unit)
	_vp.add_child(cam)
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SilhouetteModel.SHADER
	_mat.shader = sh
	_mat.set_shader_parameter("body", body_color)
	_mat.set_shader_parameter("rim", rim_color)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = _vp.get_texture()
	_sprite.scale = Vector2.ONE / res_scale
	_sprite.position = Vector2(0, -(height_units - GROUND) * px_per_unit)
	add_child(_sprite)
	_sprite.visible = false
	_warm = 2


## Add a person at x (px from the origin). Returns the member index.
func add_member(character: String, x_px: float, clip: String, facing: int = 1, speed: float = 1.0, size: float = 1.0) -> int:
	var model: Node3D = (load(SilhouetteModel.SCENES[character]) as PackedScene).instantiate()
	_vp.add_child(model)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = _mat
	var ap := AnimationPlayer.new()
	model.add_child(ap)
	ap.add_animation_library("", load(SilhouetteModel.LIB_PATH))
	model.scale = Vector3.ONE * size
	model.position = Vector3(randf_range(-2.0, 2.0), 0.0, x_px / px_per_unit)
	var m := {"model": model, "anim": ap, "vx": 0.0, "facing": facing}
	members.append(m)
	set_facing(members.size() - 1, facing)
	play(members.size() - 1, clip, speed)
	ap.seek(randf() * ap.current_animation_length, true)
	return members.size() - 1


func play(i: int, clip: String, speed: float = 1.0, blend: float = 0.2) -> void:
	var ap: AnimationPlayer = members[i].anim
	if ap.has_animation(clip):
		ap.play(clip, blend)
		ap.speed_scale = speed


func set_facing(i: int, facing: int) -> void:
	members[i].facing = facing
	(members[i].model as Node3D).rotation.y = 0.0 if facing >= 0 else PI


## Sink a member by `metres` over `time` (s): the "Falling" mocap is a
## mid-air flail with the hips at standing height, so a faller has to be
## lowered to lie flat on the ground.
func drop(i: int, metres: float, time: float = 0.35) -> void:
	var m := members[i].model as Node3D
	var tw := create_tween()
	tw.tween_property(m, "position:y", -metres * m.scale.y, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Walk / run along the ground at vx px/s.
func set_velocity(i: int, vx: float) -> void:
	members[i].vx = vx


## A member's feet / head in this node's 2D space.
func feet(i: int) -> Vector2:
	var p: Vector3 = (members[i].model as Node3D).position
	return Vector2(p.z * px_per_unit, 0.0)


func head(i: int) -> Vector2:
	return feet(i) + Vector2(0, -1.62 * px_per_unit * (members[i].model as Node3D).scale.y)


func _process(delta: float) -> void:
	if _warm > 0:
		_warm -= 1
		if _warm == 0 and _sprite != null:
			_sprite.visible = true
	# Hidden crowds (prebuilt film shots) neither render, animate nor move.
	var shown := is_visible_in_tree()
	var want := SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
	if _vp.render_target_update_mode != want:
		_vp.render_target_update_mode = want
		# A re-enabled viewport shows its stale last frame until it redraws:
		# keep the sprite hidden for two frames.
		if want == SubViewport.UPDATE_ALWAYS:
			_warm = 2
			_sprite.visible = false
		for m in members:
			(m.anim as AnimationPlayer).active = shown
	if not shown:
		return
	for m in members:
		if m.vx != 0.0:
			(m.model as Node3D).position.z += float(m.vx) * delta / px_per_unit
