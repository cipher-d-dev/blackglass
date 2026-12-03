class_name FinaleSequence
extends EndingSequence
## Level 10's ending (agreed 3 Dec, ending A): Kael reaches the transmitter
## console and presses the key (his real "button" clip). The screens stop
## showing his face and show Director Hale's festival order instead. The
## failsafe trips: every SENTINEL drone in the sky dies and drops. Silence.
## Then one drone with a white eye comes down to him, and types:
##   THANK YOU, COURIER.  /  NOW OPERATING INDEPENDENTLY.
## HALCYON / TO BE CONTINUED, then the results.

## Screens that expose Hale (billboards), in order.
@export var hale_lines: PackedStringArray = ["ORDER 0417 · FESTIVAL", "AUTHORISED · DIR. HALE"]
## Where the white-eyed drone settles, relative to Kael.
@export var drone_offset: Vector2 = Vector2(230, -190)

const FONT_TYPE := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const DroneVisualScript := preload("res://scripts/enemies/drone_visual.gd")


func _play(run_time: float) -> void:
	var p := level.player
	p.input_enabled = false
	p.scripted_input_x = 1.0
	var hud := level.get_node_or_null(^"HUD") as CanvasLayer
	ui = CinematicUI.new()
	ui.allow_skip = false
	level.add_child(ui)
	ui.letterbox(true, 0.6)
	if hud != null:
		hud.visible = false
	for b in get_tree().get_nodes_in_group(&"bosses"):
		if b.has_method(&"stand_down"):
			b.call(&"stand_down")

	# Walk up to the console.
	var t := 0.0
	while p.global_position.x < stop_x and t < 4.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	p.scripted_input_x = 0.0
	await ui.wait(0.5)
	if camera != null:
		camera.target = null
		var ct := create_tween().set_trans(Tween.TRANS_SINE)
		ct.tween_property(camera, "global_position", p.global_position + camera_offset, 1.6)

	# The key: his own hand on the console.
	var anim := p.get_node_or_null(^"ModelAnimator") as PlayerModelAnimator
	if anim != null:
		anim.cutscene("button")
	await ui.wait(1.1)
	Audio.sfx(&"device_beep")
	await ui.wait(0.3)
	ui.flash(0.4)
	Audio.sfx(&"pulse", null, 2.0)
	_shake(14.0, 0.6)
	await ui.wait(0.8)
	if anim != null:
		anim.cutscene("idle")

	# The screens turn: Hale's order, not Kael's face.
	for path in screens:
		var b := get_node_or_null(path) as Billboard
		if b == null:
			continue
		b.mode = 0
		b.show_silhouette = false
		b.lines = hale_lines
		Audio.sfx(&"lock_on", null, -6.0)
		await ui.wait(0.35)
	await ui.subtitle("KEY TRANSMITTED · CITYWIDE", 2.0, Color(0.6, 0.92, 1.0))

	# Failsafe: SENTINEL drops out of the sky.
	Audio.set_intensity(0.0)
	Audio.music(false)
	var sky := level.get_node_or_null(^"SkyDrones")
	var drones: Array[Node2D] = []
	if sky != null:
		for d in sky.get_children():
			if d is Node2D:
				drones.append(d)
	for d in get_tree().get_nodes_in_group(&"sentinels"):
		if d is Node2D and not drones.has(d):
			drones.append(d)
	for d in drones:
		if d.has_method(&"stand_down"):
			d.call(&"stand_down")
		d.set_process(false)
		d.set_physics_process(false)
		var vis: Node = d if d.get(&"eye_color") != null else d.get_node_or_null(^"Visual")
		if vis != null and vis.get(&"eye_color") != null:
			vis.set(&"eye_color", Color(0.15, 0.15, 0.17))
			vis.set(&"beam_enabled", false)
			vis.set(&"animate", false)
			if vis is CanvasItem:
				(vis as CanvasItem).queue_redraw()
		var fall := create_tween().set_parallel(true)
		fall.tween_property(d, "position:y", d.position.y + 1400.0, randf_range(1.4, 2.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(randf_range(0.0, 0.8))
		fall.tween_property(d, "rotation", randf_range(-1.5, 1.5), 1.8).set_delay(randf_range(0.0, 0.6))
	Audio.sfx(&"drone_down", null, 0.0)
	await ui.wait(0.6)
	Audio.sfx(&"drone_down", null, -6.0)
	await ui.wait(2.6)  # Silence.

	# One drone comes down to him. Its eye is white.
	var watcher := DroneVisualScript.new() as Node2D
	watcher.set(&"eye_color", Color(1, 1, 1))
	watcher.set(&"beam_alpha", 0.05)
	watcher.set(&"auto_sweep", false)
	watcher.set(&"beam_angle", -40.0)
	watcher.scale = Vector2(0.9, 0.9)
	level.add_child(watcher)
	var rest := p.global_position + drone_offset
	watcher.global_position = rest + Vector2(160, -700)
	var dt := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	dt.tween_property(watcher, "global_position", rest, 3.0)
	await ui.wait(3.4)
	var txt := SystemText.new()
	txt.trigger_range = 1e6
	txt.font_size = 28
	txt.text = "THANK YOU, COURIER."
	level.add_child(txt)
	txt.global_position = rest + Vector2(-120, -130)
	await ui.wait(3.2)
	txt.queue_free()
	var txt2 := SystemText.new()
	txt2.trigger_range = 1e6
	txt2.font_size = 28
	txt2.text = "NOW OPERATING INDEPENDENTLY."
	level.add_child(txt2)
	txt2.global_position = rest + Vector2(-200, -130)
	await ui.wait(3.6)
	var up := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	up.tween_property(watcher, "global_position", rest + Vector2(300, -900), 2.0)
	await ui.wait(1.0)
	txt2.queue_free()
	await ui.fade(1.0, 1.2)
	await ui.wait(0.6)
	Audio.music(true)
	Audio.theme(true)
	await ui.caption("HALCYON", "TO BE CONTINUED", 3.4)
	ui.fade(0.0, 0.6)
	ui.letterbox(false, 0.4)
	await _show_results(run_time, -1.0)
	finished = true


func _shake(amount: float, time: float) -> void:
	if camera != null and camera.has_method(&"shake"):
		camera.call(&"shake", amount, time)
