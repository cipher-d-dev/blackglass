extends Node2D
## Opening film (~55 s), silhouette cinema built in-engine: rigged silhouette
## characters animated every frame, backlit graphic sets, a moving camera,
## fast cuts and almost no text. Ends on Castro's foot striking the floor ->
## white flash -> Level 1, where the game itself smashes him through the
## server-room glass.
##
## Story canon (owner-approved): Castro, Engineer Iris Vale, Halcyon. The
## failsafe, the faction and Iris's own role are left open.

const NEXT_SCENE := "res://scenes/levels/level_01_rooftops.tscn"
const RED := Color(1.0, 0.28, 0.16)
const CYAN := Color(0.45, 0.92, 1.0)
const GOLD := Color(1.0, 0.78, 0.45)
const INK := Color(0.012, 0.014, 0.02)
const SCAN_IMAGE := "res://assets/opening/bg_scan.jpg"

var ui: CinematicUI
var cam: Camera2D
var stage: Node2D
var _done: bool = false


func _ready() -> void:
	cam = Camera2D.new()
	cam.position = Vector2(640, 360)
	add_child(cam)
	cam.make_current()
	ui = CinematicUI.new()
	add_child(ui)
	ui.fade(1.0, 0.01)
	Audio.music(true)
	Audio.set_intensity(0.0)
	_play.call_deferred()


# --------------------------------------------------------------------------
# Helpers
# --------------------------------------------------------------------------

func _new_stage() -> Node2D:
	if stage != null:
		stage.queue_free()
	stage = Node2D.new()
	add_child(stage)
	move_child(stage, 0)
	cam.position = Vector2(640, 360)
	cam.zoom = Vector2.ONE
	cam.offset = Vector2.ZERO
	cam.rotation = 0.0
	return stage


func _actor(parent: Node, pos: Vector2, s: float, warm: Color, cool: Color, kit := true) -> RigActor:
	var a := RigActor.new()
	a.rig_scale = s
	a.position = pos
	parent.add_child(a)
	a.rig.body_color = INK
	a.rig.far_color = INK.lightened(0.05)
	a.light(warm, cool)
	if not kit:
		a.rig.show_scarf = false
		a.rig.show_bag = false
		a.rig.show_device = false
		a.rig.show_hood = randf() < 0.3
	else:
		a.rig.show_device = false
	return a


func _crowd(parent: Node, count: int, y: float, x0: float, x1: float, s: float, warm: Color, cool: Color) -> Array[RigActor]:
	var out: Array[RigActor] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = count * 31 + int(y)
	for i in count:
		var a := _actor(parent, Vector2(lerpf(x0, x1, (float(i) + rng.randf() * 0.6) / float(count)), y + rng.randf_range(-6, 6)),
			s * rng.randf_range(0.85, 1.1), warm, cool, false)
		a.face(-1 if rng.randf() < 0.5 else 1)
		out.append(a)
	return out


func _backdrop(parent: Node, top: Color, bottom: Color, glow: Color, center := Vector2(0.5, 0.78), radius := 600.0, shafts := 0) -> GlowBackdrop:
	var b := GlowBackdrop.new()
	b.position = Vector2(-400, -120)
	b.size = Vector2(2100, 960)
	b.top_color = top
	b.bottom_color = bottom
	b.glow_color = glow
	b.glow_center = center
	b.glow_radius = radius
	b.shafts = shafts
	parent.add_child(b)
	return b


func _skyline(parent: Node, base: float, hmin: float, hmax: float, body: Color, lit: float, seed_v: int) -> SkylineLayer:
	var l := SkylineLayer.new()
	l.bake = false
	l.seed_value = seed_v
	l.width = 2200.0
	l.position = Vector2(-460, 0)
	l.base_y = base
	l.height_range = Vector2(hmin, hmax)
	l.width_range = Vector2(40, 120)
	l.body_color = body
	l.rim_color = Color(1, 1, 1, 0.06)
	l.fog_color = Color(0, 0, 0, 0)
	l.lit_ratio = lit
	l.warm_ratio = 0.7
	l.window_size = Vector2(3, 3)
	l.window_spacing = Vector2(8, 9)
	l.sign_chance = 0.0
	parent.add_child(l)
	return l


