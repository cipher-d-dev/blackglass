class_name SilhouetteModel
extends Node2D
## A mocap-animated 3D character drawn as a 2D silhouette: the model is
## rendered side-on by an orthographic camera into a SubViewport and shown
## as a sprite. Origin = between the feet at the character's rest height.
## Used by the player and by story scenes.

const LIB_PATH := "res://assets/characters/anims.res"
const SCENES := {
	"castro": "res://assets/characters/castro.scn",
	"iris": "res://assets/characters/iris.scn",
	## Dir. Hale: his own mesh when assets/fbx/character/hale.fbx has been
	## built; until then he borrows Kael's (with a red rim).
	"hale": "res://assets/characters/hale.scn",
}

@export var character: String = "castro"
## On-screen pixels per metre (Kael is ~1.83 m tall).
@export var px_per_unit: float = 46.0
## Metres covered by the square render (fits flips and long vaults).
@export var view_units: float = 3.2
## Render supersampling. Raise it for close-ups.
@export var res_scale: float = 2.0
@export var body_color: Color = Color(0.016, 0.022, 0.032)
## Fresnel edge light (alpha 0 = pure black silhouette).
@export var rim_color: Color = Color(0.55, 0.85, 1.0, 0.0)
@export var start_clip: String = "idle"

var anim: AnimationPlayer
var facing: int = 1:
	set(v):
		facing = 1 if v >= 0 else -1
		_apply_flip()
var current: String = ""

var _vp: SubViewport
var _sprite: Sprite2D
var _warm: int = 0
var _model: Node3D
var _skel: Skeleton3D
var _hips: int = -1
var _mat: ShaderMaterial
var _cam: Camera3D

## Segment playback: freeze when the clip reaches this time (-1 = off).
var _hold_at: float = -1.0
## When set, the drawn body is shifted so the hips sit at this local point
## (airborne arcs, flips). NAN x = off.
var hips_anchor: Vector2 = Vector2(NAN, NAN)
var _anchor_off: Vector2 = Vector2.ZERO

