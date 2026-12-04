extends SceneTree
## Converts the Mixamo FBX sources (assets/fbx/, editor-only, excluded from
## export) into compact game resources:
##   assets/characters/<name>.scn         mesh + skeleton, no materials/textures
##   assets/characters/anims.res          AnimationLibrary, root motion removed
## Bone names lose their "mixamorigN_" prefix so one library drives everyone.
## Run: godot --headless --path . --script res://tools/characters/build_characters.gd

const SRC := "res://assets/fbx/"
const OUT := "res://assets/characters/"
## Share of each surface's triangles kept by _decimate.
const KEEP_RATIO := 0.15

## clip name -> [source file, loop]
const CLIPS := {
	"idle": ["character/Idle.fbx", true],
	"sprint": ["character/Sprint.fbx", true],
	"jump": ["character/Running Jump.fbx", false],
	"fall": ["character/Falling Idle.fbx", true],
	"roll": ["character/Falling To Roll.fbx", false],
	"slide": ["character/Running Slide.fbx", false],
	"vault_1": ["character/vault-skill(1).fbx", false],
	"vault_2": ["character/vault-skill(2).fbx", false],
	"vault_3": ["character/vault-skill(3).fbx", false],
	"vault_4": ["character/vault-skill(4).fbx", false],
	"hang": ["character/Hanging Idle.fbx", true],
	"hang_enter": ["character/Idle To Braced Hang.fbx", false],
	"climb": ["character/Braced Hang To Crouch.fbx", false],
	"flip": ["character/Front Flip.fbx", false],
	"flip_twist": ["character/Front Twist Flip.fbx", false],
	"flip_kick": ["character/Flip Kick.fbx", false],
	"hit": ["character/Hit Reaction.fbx", false],
	"push": ["character/Push.fbx", false],
	"button": ["character/Button Pushing.fbx", false],
	"cheer": ["Film/Cheering.fbx", true],
	"cheer_b": ["Film/Cheering (1).fbx", true],
	"cheer_sit": ["Film/Cheering While Sitting.fbx", true],
	"clap": ["Film/Clapping.fbx", true],
	"clap_stand": ["Film/Standing Clap.fbx", true],
	"clap_sit": ["Film/Sitting Clap.fbx", true],
	"fist_pump": ["Film/Fist Pump.fbx", true],
	"fall_over": ["Film/Falling.fbx", false],
	"gather": ["Film/Gathering Objects.fbx", false],
	"run_panic": ["Film/Goofy Running.fbx", true],
	"injured": ["Film/Injured Idle.fbx", true],
	"injured_hurt": ["Film/Injured Hurting Idle.fbx", true],
	"kneel": ["Film/Kneeling Down.fbx", false],
	"stand_up": ["Film/Standing.fbx", false],
	"walk_start": ["Film/Start Walking.fbx", false],
	"walk": ["Film/Walking.fbx", true],
	"sky_idle": ["skydive/Falling Idle.fbx", true],
	"sky_fall": ["skydive/Falling.fbx", true],
	"sky_land": ["skydive/Falling To Landing.fbx", false],
	"drive": ["vehicle/Driving.fbx", true],
	"car_enter": ["vehicle/Entering Car.fbx", false],
	"car_exit": ["vehicle/Exiting Car.fbx", false],
	"sit_pose": ["vehicle/Male Sitting Pose.fbx", true],
	"walk_back": ["character/Walking Backwards.fbx", true],
	"threaten": ["character/Threatening.fbx", false],
	"taunt": ["character/Taunt.fbx", false],
}

const CHARACTERS := {"castro": "character/castro.fbx", "iris": "character/iris.fbx", "hale": "character/hale.fbx"}


static func clean_bone(n: String) -> String:
	var i := n.find("_")
	return n.substr(i + 1) if n.begins_with("mixamorig") and i >= 0 else n


func _init() -> void:
	for name in CHARACTERS:
		if not FileAccess.file_exists(SRC + CHARACTERS[name]):
			print("skip ", name, ": no ", CHARACTERS[name])
			continue
		_build_character(name, SRC + CHARACTERS[name])
	var lib := AnimationLibrary.new()
	for clip in CLIPS:
		var spec: Array = CLIPS[clip]
		var a := _clip(SRC + spec[0], spec[1])
		if a != null:
			lib.add_animation(clip, a)
	var err := ResourceSaver.save(lib, OUT + "anims.res", ResourceSaver.FLAG_COMPRESS)
	print("anims.res: ", lib.get_animation_list().size(), " clips, err=", err)
	quit()


## Keep each vertex's four strongest bone influences, renormalised.
static func _four_bones(arrays: Array) -> Array:
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var nv := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if nv == 0 or bones.size() == nv * 4:
		return arrays
	var per := bones.size() / nv
	var nb := PackedInt32Array()
	var nw := PackedFloat32Array()
	nb.resize(nv * 4)
	nw.resize(nv * 4)
	for v in nv:
		var pairs: Array = []
		for k in per:
			pairs.append([weights[v * per + k], bones[v * per + k]])
		pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		var sum := 0.0
		for k in 4:
			sum += float(pairs[k][0])
		for k in 4:
			nb[v * 4 + k] = int(pairs[k][1])
			nw[v * 4 + k] = float(pairs[k][0]) / sum if sum > 0.0 else (1.0 if k == 0 else 0.0)
	arrays[Mesh.ARRAY_BONES] = nb
	arrays[Mesh.ARRAY_WEIGHTS] = nw
	return arrays