func _push(to_zoom: float, time: float, to_pos := Vector2(-1, -1)) -> void:
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cam, "zoom", Vector2.ONE * to_zoom, time)
	if to_pos.x >= 0.0:
		tw.tween_property(cam, "position", to_pos, time)


func _shake(amount: float, time: float) -> void:
	if ui.skipping:
		return
	var tw := create_tween()
	var steps := int(time / 0.035)
	for i in steps:
		var k := 1.0 - float(i) / float(steps)
		tw.tween_property(cam, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * amount * k, 0.035)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.05)


# --------------------------------------------------------------------------
# The film
# --------------------------------------------------------------------------

func _play() -> void:
	ui.skip_requested.connect(_finish, CONNECT_ONE_SHOT)
	await ui.letterbox(true, 0.01)
	await _shot_festival()
	await _shot_watched()
	await _shot_eye()
	await _shot_blast()
	await _shot_panic()
	await _shot_swarm()
	await _shot_castro()
	await _shot_feet()
	await _shot_gap()
	await _shot_iris()
	await _shot_room()
	await _shot_hands()
	await _shot_found()
	await _shot_sprint()
	_finish()


## 1. Halcyon, festival night: a black skyline against a gold sky, fireworks,
## a cheering crowd, calm cyan drones.
func _shot_festival() -> void:
	var st := _new_stage()
	_backdrop(st, Color(0.03, 0.05, 0.12), Color(0.85, 0.5, 0.28), Color(1.0, 0.75, 0.45, 0.7), Vector2(0.5, 0.9), 760.0)
	var fw := Fireworks.new()
	fw.area = Rect2(-150, 30, 1600, 260)
	fw.interval = 0.3
	st.add_child(fw)
	_skyline(st, 600.0, 160.0, 430.0, Color(0.05, 0.05, 0.08), 0.22, 41)
	_skyline(st, 650.0, 90.0, 240.0, INK, 0.12, 7)
	var lights := StringLights.new()
	lights.position = Vector2(-120, 470)
	lights.end_point = Vector2(1500, -40)
	lights.sag = 90.0
	lights.alive_ratio = 1.0
	st.add_child(lights)
	var people := _crowd(st, 30, 622.0, -260.0, 1560.0, 0.8, GOLD, CYAN)
	for i in people.size():
		people[i].snap_pose("cheer" if i % 3 == 0 else "idle")
	for d in [[Vector2(-100, 210), Vector2(700, 180)], [Vector2(1500, 260), Vector2(900, 240)]]:
		var dv := DroneVisual.new()
		dv.eye_color = CYAN
		dv.beam_alpha = 0.05
		dv.beam_length = 420.0
		dv.position = d[0]
		st.add_child(dv)
		create_tween().tween_property(dv, "position", d[1], 7.0)
	await ui.fade(0.0, 1.2)
	_push(1.1, 6.5, Vector2(660, 380))
	await ui.caption("HALCYON", "UNITY FESTIVAL NIGHT", 3.0, Color(1.0, 0.95, 0.85))
	await ui.wait(1.8)


