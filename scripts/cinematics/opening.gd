extends Node2D
## Opening motion-comic: Unity Festival -> attack -> SENTINEL turns ->
## Castro finds Engineer Iris Vale -> the device -> run. Hands straight
## into Level 1 (which plays its intro run).
##
## Story canon used here (owner-approved names): Castro, Engineer Iris Vale,
## the city of Halcyon. Dialogue deliberately does not explain the failsafe,
## the faction or Iris's own role.

const NEXT_SCENE := "res://scenes/levels/level_01_rooftops.tscn"
const RED := Color(1.0, 0.36, 0.22)
const CYAN := Color(0.45, 0.9, 1.0)

var ui: CinematicUI
var cam: Camera2D
var sky: SkyBackdrop
var far_city: SkylineLayer
var mid_city: SkylineLayer
var crowd: CrowdLayer
var fireworks: Fireworks
var blast: Explosion
var boards: Array[Billboard] = []
var drones: Array[DroneVisual] = []
var castro: RigActor
var castro_b: RigActor
var iris: RigActor
var hunter_light: DroneVisual

const STAGE_B := Vector2(0, 1600)


func _ready() -> void:
	ui = CinematicUI.new()
	add_child(ui)
	ui.fade(1.0, 0.01)
	Audio.music(true)
	Audio.set_intensity(0.0)
	_build_festival()
	_build_alley()
	cam = Camera2D.new()
	cam.position = Vector2(600, 430)  # Low enough that the crowd clears the letterbox.
	add_child(cam)
	cam.make_current()
	_play.call_deferred()


# --------------------------------------------------------------------------
# Stage A: the festival
# --------------------------------------------------------------------------

func _build_festival() -> void:
	sky = SkyBackdrop.new()
	sky.size = Vector2(1900, 720)
	sky.zenith_color = Color(0.02, 0.03, 0.07)
	sky.mid_color = Color(0.06, 0.07, 0.14)
	sky.horizon_color = Color(0.16, 0.12, 0.2)
	sky.glow_color = Color(1.0, 0.75, 0.45, 0.35)
	sky.glow_center_x = 0.45
	sky.smoke_color = Color(0.03, 0.03, 0.05, 0.0)
	sky.searchlight_count = 0
	sky.position = Vector2(-150, 0)
	add_child(sky)

	far_city = _skyline(41, 560, Vector2(150, 330), Vector2(28, 80), Color(0.12, 0.11, 0.16), Color(0.25, 0.15, 0.25, 0.7), 0.35, Vector2(2, 2), Vector2(5, 6))
	mid_city = _skyline(7, 620, Vector2(110, 260), Vector2(50, 130), Color(0.07, 0.07, 0.1), Color(0.15, 0.1, 0.15, 0.85), 0.3, Vector2(3, 2), Vector2(7, 8))
	mid_city.sign_chance = 0.25
	mid_city.sign_color = Color(1.0, 0.78, 0.4, 0.9)

	# The central tower that gets hit.
	var tower := RooftopBlock.new()
	tower.size = Vector2(130, 520)
	tower.position = Vector2(760, 150)
	tower.props = false
	tower.festival_banner = true
	tower.face_light = Color(0.1, 0.09, 0.13)
	tower.rim_color = Color(1.0, 0.8, 0.5, 0.5)
	add_child(tower)

	fireworks = Fireworks.new()
	fireworks.area = Rect2(150, 40, 1300, 260)
	add_child(fireworks)

	for d in [[Vector2(380, 230), 18.0], [Vector2(980, 200), -20.0], [Vector2(1300, 260), 10.0]]:
		var dv := DroneVisual.new()
		dv.position = d[0]
		dv.beam_angle = d[1]
		dv.beam_length = 420.0
		dv.beam_alpha = 0.06
		dv.eye_color = CYAN  # Public-safety mode: friendly cyan.
		add_child(dv)
		drones.append(dv)

	# Street and crowd.
	var street := ColorRect.new()
	street.color = Color(0.02, 0.022, 0.03)
	street.position = Vector2(-200, 640)
	street.size = Vector2(2000, 300)
	add_child(street)
	crowd = CrowdLayer.new()
	crowd.width = 1500.0
	crowd.count = 90
	crowd.position = Vector2(0, 655)
	add_child(crowd)

	var lights := StringLights.new()
	lights.position = Vector2(380, 420)
	lights.end_point = Vector2(900, -30)
	lights.sag = 70.0
	lights.alive_ratio = 0.95
	add_child(lights)

	for spec in [[Vector2(1120, 600), PackedStringArray(["HALCYON", "UNITY FESTIVAL"])], [Vector2(560, 610), PackedStringArray(["UNITY FESTIVAL"])]]:
		var b := Billboard.new()
		b.position = spec[0]
		b.lines = spec[1]
		b.mode = 1
		b.panel_size = Vector2(260, 80) if (spec[1] as PackedStringArray).size() > 1 else Vector2(230, 56)
		b.post_height = 90.0
		b.font_size = 22
		add_child(b)
		boards.append(b)

	blast = Explosion.new()
	blast.position = Vector2(825, 260)
	add_child(blast)

	# Castro's rooftop in the foreground.
	var roof := RooftopBlock.new()
	roof.size = Vector2(420, 260)
	roof.position = Vector2(-60, 500)
	roof.seed_value = 3
	add_child(roof)
	castro = _actor(Vector2(210, 500), 1.25)
	castro.snap_pose("idle")