## Simplify a surface with Godot's LOD generator: pick the generated LOD
## nearest `ratio` of the triangles, then drop the vertices it no longer uses.
static func _decimate(arrays: Array, ratio: float) -> Array:
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tris := idx.size() / 3
	if tris < 400:
		return arrays
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	im.generate_lods(25.0, 60.0, [])
	var best: PackedInt32Array = idx
	var want := int(tris * ratio)
	for l in im.get_surface_lod_count(0):
		var li := im.get_surface_lod_indices(0, l)
		if absi(li.size() / 3 - want) < absi(best.size() / 3 - want):
			best = li
	# Compact: only the vertices the chosen indices use, in first-use order.
	var remap := {}
	var order := PackedInt32Array()
	var out_idx := PackedInt32Array()
	out_idx.resize(best.size())
	for i in best.size():
		var v := best[i]
		if not remap.has(v):
			remap[v] = order.size()
			order.append(v)
		out_idx[i] = remap[v]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var nv := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for a in Mesh.ARRAY_MAX:
		var src = arrays[a]
		if src == null or a == Mesh.ARRAY_INDEX:
			continue
		var per: int = src.size() / nv
		var dst = src.duplicate()
		dst.resize(order.size() * per)
		for j in order.size():
			for k in per:
				dst[j * per + k] = src[order[j] * per + k]
		out[a] = dst
	out[Mesh.ARRAY_INDEX] = out_idx
	print("  decimated %d -> %d tris, %d -> %d verts" % [tris, out_idx.size() / 3, nv, order.size()])
	return out


func _build_character(name: String, path: String) -> void:
	var src: Node = (load(path) as PackedScene).instantiate()
	var skel := src.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var root := Node3D.new()
	root.name = name.capitalize()
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	root.add_child(sk)
	for b in skel.get_bone_count():
		sk.add_bone(clean_bone(skel.get_bone_name(b)))
	for b in skel.get_bone_count():
		sk.set_bone_parent(b, skel.get_bone_parent(b))
		sk.set_bone_rest(b, skel.get_bone_rest(b))
		sk.set_bone_pose_position(b, skel.get_bone_rest(b).origin)
		sk.set_bone_pose_rotation(b, skel.get_bone_rest(b).basis.get_rotation_quaternion())
		sk.set_bone_pose_scale(b, skel.get_bone_rest(b).basis.get_scale())
	sk.owner = root
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		var m := mi as MeshInstance3D
		var mesh := ArrayMesh.new()
		var srcmesh := m.mesh as ArrayMesh
		for s in srcmesh.get_surface_count():
			var arrays := srcmesh.surface_get_arrays(s)
			# Silhouettes need positions, normals and skin weights only.
			arrays[Mesh.ARRAY_TEX_UV] = null
			arrays[Mesh.ARRAY_TEX_UV2] = null
			arrays[Mesh.ARRAY_TANGENT] = null
			arrays[Mesh.ARRAY_COLOR] = null
			for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
				arrays[c] = null
			# Phones: a black silhouette ~90 px tall needs a fraction of the
			# scan's triangles, and 4 bone weights skin as well as 8.
			arrays = _four_bones(arrays)
			arrays = _decimate(arrays, 1.0 if name == "hale" else KEEP_RATIO)
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var out := MeshInstance3D.new()
		out.name = "Body"
		out.mesh = mesh
		var skin := m.skin.duplicate() as Skin
		for i in skin.get_bind_count():
			skin.set_bind_name(i, clean_bone(skin.get_bind_name(i)))
		out.skin = skin
		sk.add_child(out)
		out.owner = root
		out.skeleton = NodePath("..")
		print(name, ": surface verts ", (mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, OUT + name + ".scn", ResourceSaver.FLAG_COMPRESS)
	print(name, ".scn err=", err)
	root.free()
	src.free()


func _clip(path: String, loop: bool) -> Animation:
	var n: Node = (load(path) as PackedScene).instantiate()
	var ap := n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var a := (ap.get_animation("mixamo_com")).duplicate(true) as Animation
	n.free()
	for t in a.get_track_count():
		var p := str(a.track_get_path(t))
		var parts := p.split(":")
		a.track_set_path(t, NodePath("Skeleton3D:" + clean_bone(parts[1])))
		# Remove horizontal root motion: the game moves the body.
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D and parts[1].ends_with("Hips"):
			var z0 := (a.track_get_key_value(t, 0) as Vector3).z
			var x0 := (a.track_get_key_value(t, 0) as Vector3).x
			for k in a.track_get_key_count(t):
				var v := a.track_get_key_value(t, k) as Vector3
				a.track_set_key_value(t, k, Vector3(x0, v.y, z0))
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	return a
