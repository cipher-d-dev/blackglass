class_name TruthFinale
extends EndingSequence
## Level 12's ending (Act IV; owner's rewrite 4 Dec: a tragic ending).
## Hale waits at the edge of the city-edge terminal, holding Iris out over
## the track. Kael leaps off the front car; time slows; before he can reach
## her, Hale lets go. Kael lands too late. SENTINEL halts the line and its
## drones take Hale (DIR. HALE · DETAINED). In the silence the white-eyed
## drone comes down: COURIER. ONE LAST DELIVERY. / MY OFF-SWITCH. /
## HALCYON SHOULD DECIDE. Then HALCYON / THE END, the credits, STORY COMPLETE.
## Kael's own words stay reactions only (his motivation is left open).

@export var halt_lines: PackedStringArray = ["LINE 1 · HALTED", "BY ORDER OF SENTINEL"]
@export var hale_lines: PackedStringArray = ["DIR. HALE · DETAINED", "HELD FOR THE CITY OF HALCYON"]

const WHITE := Color(1, 1, 1, 1)
const HALE_RIM := Color(1.0, 0.32, 0.25, 0.9)
const IRIS_RIM := Color(0.85, 0.9, 1.0, 0.7)
## Iris hangs off the platform lip by her hands (the "hang" clip: hands
## about this far above her feet); Hale kneels at the edge gripping her.
const IRIS_HANDS := Vector2(0, -92)

var _hale: SilhouetteModel
var _iris: SilhouetteModel
var _edge := Vector2.ZERO


func _ready() -> void:
	super()
	_stage.call_deferred()


## Hale and Iris are there from the start: Kael sees them as he runs the
## front car.
func _stage() -> void:
	var term := level.get_node_or_null(^"Geometry/S9_Terminal") as Node2D
	if term == null:
		return
	_edge = term.position
	_hale = _model("hale", _edge + Vector2(30, 0), HALE_RIM)
	_hale.scale = Vector2.ONE * 1.06
	_hale.facing = -1
	_hale.segment("kneel", 2.7, 2.74, 1.0, 0.0)
	_iris = _model("iris", _edge + Vector2(-10, 4) - IRIS_HANDS, IRIS_RIM)
	_iris.facing = 1
	_iris.play("hang", 0.0)


func _model(character: String, pos: Vector2, rim: Color) -> SilhouetteModel:
	var m := SilhouetteModel.new()
	m.character = character
	m.rim_color = rim
	m.position = pos
	m.z_index = 1
	level.add_child(m)
	return m


func _real(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _scale_time(to: float, seconds: float) -> void:
	var tw := create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(Engine, "time_scale", to, seconds)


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
	if _hale == null:
		_stage()

	# Run to the end of the front car and leap for the platform.
	var take_off := _edge.x - 200.0
	var t := 0.0
	while p.global_position.x < take_off and t < 5.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	p.scripted_input_x = 0.0
	p.velocity = Vector2(640.0, -720.0)
	p.call(&"_change_state", PlayerController.State.AIR)
	Audio.sfx(&"whoosh", null, 0.0)
	if camera != null:
		camera.target = null
		var ct := create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE)
		ct.tween_property(camera, "global_position", _edge + Vector2(-60, -170), 1.2)

	# Slow motion: he's in the air, she's right there.
	_scale_time(0.2, 0.25)
	await _real(0.55)
	ui.dialogue("KAEL", "IRIS!", 0.25, Color(0.45, 0.9, 1.0))
	await _real(1.1)

	# Hale opens his hand.
	_hale.segment("stand_up", 0.4, 1.2, 0.8, 0.25)
	_iris.play("fall", 0.2)
	Audio.music(false)
	Audio.set_intensity(0.0)
	var drop := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_property(_iris, "position:y", _iris.position.y + 900.0, 1.1)
	drop.parallel().tween_property(_iris, "modulate:a", 0.0, 0.5).set_delay(0.6)
	_scale_time(0.45, 0.6)
	await _real(1.6)
	_scale_time(1.0, 0.5)

	# He lands too late. Hale backs away.
	t = 0.0
	while p.state != PlayerController.State.GROUND and t < 3.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_shake(6.0, 0.3)
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	_hale.facing = 1
	_hale.play("walk", 0.2, 1.2)
	back.tween_property(_hale, "position:x", _edge.x + 330.0, 1.4)
	if camera != null:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(camera, "global_position", _edge + Vector2(170, -190), 1.8)
	await ui.wait(0.6)
	# Kael turns back to the edge and goes down on one knee.
	p.facing = -1
	var anim := p.get_node_or_null(^"ModelAnimator") as PlayerModelAnimator
	if anim != null:
		anim.cutscene("kneel")
	await back.finished

	# SENTINEL stops the line and takes him.
	_hale.facing = -1
	_hale.play("idle", 0.3)
	Audio.sfx(&"lock_on", null, -2.0)
	_brake(3.2)
	_screens(halt_lines)
	var guards: Array[Node2D] = []
	for i in 3:
		var g := _white_drone(_hale.position + Vector2(-160 + i * 160, -760 - i * 80))
		var gt := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		gt.tween_property(g, "global_position", _hale.position + Vector2(-140 + i * 140, -230 - (i % 2) * 50), 1.8 + i * 0.2)
		guards.append(g)
	await ui.wait(1.4)
	_hale.play("kneel", 0.3)
	_screens(hale_lines)
	await ui.wait(2.6)

	# Silence. The white eye comes down beside him.
	var drone := _white_drone(p.global_position + Vector2(240, -720))
	var dt := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	dt.tween_property(drone, "global_position", p.global_position + Vector2(220, -250), 3.0)
	await dt.finished
	await ui.wait(0.8)
	var lines := ["COURIER. ONE LAST DELIVERY.", "MY OFF-SWITCH.", "HALCYON SHOULD DECIDE."]
	var texts: Array[Node] = [drone]
	texts.append_array(guards)
	for i in lines.size():
		var st := SystemText.new()
		st.autostart = true
		st.text = lines[i]
		st.font_size = 28
		st.position = p.global_position + Vector2(220, -370 + i * 56)
		level.add_child(st)
		texts.append(st)
		await ui.wait(0.09 * lines[i].length() + 1.8)
	await ui.wait(2.2)

	await ui.fade(1.0, 2.2)
	for n in texts:
		n.queue_free()
	ui.letterbox(false, 0.0)
	await ui.caption(outro_title, outro_sub, 3.6)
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


func _white_drone(at: Vector2) -> Node2D:
	var d := (load("res://scripts/enemies/drone_visual.gd") as GDScript).new() as Node2D
	d.set(&"eye_color", WHITE)
	d.set(&"auto_sweep", false)
	d.set(&"beam_angle", 90.0)
	d.set(&"beam_alpha", 0.06)
	d.set(&"drift", 6.0)
	d.scale = Vector2(0.9, 0.9)
	d.global_position = at
	level.add_child(d)
	return d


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