func _skyline(seed_v: int, base: float, hr: Vector2, wr: Vector2, body: Color, fog: Color, lit: float, ws: Vector2, sp: Vector2) -> SkylineLayer:
	var l := SkylineLayer.new()
	l.seed_value = seed_v
	l.width = 1900.0
	l.position = Vector2(-150, 0)
	l.base_y = base
	l.height_range = hr
	l.width_range = wr
	l.body_color = body
	l.fog_color = fog
	l.fog_height = 180.0
	l.lit_ratio = lit
	l.warm_ratio = 0.6
	l.window_size = ws
	l.window_spacing = sp
	add_child(l)
	return l


# --------------------------------------------------------------------------
# Stage B: the handover, close up on a service roof
# --------------------------------------------------------------------------

func _build_alley() -> void:
	var back := ColorRect.new()
	back.color = Color(0.03, 0.03, 0.045)
	back.position = STAGE_B + Vector2(-200, -100)
	back.size = Vector2(1700, 900)
	add_child(back)
	var glow := SkyBackdrop.new()
	glow.size = Vector2(1500, 560)
	glow.position = STAGE_B + Vector2(-100, -40)
	glow.horizon_color = Color(0.22, 0.09, 0.08)
	glow.glow_color = Color(1.0, 0.4, 0.18, 0.7)
	glow.glow_center_x = 0.75
	glow.horizon_y = 0.95
	glow.searchlight_count = 1
	add_child(glow)
	var wall := RooftopBlock.new()
	wall.size = Vector2(520, 600)
	wall.position = STAGE_B + Vector2(-80, 120)
	wall.props = false
	wall.warning_light = true
	add_child(wall)
	var floor_block := RooftopBlock.new()
	floor_block.size = Vector2(1600, 300)
	floor_block.position = STAGE_B + Vector2(-100, 560)
	floor_block.seed_value = 12
	add_child(floor_block)
	var unit := RooftopBlock.new()  # The vent unit Iris leans on.
	unit.size = Vector2(110, 90)
	unit.position = STAGE_B + Vector2(760, 470)
	unit.props = false
	add_child(unit)

	iris = _actor(STAGE_B + Vector2(735, 560), 1.9)
	iris.rig.show_scarf = false
	iris.rig.show_bag = false
	iris.rig.show_hood = false
	iris.rig.show_device = false
	iris.rig.coat_color = Color(0.16, 0.17, 0.2)
	iris.rig.rim_warm = Color(1.0, 0.45, 0.25, 0.9)
	iris.face(-1)
	iris.snap_pose("slumped")

	castro_b = _actor(STAGE_B + Vector2(-160, 560), 1.9)
	castro_b.rig.show_device = false
	castro_b.snap_pose("idle")

	hunter_light = DroneVisual.new()
	hunter_light.position = STAGE_B + Vector2(1500, -60)
	hunter_light.beam_angle = -40.0
	hunter_light.beam_length = 760.0
	hunter_light.beam_alpha = 0.2
	hunter_light.scale = Vector2(1.6, 1.6)
	hunter_light.auto_sweep = false
	add_child(hunter_light)


func _actor(at: Vector2, s: float) -> RigActor:
	var a := RigActor.new()
	a.rig_scale = s
	a.position = at
	add_child(a)
	return a


# --------------------------------------------------------------------------
# Sequence
# --------------------------------------------------------------------------

