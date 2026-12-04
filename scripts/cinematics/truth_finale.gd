class_name TruthFinale
extends EndingSequence
## Level 12's ending (owner's rewrite, 4 Dec: Hale wins).
## Hale waits at the terminal edge, holding Iris out over the track by one
## arm. Kael leaps off the front car and time all but stops: he hangs in the
## air, reaching, and can't get there. That is when Hale lets go. She drops
## onto the guideway in front of the train: sparks, the grind of the rail,
## her silhouette torn apart, a flash of red. Hale backs away; Kael lands too
## late and goes down at the edge. The line halts and the white-eyed drones
## come down, and it looks like an arrest, until their eyes turn red. They
## are his. They lift him away: "Good luck next time, Kael. Your efforts were
## for nothing." The last white eye types THANK YOU, COURIER., turns red
## and signs it: YOU DELIVERED EVERYTHING I NEEDED. — DIRECTOR HALE.
## Level 10's victory was Hale's plan all along (Act IV, option A).

@export var halt_lines: PackedStringArray = ["LINE 1 · HALTED", "BY ORDER OF SENTINEL"]
@export var won_lines: PackedStringArray = ["CLEARANCE · STAGE 2", "ACTIVE · DIR. HALE"]

const WHITE := Color(1, 1, 1, 1)
const RED := Color(1.0, 0.18, 0.12)
const HALE_RIM := Color(1.0, 0.32, 0.25, 0.55)
const IRIS_RIM := Color(0.85, 0.9, 1.0, 0.7)
## Hale's raised hand relative to his feet (the "taunt" clip held at 1.8 s,
## facing left), and Iris's hands relative to hers in the "hang" clip.
const HALE_HAND := Vector2(-31, -84)
const IRIS_HANDS := Vector2(0, -92)
const HOLD := 1.8
const HALE_SCALE := 1.2

var _hale: SilhouetteModel
var _iris: SilhouetteModel
var _edge := Vector2.ZERO
var _rail_y := 104.0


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
	var gw := level.get_node_or_null(^"Guideway") as Node2D
	if gw != null:
		_rail_y = gw.position.y
	_hale = _model("hale", _edge + Vector2(10, 0), HALE_RIM)
	_hale.scale = Vector2.ONE * HALE_SCALE
	_hale.facing = -1
	_hale.segment("taunt", HOLD, HOLD + 0.02, 1.0, 0.0)
	_iris = _model("iris", _hale.position + HALE_HAND * HALE_SCALE - IRIS_HANDS, IRIS_RIM)
	_iris.facing = 1
	_iris.play("hang", 0.0, 0.5)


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


