class_name TruthFinale
extends EndingSequence
## Level 12's ending (Act IV, agreed 4 Dec). Kael reaches the front car of
## Hale's train. SENTINEL halts the line: the city stops streaming past.
## The screens hold Hale for the city. Iris is freed from the cab, and the
## white-eyed drone comes down and hands Kael its off-switch:
##   COURIER. ONE LAST DELIVERY.  /  MY OFF-SWITCH.  /  HALCYON SHOULD DECIDE.
## Then HALCYON / THE END, the credits, and STORY COMPLETE.
## Kael's own lines stay reactions only (his motivation is left open).

@export var halt_lines: PackedStringArray = ["LINE 1 · HALTED", "BY ORDER OF SENTINEL"]
@export var hale_lines: PackedStringArray = ["DIR. HALE · DETAINED", "HELD FOR THE CITY OF HALCYON"]

const WHITE := Color(0.95, 0.97, 1.0)


func _play(run_time: float) -> void:
	Engine.time_scale = 1.0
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

	var t := 0.0
	while p.global_position.x < stop_x and t < 4.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	p.scripted_input_x = 0.0
	if camera != null:
		camera.target = null
		var ct := create_tween().set_trans(Tween.TRANS_SINE)
		ct.tween_property(camera, "global_position", p.global_position + camera_offset, 1.8)

	# SENTINEL stops the line: the city slows to a standstill.
	Audio.sfx(&"lock_on", null, -2.0)
	_brake(3.2)
	_shake(10.0, 1.2)
	_screens(halt_lines)
	await ui.subtitle("SENTINEL HAS STOPPED THE LINE", 2.4, Color(0.6, 0.92, 1.0))
	Audio.set_intensity(0.0)
	Audio.music(false)
	await ui.wait(0.6)
	_screens(hale_lines)
	await ui.wait(1.4)

	# The cab door: Iris.
	await ui.dialogue("IRIS", "Kael? You came. Again.", 1.6)
	await ui.dialogue("KAEL", "Can you stand?", 1.3, Color(0.45, 0.9, 1.0))
	await ui.dialogue("IRIS", "Every screen in Halcyon is showing his orders. Stage 2 is finished.", 2.0)
	await ui.wait(0.4)

	# The white eye comes down with one last delivery.
	var drone := (load("res://scripts/enemies/drone_visual.gd") as GDScript).new() as Node2D
	drone.set(&"eye_color", Color(1, 1, 1, 1))
	drone.set(&"auto_sweep", false)
	drone.set(&"beam_angle", 90.0)
	drone.set(&"beam_alpha", 0.06)
	drone.set(&"drift", 6.0)
	drone.scale = Vector2(0.9, 0.9)
	drone.global_position = p.global_position + Vector2(260, -700)
	level.add_child(drone)
	var dt := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	dt.tween_property(drone, "global_position", p.global_position + Vector2(230, -250), 2.4)
	Audio.sfx(&"device_beep", null, -4.0)
	await dt.finished
	var lines := ["COURIER. ONE LAST DELIVERY.", "MY OFF-SWITCH.", "HALCYON SHOULD DECIDE."]
	var texts: Array[Node] = [drone]
	for i in lines.size():
		var st := SystemText.new()
		st.autostart = true
		st.text = lines[i]
		st.font_size = 28
		st.position = p.global_position + Vector2(230, -370 + i * 56)
		level.add_child(st)
		texts.append(st)
		await ui.wait(0.06 * lines[i].length() + 1.0)
	await ui.wait(1.6)

	await ui.fade(1.0, 1.4)
	for n in texts:
		n.queue_free()
	ui.letterbox(false, 0.0)
	await ui.caption(outro_title, outro_sub, 3.4)
	var film := EpilogueFilm.new()
	get_tree().root.add_child(film)
	ui.fade(0.0, 0.0)
	await film.roll_credits()
	await ui.fade(1.0, 0.0)
	film.queue_free()
	ui.fade(0.0, 0.8)
	results_title = "STORY COMPLETE"
	await _show_results(run_time, -1.0)
	finished = true


## Everything that sells the speed eases to a stop.
func _brake(time: float) -> void:
	for n in level.find_children("*", "Parallax2D", true, false):
		var px := n as Parallax2D
		if px.autoscroll != Vector2.ZERO:
			create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(px, "autoscroll", Vector2.ZERO, time)
	for g in level.find_children("*", "Node2D", true, false):
		if not g is Guideway:
			continue
		create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(g, "speed", 0.0, time)
	var streaks := level.get_node_or_null(^"Weather") as CanvasLayer
	if streaks != null:
		for c in streaks.get_children():
			if c is CanvasItem:
				create_tween().tween_property(c, "modulate:a", 0.0, time)


func _screens(lines: PackedStringArray) -> void:
	for path in screens:
		var b := get_node_or_null(path) as Billboard
		if b == null:
			continue
		b.mode = 0
		b.show_silhouette = false
		b.lines = lines
	Audio.sfx(&"lock_on", null, -8.0)


func _shake(amount: float, time: float) -> void:
	if camera != null and camera.has_method(&"shake"):
		camera.call(&"shake", amount, time)