## 2. Being watched: people walk under a giant screen of scanned faces while
## a drone glides over and tracking frames lock onto heads.
func _shot_watched() -> void:
	var st := _new_stage()
	_backdrop(st, Color(0.02, 0.04, 0.08), Color(0.16, 0.3, 0.42), Color(0.5, 0.85, 1.0, 0.5), Vector2(0.5, 0.35), 520.0)
	var screen := GiantScreen.new()
	screen.position = Vector2(640, 250)
	screen.size = Vector2(560, 300)
	if ResourceLoader.exists(SCAN_IMAGE):
		screen.image = load(SCAN_IMAGE)
	st.add_child(screen)
	var people := _crowd(st, 14, 626.0, -200.0, 1500.0, 1.15, Color(0.6, 0.85, 1.0, 0.7), CYAN)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for a in people:
		a.cycle("walk", rng.randf_range(0.8, 1.1))
		var dir := -1 if rng.randf() < 0.5 else 1
		a.face(dir)
		create_tween().tween_property(a, "position:x", a.position.x + float(dir) * rng.randf_range(120, 220), 5.5)
	var dv := DroneVisual.new()
	dv.eye_color = CYAN
	dv.beam_alpha = 0.1
	dv.beam_length = 520.0
	dv.scale = Vector2(1.6, 1.6)
	dv.position = Vector2(-120, 120)
	st.add_child(dv)
	create_tween().tween_property(dv, "position", Vector2(1100, 150), 5.5)
	var br := ScanBrackets.new()
	br.targets.assign([people[3], people[6], people[8], people[11], people[1]])
	br.head_offset = Vector2(0, -98)
	br.box = 42.0
	st.add_child(br)
	_push(1.05, 5.0, Vector2(700, 360))
	for i in 5:
		await ui.wait(0.6)
		br.shown = i + 1
		Audio.sfx(&"ui_click", null, -6.0)
	await ui.wait(1.6)


## 3. Close on a drone's eye: cyan... then red.
func _shot_eye() -> void:
	var st := _new_stage()
	_backdrop(st, Color(0.01, 0.015, 0.03), Color(0.05, 0.08, 0.14), Color(0.4, 0.8, 1.0, 0.35), Vector2(0.5, 0.5), 400.0)
	var dv := DroneVisual.new()
	dv.eye_color = CYAN
	dv.beam_enabled = false
	dv.scale = Vector2(9.5, 9.5)
	dv.position = Vector2(640, 300)
	st.add_child(dv)
	_push(1.15, 3.2)
	await ui.wait(1.3)
	var tw := create_tween()
	tw.tween_property(dv, "eye_color", RED, 0.12)
	dv.alert = 1.0
	Audio.sfx(&"lock_on")
	_shake(4.0, 0.2)
	await ui.wait(1.9)