func _cam_to(at: Vector2, seconds: float) -> void:
	if camera == null:
		return
	camera.target = null
	var ct := create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE)
	ct.tween_property(camera, "global_position", at, seconds)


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
	var anim := p.get_node_or_null(^"ModelAnimator") as PlayerModelAnimator

	# Run to the end of the front car and leap for her.
	var take_off := _edge.x - 340.0
	var t := 0.0
	while p.global_position.x < take_off and t < 5.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	p.scripted_input_x = 0.0
	p.velocity = Vector2(560.0, -760.0)
	p.call(&"_change_state", PlayerController.State.AIR)
	Audio.sfx(&"whoosh", null, 0.0)
	_cam_to(_edge + Vector2(-70, -150), 0.9)
	await get_tree().create_timer(0.24).timeout

	# Time all but stops. He hangs there, reaching. He can't get there.
	p.set_physics_process(false)
	_scale_time(0.12, 0.3)
	if anim != null:
		anim.cutscene("jump", 0.42, 0.44)
	var drift := create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE)
	drift.tween_property(p, "global_position", p.global_position + Vector2(30, -4), 4.2)
	Audio.music(false)
	Audio.set_intensity(0.0)
	await _real(0.7)
	ui.dialogue("KAEL", "IRIS!", 0.25, Color(0.45, 0.9, 1.0))
	await _real(1.2)
	# Hale looks at him. And opens his hand.
	_hale.segment("taunt", HOLD, HOLD + 0.25, 0.25, 0.1)
	await _real(0.5)
	_hale.segment("threaten", 0.3, 0.32, 1.0, 0.35)
	_iris.play("fall", 0.15)
	var fall_to := _rail_y - 6.0
	var drop := create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_property(_iris, "position:y", fall_to, 0.9)
	drop.parallel().tween_property(_iris, "position:x", _iris.position.x - 30.0, 0.9)
	await drop.finished

	# The rail.
	Engine.time_scale = 1.0
	_impact(Vector2(_iris.position.x, _rail_y))
	await _real(1.3)

	# Hale steps back from the edge, facing him. Time comes back; Kael lands.
	_hale.facing = -1
	_hale.play("walk_back", 0.2, 0.9)
	var back := create_tween().set_trans(Tween.TRANS_LINEAR)
	back.tween_property(_hale, "position:x", _edge.x + 300.0, 2.2)
	drift.kill()
	if anim != null:
		anim.cutscene("fall")
	_cam_to(_edge + Vector2(140, -190), 1.6)
	# Too late: he comes down on the platform, just past the edge.
	var from := p.global_position
	var land := Vector2(_edge.x + 70.0, _edge.y - 2.0)
	var arc := create_tween()
	arc.tween_method(func(k: float) -> void:
		p.global_position = from.lerp(land, k) + Vector2(0, -60.0 * sin(PI * k) * (1.0 - k)), 0.0, 1.0, 0.6)
	await arc.finished
	p.velocity = Vector2.ZERO
	p.set_physics_process(true)
	p.call(&"_change_state", PlayerController.State.GROUND)
	if anim != null:
		anim.cutscene("")
	Audio.sfx(&"land_hard", null, -2.0)
	_shake(5.0, 0.25)
	await ui.wait(0.5)
	# He goes down on one knee, facing Hale.
	p.facing = 1 if _hale.global_position.x > p.global_position.x else -1
	if anim != null:
		anim.cutscene("kneel")
	await back.finished
	_hale.play("idle", 0.3)
	await ui.wait(0.3)
	await ui.dialogue("KAEL", "Iris...", 1.4, Color(0.45, 0.9, 1.0))

	# The line stops. The white eyes come down. It looks like an arrest.
	_brake(3.2)
	_screens(halt_lines)
	Audio.sfx(&"lock_on", null, -2.0)
	var guards: Array[Node2D] = []
	for i in 2:
		var g := _drone(_hale.position + Vector2(-120 + i * 240, -800 - i * 60), WHITE)
		var gt := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		gt.tween_property(g, "global_position", _hale.position + Vector2(-46 + i * 92, -235), 2.2 + i * 0.3)
		guards.append(g)
	await ui.wait(2.8)
	# He isn't afraid of them. They're his.
	_hale.play("threaten", 0.3)
	await ui.wait(1.3)
	Audio.solemn(true)
	for g in guards:
		g.set(&"eye_color", RED)
		g.set(&"beam_alpha", 0.14)
	Audio.sfx(&"lock_on", null, 0.0)
	_screens(won_lines)
	await ui.wait(0.6)
	# He sees it: Hale won. All of it was Hale's.
	await ui.dialogue("KAEL", "It can't be.....", 1.6, Color(0.45, 0.9, 1.0))
	await ui.wait(0.3)
	_hale.play("taunt", 0.25)
	ui.dialogue("HALE", "Good luck next time, Kael.", 2.2, Color(1.0, 0.42, 0.34))
	await ui.wait(2.8)
	ui.dialogue("HALE", "Your efforts were for nothing.", 2.4, Color(1.0, 0.42, 0.34))
	await ui.wait(2.4)
	# Tractor beams: they lift him off the deck and away into the dawn.
	var beams := _tractor(guards, _hale)
	Audio.sfx(&"lock_on", null, -2.0)
	await ui.wait(0.9)
	_hale.segment("threaten", 0.3, 0.32, 1.0, 0.4)
	var rise := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rise.tween_property(_hale, "position:y", _hale.position.y - 90.0, 1.6)
	await rise.finished
	var lift := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	lift.tween_property(_hale, "position", _hale.position + Vector2(260, -1300), 4.5)
	for g in guards:
		lift.parallel().tween_property(g, "global_position", g.global_position + Vector2(260, -1300), 4.5)
	Audio.sfx(&"whoosh", null, -6.0)
	await ui.wait(3.2)
	beams.queue_free()

	# Silence. One white eye stays behind, beside Kael.
	var drone := _drone(p.global_position + Vector2(240, -720), WHITE)
	var dt := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	dt.tween_property(drone, "global_position", p.global_position + Vector2(-10, -170), 2.4)
	await dt.finished
	await ui.wait(0.8)
	var texts: Array[Node] = [drone, _hale]
	texts.append_array(guards)
	# The same words the white eye typed after Level 10, and then the truth:
	# it was Hale's drone all along. Kael did his work for him.
	var st := _type("THANK YOU, COURIER.", p.global_position + Vector2(-10, -330))
	texts.append(st)
	await ui.wait(0.09 * 19 + 1.4)
	drone.set(&"eye_color", RED)
	Audio.sfx(&"lock_on", null, -4.0)
	await ui.wait(0.8)
	texts.append(_type("YOU DELIVERED EVERYTHING I NEEDED.", p.global_position + Vector2(-10, -290)))
	await ui.wait(0.09 * 34 + 1.0)
	texts.append(_type("— DIRECTOR HALE", p.global_position + Vector2(-10, -250)))
	await ui.wait(3.0)

	Audio.solemn(false)
	await ui.fade(1.0, 2.2)
	for n in texts:
		if is_instance_valid(n):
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