func _play() -> void:
	ui.skip_requested.connect(_finish, CONNECT_ONE_SHOT)
	await ui.letterbox(true, 0.01)
	var pan := create_tween()
	pan.tween_property(cam, "position", Vector2(700, 430), 11.0).set_trans(Tween.TRANS_SINE)
	await ui.fade(0.0, 1.4)
	await ui.caption("HALCYON", "UNITY FESTIVAL NIGHT", 2.6)
	await ui.caption("CASTRO", "ROOFTOP COURIER", 1.8, Color(0.94, 0.97, 1.0))
	await ui.wait(0.8)

	# The attack.
	pan.kill()
	blast.detonate()
	Audio.sfx(&"explosion")
	await ui.flash(0.5)
	_shake(0.7, 14.0)
	fireworks.stop()
	crowd.panic()
	castro.pose("look_up", 12.0)
	var sky_tw := create_tween().set_parallel(true)
	sky_tw.tween_property(sky, "glow_color", Color(1.0, 0.38, 0.16, 0.9), 2.5)
	sky_tw.tween_property(sky, "horizon_color", Color(0.26, 0.11, 0.1), 2.5)
	sky_tw.tween_property(sky, "smoke_color", Color(0.035, 0.035, 0.05, 0.85), 3.0)
	await ui.wait(0.9)
	# Blackout: district lights die, SENTINEL turns.
	far_city.lit_ratio = 0.05
	mid_city.lit_ratio = 0.04
	for b in boards:
		b.mode = 0
		b.lines = PackedStringArray(["BLACKOUT PROTOCOL"])
	for d in drones:
		var t := create_tween().set_parallel(true)
		t.tween_property(d, "eye_color", Color(1.0, 0.18, 0.12), 0.4)
		t.tween_property(d, "beam_alpha", 0.2, 0.4)
	await ui.wait(0.6)
	await ui.say("SENTINEL", "Extremist infiltration detected. Blackout Protocol is now in effect.", RED)
	await ui.say("SENTINEL", "Persons without clearance will be treated as hostile.", RED)
	castro.face(1)
	castro.move_to(castro.global_position + Vector2(260, 0), 0.7, "run")
	await ui.wait(0.5)
	await ui.fade(1.0, 0.5)
	ui.clear_text()

	# The handover.
	cam.position = STAGE_B + Vector2(560, 380)
	cam.zoom = Vector2(1.05, 1.05)
	await ui.fade(0.0, 0.6)
	await castro_b.move_to(STAGE_B + Vector2(560, 560), 1.3, "kneel")
	await ui.say("IRIS", "You... a courier?", Color(1.0, 0.8, 0.55))
	await ui.say("CASTRO", "You're hurt. I'll find help.")
	await ui.say("IRIS", "No. Nobody's coming. Listen to me.", Color(1.0, 0.8, 0.55))
	await ui.say("IRIS", "That wasn't an attack. It was planned. From inside.", Color(1.0, 0.8, 0.55))
	iris.pose("reach", 6.0)
	await ui.wait(0.6)
	castro_b.rig.show_device = true
	_shake(0.2, 3.0)
	await ui.say("IRIS", "It's all on here. Evidence... and a key.", Color(1.0, 0.8, 0.55))
	await ui.say("IRIS", "They'll do anything to get it back. Don't let SENTINEL scan you.", Color(1.0, 0.8, 0.55))
	# The searchlight finds them.
	var sweep := create_tween()
	sweep.tween_property(hunter_light, "position", STAGE_B + Vector2(1080, 40), 1.6).set_trans(Tween.TRANS_SINE)
	sweep.parallel().tween_property(hunter_light, "beam_angle", -28.0, 1.6)
	iris.pose("slumped", 4.0)
	await ui.say("IRIS", "Go. Use the roofs. Run!", Color(1.0, 0.8, 0.55))
	castro_b.pose("look_up", 14.0)
	await ui.wait(0.5)
	castro_b.move_to(STAGE_B + Vector2(1400, 560), 1.1, "run")
	await ui.wait(0.5)
	await ui.fade(1.0, 0.45)
	_finish()


func _shake(time: float, amount: float) -> void:
	if ui.skipping:
		return
	var tw := create_tween()
	var steps := int(time / 0.04)
	for i in steps:
		var k := 1.0 - float(i) / float(steps)
		tw.tween_property(cam, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * amount * k, 0.04)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.05)


var _done: bool = false

func _finish() -> void:
	if _done:
		return
	_done = true
	Level.play_intro = true
	await ui.fade(1.0, 0.25)
	if ResourceLoader.exists(NEXT_SCENE):
		get_tree().change_scene_to_file(NEXT_SCENE)
	else:
		push_error("Opening: missing %s" % NEXT_SCENE)