static var _lib: AnimationLibrary
static var _shader: Shader

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
uniform vec4 body : source_color;
uniform vec4 rim : source_color;
void fragment() {
	float f = pow(clamp(1.0 - dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(body.rgb, rim.rgb, f * rim.a);
}
"""


func _ready() -> void:
	if _lib == null:
		_lib = load(LIB_PATH) as AnimationLibrary
		_shader = Shader.new()
		_shader.code = SHADER
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	# Budget phone GPUs (e.g. PowerVR) render MSAA in SubViewports as garbage.
	_vp.msaa_3d = Viewport.MSAA_DISABLED if OS.has_feature("mobile") else Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var path: String = SCENES.get(character, SCENES["castro"])
	if not ResourceLoader.exists(path):
		path = SCENES["castro"]
	_model = (load(path) as PackedScene).instantiate()
	_vp.add_child(_model)
	_skel = _model.get_node("Skeleton3D") as Skeleton3D
	_hips = _skel.find_bone("Hips")
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	for m in _model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = _mat
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.rotation_degrees = Vector3(0, -90, 0)
	_vp.add_child(_cam)
	anim = AnimationPlayer.new()
	_model.add_child(anim)
	anim.add_animation_library("", _lib)
	_sprite = Sprite2D.new()
	_sprite.texture = _vp.get_texture()
	add_child(_sprite)
	_sprite.visible = false
	_warm = 2
	_layout()
	set_colors(body_color, rim_color)
	if start_clip != "":
		play(start_clip, 0.0)


func _layout() -> void:
	var px := int(view_units * px_per_unit * res_scale)
	_vp.size = Vector2i(px, px)
	_cam.size = view_units
	# Camera centred 1 m up so the feet sit view_units/2 - 1 below centre.
	_cam.position = Vector3(-8.0, 1.0, 0.0)
	_sprite.position = Vector2(0, -1.0 * px_per_unit)
	_apply_flip()


func _apply_flip() -> void:
	if _sprite != null:
		_sprite.scale = Vector2(float(facing), 1.0) / res_scale


func set_colors(body: Color, rim: Color) -> void:
	body_color = body
	rim_color = rim
	if _mat != null:
		_mat.set_shader_parameter("body", body)
		_mat.set_shader_parameter("rim", rim)


func set_resolution(scale_factor: float) -> void:
	res_scale = scale_factor
	if _vp != null:
		_layout()


func _process(delta: float) -> void:
	if _warm > 0:
		_warm -= 1
		if _warm == 0 and _sprite != null:
			_sprite.visible = true
	# Hidden models (prebuilt film shots, etc.) don't render.
	if _vp != null:
		var want := SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
		if _vp.render_target_update_mode != want:
			_vp.render_target_update_mode = want
			# A re-enabled viewport shows its stale last frame until it
			# redraws: keep the sprite hidden for two frames.
			if want == SubViewport.UPDATE_ALWAYS:
				_warm = 2
				_sprite.visible = false
			if anim != null:
				anim.active = want == SubViewport.UPDATE_ALWAYS
	if anim != null and _hold_at >= 0.0 and anim.current_animation_position >= _hold_at:
		anim.seek(_hold_at, true)
		anim.speed_scale = 0.0
	if not is_nan(hips_anchor.x):
		var h := hips_2d()
		_anchor_off = _anchor_off.lerp(hips_anchor - h, 1.0 - exp(-18.0 * delta))
		set_body_offset(_anchor_off)
	elif _anchor_off != Vector2.ZERO:
		_anchor_off = _anchor_off.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))
		if _anchor_off.length() < 0.2:
			_anchor_off = Vector2.ZERO
		set_body_offset(_anchor_off)


## Play part of a clip: from `start` to `end` seconds, then hold that frame.
func segment(clip: String, start: float, end: float, speed: float = 1.0, blend: float = 0.1) -> void:
	if anim == null or not anim.has_animation(clip):
		return
	current = clip
	anim.play(clip, blend)
	anim.seek(start, true)
	anim.speed_scale = speed
	_hold_at = end


## Blend to a clip. `speed` scales playback; restart=true replays a one-shot.
func play(clip: String, blend: float = 0.15, speed: float = 1.0, restart: bool = false) -> void:
	if anim == null or not anim.has_animation(clip):
		return
	_hold_at = -1.0
	anim.speed_scale = speed
	if clip == current and not restart:
		return
	current = clip
	anim.play(clip, blend)
	if restart:
		anim.seek(0.0, true)


func clip_length(clip: String) -> float:
	return anim.get_animation(clip).length if anim != null and anim.has_animation(clip) else 0.0


## Hips position in this node's 2D space (for keeping airborne poses centred).
func hips_2d() -> Vector2:
	if _skel == null or _hips < 0:
		return Vector2(0, -px_per_unit)
	var p := _skel.global_transform * _skel.get_bone_global_pose(_hips).origin
	return Vector2(p.z * px_per_unit * float(facing), -p.y * px_per_unit)


## Shift the drawn body (e.g. so airborne hips stay on the collision centre).
func set_body_offset(o: Vector2) -> void:
	if _sprite != null:
		_sprite.position = Vector2(0, -1.0 * px_per_unit) + o


## A bone's position in this node's 2D space, as drawn (includes the body
## offset), e.g. "RightHand" to attach a prop. Returns NAN if missing.
func bone_2d(bone: String) -> Vector2:
	if _skel == null:
		return Vector2(NAN, NAN)
	var i := _skel.find_bone(bone)
	if i < 0:
		return Vector2(NAN, NAN)
	var p := _skel.global_transform * _skel.get_bone_global_pose(i).origin
	var off := _sprite.position - Vector2(0, -1.0 * px_per_unit)
	return Vector2(p.z * px_per_unit * float(facing), -p.y * px_per_unit) + off
