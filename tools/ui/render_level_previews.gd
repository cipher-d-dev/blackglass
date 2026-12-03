extends SceneTree
## Snapshots of each level for the level-select cards: the real level at a
## characteristic spot (HUD hidden), Kael in frame. Writes
## assets/ui/levels/<level_id>.png (640x360).
##
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##   --resolution 1280x720 --script res://tools/ui/render_level_previews.gd

const OUT := "res://assets/ui/levels/"
## level index -> [player position, glide?]
const SPOTS := [
	[Vector2(3760, 40), false],
	[Vector2(5330, -210), false],
	[Vector2(4700, -840), false],
	[Vector2(4050, -40), false],
	[Vector2(4300, -900), true],
	[Vector2(7100, -820), true],
	[Vector2(8300, -500), false],
	[Vector2(11000, -340), false],
	[Vector2(3150, -40), false],
	[Vector2(15780, -760), false],
]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only := -1
	for a in OS.get_cmdline_user_args():
		only = int(a) - 1
	for i in Progress.LEVELS.size():
		if only >= 0 and i != only:
			continue
		var info: Dictionary = Progress.LEVELS[i]
		var lvl := (load(info.scene) as PackedScene).instantiate() as Level
		root.add_child(lvl)
		await process_frame
		for n in ["HUD", "Pause", "Debug"]:
			var c := lvl.get_node_or_null(n) as CanvasLayer
			if c != null:
				c.visible = false
		# Skill cards float over trick and glide zones: not in the snapshot.
		for z in lvl.find_children("*", "Area2D", true, false):
			if z is TrickZone or z is GlideZone:
				(z as CanvasItem).visible = false
		var p := lvl.player
		p.input_enabled = false
		p.respawn(SPOTS[i][0])
		if SPOTS[i][1]:
			p.velocity = Vector2(500, 0)
			p.start_glide(PlayerController.Glide.GLIDER)
		lvl.camera.snap()
		for k in 40:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		img.save_png(ProjectSettings.globalize_path(OUT + info.id + ".png"))
		print("wrote ", info.id)
		lvl.queue_free()
		await process_frame
		await process_frame
	quit()