## Cones of red light from each drone down around Hale, with bands that
## climb the beam.
func _tractor(from: Array[Node2D], target: Node2D) -> Node2D:
	var n := Node2D.new()
	n.z_index = 2
	level.add_child(n)
	var born := Time.get_ticks_msec() * 0.001
	n.set_process(true)
	n.draw.connect(func() -> void:
		var tm := Time.get_ticks_msec() * 0.001 - born
		var a := clampf(tm / 0.5, 0.0, 1.0)
		var body := target.global_position + Vector2(0, -50)
		for g in from:
			if not is_instance_valid(g):
				continue
			var top := g.global_position + Vector2(0, 14)
			var flick := 0.85 + 0.15 * sin(tm * 30.0 + top.x)
			var poly := PackedVector2Array([top + Vector2(-8, 0), top + Vector2(8, 0), body + Vector2(46, 58), body + Vector2(-46, 58)])
			n.draw_colored_polygon(poly, Color(1.0, 0.2, 0.15, 0.16 * a * flick))
			n.draw_line(top, body + Vector2(0, 40), Color(1.0, 0.5, 0.4, 0.35 * a), 2.0)
			# Bands climbing toward the drone.
			for b in 5:
				var k := fposmod(tm * 0.8 + b / 5.0, 1.0)
				var c := body.lerp(top, k) + Vector2(0, 58.0 * (1.0 - k))
				var hw := lerpf(46.0, 8.0, k)
				n.draw_line(c + Vector2(-hw, 0), c + Vector2(hw, 0), Color(1.0, 0.45, 0.35, 0.45 * a * (1.0 - k)), 2.0)
		# Glow around him.
		n.draw_circle(body, 54.0, Color(1.0, 0.25, 0.2, 0.08 * a)))
	var tick := Timer.new()
	tick.wait_time = 0.016
	tick.autostart = true
	tick.timeout.connect(n.queue_redraw)
	n.add_child(tick)
	return n


func _type(text: String, at: Vector2) -> SystemText:
	var st := SystemText.new()
	st.autostart = true
	st.text = text
	st.font_size = 28
	st.position = at
	level.add_child(st)
	return st


## She hits the guideway in front of the train: sparks along the rail, the
## grind, her silhouette torn apart and flung down the track, red on the
## screen for a moment.
func _impact(at: Vector2) -> void:
	Audio.sfx(&"land_hard", null, 2.0)
	Audio.sfx(&"glass", null, -2.0)
	Audio.sfx(&"explosion", null, -10.0)
	_shake(14.0, 0.5)
	for i in 2:
		var sp := CPUParticles2D.new()
		sp.one_shot = true
		sp.explosiveness = 0.85 if i == 0 else 0.0
		sp.amount = 90 if i == 0 else 60
		sp.lifetime = 0.7 if i == 0 else 1.4
		sp.direction = Vector2(-1, -0.5)
		sp.spread = 40.0 if i == 0 else 18.0
		sp.initial_velocity_min = 280.0
		sp.initial_velocity_max = 900.0
		sp.gravity = Vector2(0, 900)
		sp.scale_amount_min = 1.5
		sp.scale_amount_max = 4.0
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 0.95, 0.7))
		grad.set_color(1, Color(1, 0.35, 0.05, 0))
		sp.color_ramp = grad
		sp.position = at
		sp.z_index = 4
		level.add_child(sp)
		sp.emitting = true
		get_tree().create_timer(3.0).timeout.connect(sp.queue_free)
	_tear(_iris)
	_splatter()