## 4. The blast: the central tower erupts; fireworks die.
func _shot_blast() -> void:
	var st := _new_stage()
	var back := _backdrop(st, Color(0.03, 0.05, 0.12), Color(0.7, 0.42, 0.26), Color(1.0, 0.7, 0.4, 0.5), Vector2(0.5, 0.9), 700.0)
	var fw := Fireworks.new()
	fw.area = Rect2(0, 40, 1300, 220)
	fw.interval = 0.35
	st.add_child(fw)
	_skyline(st, 640.0, 120.0, 300.0, INK, 0.15, 12)
	var tower := ColorRect.new()
	tower.color = INK
	tower.position = Vector2(585, 120)
	tower.size = Vector2(120, 560)
	st.add_child(tower)
	var boom := Explosion.new()
	boom.position = Vector2(645, 260)
	boom.scale_factor = 1.6
	st.add_child(boom)
	await ui.wait(0.9)
	boom.detonate()
	fw.stop()
	Audio.sfx(&"explosion")
	Audio.set_intensity(0.6)
	ui.flash(0.45)
	_shake(18.0, 0.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(back, "modulate", Color(1.4, 0.7, 0.55), 1.8)
	_push(1.12, 2.6)
	await ui.wait(2.6)


## 5. Blackout: screens flip to BLACKOUT PROTOCOL, red beams, the crowd runs.
func _shot_panic() -> void:
	var st := _new_stage()
	_backdrop(st, Color(0.08, 0.01, 0.01), Color(0.95, 0.28, 0.12), Color(1.0, 0.35, 0.15, 0.7), Vector2(0.5, 0.7), 650.0, 4)
	var screen := GiantScreen.new()
	screen.position = Vector2(640, 250)
	screen.size = Vector2(500, 230)
	if ResourceLoader.exists(SCAN_IMAGE):
		screen.image = load(SCAN_IMAGE)
	st.add_child(screen)
	var beams: Array[DroneVisual] = []
	for p in [Vector2(260, 80), Vector2(1040, 70)]:
		var dv := DroneVisual.new()
		dv.eye_color = RED
		dv.alert = 0.6
		dv.beam_alpha = 0.22
		dv.beam_length = 760.0
		dv.beam_spread = 10.0
		dv.auto_sweep = false
		dv.scale = Vector2(1.5, 1.5)
		dv.position = p
		st.add_child(dv)
		beams.append(dv)
	var people := _crowd(st, 18, 628.0, -300.0, 1600.0, 1.35, RED, Color(1.0, 0.6, 0.4, 0.6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for a in people:
		a.cycle("run", rng.randf_range(2.6, 3.4))
		var dir := -1 if a.position.x < 640.0 else 1
		a.face(dir)
		create_tween().tween_property(a, "position:x", a.position.x + float(dir) * rng.randf_range(500, 800), 3.6)
	Audio.set_intensity(1.0)
	await ui.wait(0.5)
	screen.switch_to_alarm()
	Audio.sfx(&"lock_on", null, -4.0)
	for i in beams.size():
		var tw := create_tween().set_loops(2)
		tw.tween_property(beams[i], "beam_angle", 35.0 if i == 0 else -35.0, 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(beams[i], "beam_angle", -25.0 if i == 0 else 25.0, 0.9).set_trans(Tween.TRANS_SINE)
	_shake(5.0, 0.4)
	_push(1.08, 4.6)
	await ui.wait(4.2)


## 5b. SENTINEL takes the sky: a formation of red-eyed drones sweeps in
## over the burning city, searchlights raking the streets.
func _shot_swarm() -> void:
	var st := _new_stage()
	_backdrop(st, Color(0.05, 0.01, 0.02), Color(0.75, 0.2, 0.1), Color(1.0, 0.3, 0.15, 0.6), Vector2(0.5, 1.0), 760.0)
	_skyline(st, 680.0, 160.0, 420.0, INK, 0.02, 57)
	var swarm := Node2D.new()
	swarm.position = Vector2(-700, 0)
	st.add_child(swarm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for row in 3:
		for col in 6:
			var dv := DroneVisual.new()
			dv.eye_color = RED
			dv.alert = 1.0
			dv.beam_alpha = 0.07 if (row + col) % 2 == 0 else 0.0
			dv.beam_length = 600.0
			dv.beam_angle = rng.randf_range(-20, 20)
			var s := 0.55 + 0.25 * float(row)
			dv.scale = Vector2(s, s)
			dv.position = Vector2(float(col) * 170.0 + float(row) * 60.0 + rng.randf_range(-20, 20), 120.0 + float(row) * 80.0)
			swarm.add_child(dv)
	create_tween().tween_property(swarm, "position:x", 900.0, 4.0).set_trans(Tween.TRANS_SINE)
	Audio.sfx(&"bolt_fire", null, -6.0)
	_push(1.1, 4.0, Vector2(640, 340))
	await ui.wait(3.8)


## 6. Castro on a rooftop, backlit by the fire. He turns, and runs.
func _shot_castro() -> void:
	var st := _new_stage()
	_backdrop(st, Color(0.05, 0.02, 0.03), Color(0.9, 0.35, 0.16), Color(1.0, 0.45, 0.2, 0.75), Vector2(0.62, 0.95), 680.0)
	var smoke := SkyBackdrop.new()
	smoke.size = Vector2(1900, 720)
	smoke.position = Vector2(-300, -60)
	smoke.zenith_color = Color(0, 0, 0, 0)
	smoke.mid_color = Color(0, 0, 0, 0)
	smoke.horizon_color = Color(0, 0, 0, 0)
	smoke.glow_color = Color(1, 0.4, 0.2, 0.0)
	smoke.glow_center_x = 0.6
	smoke.searchlight_count = 2
	smoke.searchlight_color = Color(1.0, 0.3, 0.2, 0.08)
	st.add_child(smoke)
	_skyline(st, 650.0, 120.0, 340.0, INK.lightened(0.02), 0.04, 23)
	var roof := ColorRect.new()
	roof.color = INK
	roof.position = Vector2(-300, 600)
	roof.size = Vector2(1300, 300)
	st.add_child(roof)
	var rim := ColorRect.new()
	rim.color = Color(1.0, 0.5, 0.25, 0.8)
	rim.position = Vector2(-300, 598)
	rim.size = Vector2(1300, 3)
	st.add_child(rim)
	var castro := _actor(st, Vector2(480, 600), 2.8, Color(1.0, 0.5, 0.25, 0.95), Color(1.0, 0.7, 0.5, 0.4))
	castro.snap_pose("idle")
	castro.rig.scarf_wind = 0.6
	_push(1.12, 4.2, Vector2(560, 400))
	ui.caption("CASTRO", "", 2.2, Color(1.0, 0.92, 0.85))
	await ui.wait(2.2)
	castro.pose("look_up", 6.0)
	await ui.wait(0.9)
	castro.face(1)
	castro.cycle("run", 3.0)
	Audio.sfx(&"whoosh", null, -4.0)
	create_tween().tween_property(castro, "position:x", 1500.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await ui.wait(1.0)


## 7. Tracking shot on his running legs; the city streaks past.
func _shot_feet() -> void:
	var st := _new_stage()
	_backdrop(st, Color(0.06, 0.02, 0.03), Color(0.7, 0.25, 0.12), Color(1.0, 0.45, 0.2, 0.6), Vector2(0.5, 0.6), 600.0)
	var streaks := Node2D.new()
	st.add_child(streaks)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 28:
		var r := ColorRect.new()
		r.color = Color(1.0, 0.75, 0.5, rng.randf_range(0.08, 0.3))
		r.position = Vector2(rng.randf_range(0, 2800), rng.randf_range(60, 560))
		r.size = Vector2(rng.randf_range(80, 260), 2)
		streaks.add_child(r)
	create_tween().tween_property(streaks, "position:x", -1500.0, 2.6)
	var ledge := ColorRect.new()
	ledge.color = INK
	ledge.position = Vector2(-300, 560)
	ledge.size = Vector2(1900, 200)
	st.add_child(ledge)
	var castro := _actor(st, Vector2(640, 560), 6.5, Color(1.0, 0.55, 0.3, 0.95), Color(1.0, 0.75, 0.6, 0.4))
	castro.face(1)
	castro.cycle("run", 3.0)
	castro.rig.speed_lines = true
	for i in 6:
		Audio.sfx(StringName("step_%d" % (i % 3)), null, 4.0)
		await ui.wait(0.38)


## 7b. Wide: he leaps a rooftop gap against the burning skyline and lands
## in a roll, still running. The parkour promise of the game.
func _shot_gap() -> void:
	var st := _new_stage()
	_backdrop(st, Color(0.06, 0.02, 0.03), Color(0.95, 0.38, 0.16), Color(1.0, 0.5, 0.22, 0.8), Vector2(0.5, 0.95), 720.0)
	_skyline(st, 640.0, 140.0, 380.0, Color(0.09, 0.04, 0.04), 0.03, 31)
	for r in [Rect2(-400, 520, 900, 300), Rect2(760, 560, 900, 300)]:
		var roof := ColorRect.new()
		roof.color = INK
		roof.position = r.position
		roof.size = r.size
		st.add_child(roof)
		var rim := ColorRect.new()
		rim.color = Color(1.0, 0.55, 0.3, 0.85)
		rim.position = r.position - Vector2(0, 2)
		rim.size = Vector2(r.size.x, 3)
		st.add_child(rim)
	var castro := _actor(st, Vector2(-80, 520), 1.9, Color(1.0, 0.55, 0.3, 0.95), Color(1.0, 0.75, 0.6, 0.4))
	castro.face(1)
	castro.cycle("run", 3.0)
	_push(1.05, 3.6, Vector2(700, 380))
	var run := create_tween()
	run.tween_property(castro, "position:x", 470.0, 0.9)
	await ui.wait(0.9)
	castro.pose("leap", 30.0)
	Audio.sfx(&"jump")
	var arc := create_tween().set_parallel(true)
	arc.tween_property(castro, "position:x", 840.0, 0.75)
	var up := create_tween()
	up.tween_property(castro, "position:y", 400.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.tween_property(castro, "position:y", 560.0, 0.39).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await ui.wait(0.75)
	Audio.sfx(&"land_hard")
	castro.pose("tuck", 30.0)
	var roll := create_tween().set_parallel(true)
	roll.tween_property(castro.rig, "rotation", TAU, 0.35)
	roll.tween_property(castro, "position:x", 980.0, 0.35)
	await ui.wait(0.35)
	castro.rig.rotation = 0.0
	castro.cycle("run", 3.0)
	create_tween().tween_property(castro, "position:x", 1600.0, 1.0)
	await ui.wait(1.0)


## 7c. Meanwhile: Iris alone in the server room, hurt, clutching the device.
## A red light passes outside the glass; she pulls the device in.
func _shot_iris() -> void:
	var st := _new_stage()
	var room := PerspectiveRoom.new()
	room.position = Vector2(-80, -40)
	room.size = Vector2(1440, 800)
	room.back = Rect2(470, 180, 500, 330)
	st.add_child(room)
	var iris := _actor(st, Vector2(700, 600), 3.2, Color(1.0, 0.5, 0.25, 0.9), CYAN, false)
	iris.rig.coat_color = Color(0.07, 0.07, 0.09)
	iris.rig.show_hood = false
	iris.rig.show_device = true
	iris.face(-1)
	iris.snap_pose("slumped")
	cam.zoom = Vector2(1.25, 1.25)
	cam.position = Vector2(640, 420)
	_push(1.35, 3.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(room, "alarm", 0.6, 0.6)
	tw.tween_property(room, "sweep", 1.0, 2.6)
	await ui.wait(1.2)
	iris.pose("reach", 3.0)
	await ui.wait(0.8)
	iris.pose("slumped", 4.0)
	create_tween().tween_property(room, "alarm", 0.0, 0.8)
	await ui.wait(1.2)


## 8. The server room: Iris slumped by the window; Castro runs in and kneels.
func _shot_room() -> void:
	var st := _new_stage()
	var room := PerspectiveRoom.new()
	room.position = Vector2(-80, -40)
	room.size = Vector2(1440, 800)
	room.back = Rect2(470, 180, 500, 330)
	st.add_child(room)
	var iris := _actor(st, Vector2(880, 600), 1.9, Color(1.0, 0.5, 0.25, 0.9), CYAN, false)
	iris.rig.coat_color = Color(0.07, 0.07, 0.09)
	iris.rig.show_hood = false
	iris.face(-1)
	iris.snap_pose("slumped")
	var castro := _actor(st, Vector2(-120, 640), 3.4, Color(1.0, 0.5, 0.25, 0.9), CYAN)
	castro.face(1)
	_push(1.06, 4.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(castro, "position", Vector2(700, 620), 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(castro, "rig_scale", 2.2, 1.6)
	castro.cycle("run", 2.6)
	await ui.wait(1.6)
	castro._apply_scale()
	castro.pose("kneel", 9.0)
	await ui.wait(2.2)


## 9. Extreme close-up: the device passes from her hand to his.
func _shot_hands() -> void:
	var st := _new_stage()
	_backdrop(st, Color(0.02, 0.03, 0.05), Color(0.35, 0.15, 0.1), Color(1.0, 0.45, 0.25, 0.45), Vector2(0.5, 0.4), 520.0)
	var hands := HandCloseup.new()
	hands.position = Vector2(640, 380)
	st.add_child(hands)
	_push(1.08, 4.4)
	ui.subtitle("IRIS:  It wasn't an attack. They planned it.", 2.6)
	var tw := create_tween()
	tw.tween_property(hands, "progress", 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	await ui.wait(2.1)
	Audio.sfx(&"device_beep")
	var s := create_tween()
	s.tween_property(hands, "surge", 1.0, 0.2)
	s.tween_property(hands, "surge", 0.3, 0.8)
	await ui.wait(1.6)


## 10. Found: a red searchlight floods through the window.
func _shot_found() -> void:
	var st := _new_stage()
	var room := PerspectiveRoom.new()
	room.position = Vector2(-80, -40)
	room.size = Vector2(1440, 800)
	room.back = Rect2(470, 180, 500, 330)
	st.add_child(room)
	var dv := DroneVisual.new()
	dv.eye_color = RED
	dv.alert = 1.0
	dv.beam_enabled = false
	dv.scale = Vector2(1.6, 1.6)
	dv.position = Vector2(560, 260)
	st.add_child(dv)
	var iris := _actor(st, Vector2(880, 600), 1.9, RED, CYAN, false)
	iris.rig.coat_color = Color(0.07, 0.07, 0.09)
	iris.rig.show_hood = false
	iris.face(-1)
	iris.snap_pose("reach")
	var castro := _actor(st, Vector2(700, 620), 2.2, RED, CYAN)
	castro.rig.show_device = true
	castro.face(1)
	castro.snap_pose("kneel")
	Audio.sfx(&"lock_on")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(room, "alarm", 1.0, 0.4)
	tw.tween_property(room, "sweep", 1.0, 3.2)
	tw.tween_property(dv, "position", Vector2(860, 280), 3.2)
	_push(1.12, 3.4, Vector2(700, 380))
	ui.subtitle("IRIS:  Evidence, and the key. Don't let them scan you.  Run.", 2.8)
	await ui.wait(1.4)
	castro.pose("look_up", 10.0)
	await ui.wait(2.2)


## 11. He turns and sprints at the glass; close on the foot strike; white.
func _shot_sprint() -> void:
	var st := _new_stage()
	_backdrop(st, Color(0.06, 0.02, 0.03), Color(0.5, 0.18, 0.1), Color(1.0, 0.4, 0.2, 0.5), Vector2(0.9, 0.55), 520.0)
	var floor_rect := ColorRect.new()
	floor_rect.color = INK
	floor_rect.position = Vector2(-400, 600)
	floor_rect.size = Vector2(2600, 300)
	st.add_child(floor_rect)
	var glass := GlassPane.new()
	glass.slow_motion = false
	glass.position = Vector2(1180, 240)
	glass.size = Vector2(14, 360)
	st.add_child(glass)
	var castro := _actor(st, Vector2(200, 600), 2.6, Color(1.0, 0.5, 0.25, 0.95), CYAN)
	castro.rig.show_device = true
	castro.face(1)
	castro.cycle("run", 3.2)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(castro, "position:x", 1000.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(cam, "position", Vector2(900, 380), 1.5)
	tw.tween_property(cam, "zoom", Vector2(1.2, 1.2), 1.5)
	await ui.wait(1.5)
	# Extreme close: the last foot strike.
	cam.position = Vector2(castro.position.x + 20, 560)
	cam.zoom = Vector2(4.0, 4.0)
	Audio.sfx(&"land_hard", null, 2.0)
	_shake(10.0, 0.25)
	await ui.wait(0.35)
	if not ui.skipping:
		Audio.sfx(&"whoosh")
	await ui.flash(0.08)
	ui._fade.color = Color(1, 1, 1, 1)


func _finish() -> void:
	if _done:
		return
	_done = true
	Level.play_intro = true
	await ui.fade(1.0, 0.12)
	if ResourceLoader.exists(NEXT_SCENE):
		get_tree().change_scene_to_file(NEXT_SCENE)
	else:
		push_error("Opening: missing %s" % NEXT_SCENE)