## Blood on the lens: a few irregular blobs with droplets around them, that
## run a little and fade.
func _splatter() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(c)
	add_child(layer)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	var vs := get_viewport().get_visible_rect().size
	var blobs: Array = []   # [centre, radius, points, drip length]
	var spots := [Vector2(0.22, 0.3), Vector2(0.74, 0.22), Vector2(0.58, 0.68), Vector2(0.12, 0.78)]
	for i in spots.size():
		var ctr: Vector2 = spots[i] * vs + Vector2(rng.randf_range(-60, 60), rng.randf_range(-40, 40))
		var r := rng.randf_range(70.0, 150.0) * (1.0 if i < 2 else 0.7)
		var pts := PackedVector2Array()
		for k in 22:
			var ang := TAU * k / 22.0
			pts.append(Vector2.from_angle(ang) * r * rng.randf_range(0.65, 1.15))
		blobs.append([ctr, r, pts, rng.randf_range(80.0, 220.0)])
		for d in 9:
			var off := Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(1.2, 2.4)
			var rr := rng.randf_range(6.0, 22.0)
			var dp := PackedVector2Array()
			for k in 10:
				dp.append(Vector2.from_angle(TAU * k / 10.0) * rr * rng.randf_range(0.75, 1.1))
			blobs.append([ctr + off, rr, dp, rng.randf_range(0.0, 50.0)])
	var state := {"t": 0.0}
	c.draw.connect(func() -> void:
		var t: float = state.t
		var a := clampf(1.0 - (t - 0.9) / 1.2, 0.0, 1.0)
		var run := ease(clampf(t / 2.0, 0.0, 1.0), 0.6)
		for bl in blobs:
			var ctr: Vector2 = bl[0]
			var r: float = bl[1]
			var col := Color(0.42, 0.0, 0.02, 0.9 * a)
			var drip: float = bl[3] * run
			if drip > 2.0:
				c.draw_rect(Rect2(ctr.x - r * 0.12, ctr.y, r * 0.24, drip), col)
				c.draw_circle(ctr + Vector2(0, drip), r * 0.14, col)
			var pts: PackedVector2Array = (bl[2] as PackedVector2Array).duplicate()
			for k in pts.size():
				pts[k] += ctr
			c.draw_colored_polygon(pts, col)
			# A wet highlight.
			c.draw_circle(ctr + Vector2(-r * 0.3, -r * 0.3), r * 0.12, Color(0.9, 0.3, 0.3, 0.25 * a)))
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_method(func(v: float) -> void:
		state.t = v
		c.queue_redraw(), 0.0, 2.2, 2.2)
	tw.tween_callback(layer.queue_free)


## Freeze the model's current frame and break it into pieces that tumble
## away down the track.
func _tear(m: SilhouetteModel) -> void:
	var src := m.get_node_or_null(^"Sprite2D") as Sprite2D
	var tex: Texture2D = null
	for c in m.get_children():
		if c is Sprite2D:
			src = c
	if src != null and src.texture != null:
		tex = ImageTexture.create_from_image(src.texture.get_image())
	if tex == null:
		m.visible = false
		return
	var w := tex.get_width()
	var h := tex.get_height()
	# Torn along two jagged lines: head and shoulders, torso, legs.
	var cuts := [0, int(h * 0.38), int(h * 0.55), h]
	var gx := src.global_transform
	for i in 3:
		var piece := Sprite2D.new()
		piece.texture = tex
		piece.region_enabled = true
		piece.region_rect = Rect2(0, cuts[i], w, cuts[i + 1] - cuts[i])
		piece.modulate = m.modulate
		piece.z_index = 2
		level.add_child(piece)
		var local := Vector2(0, (cuts[i] + cuts[i + 1]) * 0.5 - h * 0.5)
		piece.global_transform = gx
		piece.global_position = gx * local
		var dir := Vector2(-1.0 - i * 0.6, -0.6 + i * 0.35)
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(piece, "global_position", piece.global_position + dir * (420.0 + i * 160.0) + Vector2(0, 260), 1.1)
		tw.tween_property(piece, "rotation", piece.rotation + (-2.4 + i * 1.7), 1.1)
		tw.tween_property(piece, "modulate:a", 0.0, 0.5).set_delay(0.7)
		tw.chain().tween_callback(piece.queue_free)
	m.visible = false


func _drone(at: Vector2, eye: Color) -> Node2D:
	var d := (load("res://scripts/enemies/drone_visual.gd") as GDScript).new() as Node2D
	d.set(&"eye_color", eye)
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
