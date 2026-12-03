extends Node2D
## Opening film (~52 s), built in-engine: mocap-animated silhouette
## characters (Mixamo clips via SilhouetteModel / SilhouetteCrowd) on the
## same painted city as the game, long camera moves and few cuts.
##
## Smoothness rules:
## - every shot is built during the opening black (nothing is created
##   mid-film), cities are baked to textures, hidden shots don't render;
## - the camera only ever moves with eased tweens.
##
## Ends on Iris's "Run." -> black -> Level 1, which opens tight on Castro in
## the server room: he smashes through the glass and the camera pulls out
## into gameplay.
## Story canon (owner-approved): Castro, Engineer Iris Vale, Halcyon.

const NEXT_SCENE := "res://scenes/levels/level_01_rooftops.tscn"
const MENU_SCENE := "res://scenes/main/boot_screen.tscn"

## The film opens every launch of the game (once per launch). New players
## go from it straight into Level 1; returning players to the title menu.
static var played_this_launch: bool = false
const RED := Color(1.0, 0.28, 0.16)
const CYAN := Color(0.45, 0.92, 1.0)
const GOLD := Color(1.0, 0.8, 0.5)
## Dialogue name plates: Castro in his rim-light cyan, Iris in amber.
const CASTRO_CYAN := Color(0.5, 0.9, 1.0)
const INK := Color(0.016, 0.018, 0.028)

## Palettes for the painted city.
const WARM := {
	"sky": [Color("150a2e"), Color("53296c"), Color("ffad6e"), Color("ffe0b0")],
	"face": Color("6c4a88"), "shade": Color("442a64"), "edge": Color("ffd3a2"), "haze": Color("f0a47a"),
	"win_dark": Color("39245a"), "win_lit": Color("fff1cf"), "glow": Color("ffc87a"), "lit": 0.24,
}
const ALARM := {
	"sky": [Color("1c0507"), Color("5e1210"), Color("ff6a3a"), Color("ffb489")],
	"face": Color("6a2c2a"), "shade": Color("3c1414"), "edge": Color("ff9a6a"), "haze": Color("de5c38"),
	"win_dark": Color("381010"), "win_lit": Color("ffd2a2"), "glow": Color("ff8a50"), "lit": 0.07,
}

var ui: CinematicUI
var cam: Camera2D
var _done: bool = false
var _cities: Dictionary = {}
var _shots: Dictionary = {}


## Follows a crowd member's head so ScanBrackets can lock onto it.
class HeadMarker extends Node2D:
	var crowd: SilhouetteCrowd
	var index: int
	func _process(_d: float) -> void:
		position = crowd.position + crowd.head(index)


## A glow pinned to a bone of a model (device in a hand, a lit wrist).
## With `to_model` set, it travels to that model's bone as `travel` goes 0..1.
class BoneGlow extends Node2D:
	var model: SilhouetteModel
	var bone: String = "RightHand"
	var to_model: SilhouetteModel
	var to_bone: String = "LeftHand"
	var travel: float = 0.0
	var color: Color = Color(0.45, 0.92, 1.0)
	var strength: float = 1.0
	var radius: float = 10.0
	var ping: float = -1.0          # >= 0 while a signal ring expands
	var _t: float = 0.0
	func _bone_pos(m: SilhouetteModel, b: String) -> Vector2:
		var p := m.bone_2d(b)
		return m.global_position + p * m.scale if not is_nan(p.x) else m.global_position
	func _process(delta: float) -> void:
		_t += delta
		if ping >= 0.0:
			ping += delta
		if model != null:
			var p := _bone_pos(model, bone)
			if to_model != null and travel > 0.0:
				var q := _bone_pos(to_model, to_bone)
				var mid := p.lerp(q, 0.5) + Vector2(0, -30.0)
				var k := ease(travel, -2.0)
				p = p.lerp(mid, k).lerp(mid.lerp(q, k), k)
			global_position = p
		queue_redraw()
	func _draw() -> void:
		if strength <= 0.0:
			return
		var f := 0.85 + 0.15 * sin(_t * 9.0)
		for i in 5:
			draw_circle(Vector2.ZERO, radius * (1.0 + float(i) * 1.1) * f, Color(color, 0.16 * strength / float(i + 1)))
		draw_circle(Vector2.ZERO, radius * 0.45, Color(1, 1, 1, 0.9 * strength))
		if ping >= 0.0:
			for i in 3:
				var k := fposmod(ping * 0.8 - float(i) * 0.3, 1.0)
				draw_arc(Vector2.ZERO, radius + k * 260.0, 0, TAU, 48, Color(color, 0.6 * (1.0 - k) * strength), 2.0)


## Festival stage on the right: a lit truss arch, a glowing UNITY sign,
## spotlights; and bleachers on the left for the seated crowd.
class FestivalSet extends Node2D:
	const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
	var t: float = 0.0
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		var ink := Color(0.016, 0.018, 0.028)
		var gold := Color(1.0, 0.8, 0.5)
		# Stage.
		var sx := 1010.0
		for i in 3:
			var a := sin(t * (0.6 + 0.2 * float(i)) + float(i) * 2.0) * 0.35
			var top := Vector2(sx - 160.0 + float(i) * 160.0, 330.0)
			var dir := Vector2(sin(a - 0.5), -cos(a - 0.5)) * 520.0
			draw_polygon(PackedVector2Array([top, top + dir.rotated(-0.06), top + dir.rotated(0.06)]),
				PackedColorArray([Color(1.0, 0.85, 0.6, 0.22), Color(1.0, 0.85, 0.6, 0.0), Color(1.0, 0.85, 0.6, 0.0)]))
		draw_rect(Rect2(sx - 260, 540, 520, 72), ink)
		draw_line(Vector2(sx - 260, 540), Vector2(sx + 260, 540), Color(gold, 0.8), 2.0)
		for side in [-1.0, 1.0]:
			var x: float = sx + side * 240.0
			draw_rect(Rect2(x - 10, 300, 20, 240), ink)
			var y := 300.0
			while y < 540.0:
				draw_line(Vector2(x - 10, y), Vector2(x + 10, y + 24), Color(gold, 0.35), 1.0)
				y += 24.0
		draw_rect(Rect2(sx - 250, 290, 500, 22), ink)
		for i in 9:
			var lx := sx - 220.0 + float(i) * 55.0
			draw_circle(Vector2(lx, 314), 5.0, Color(1.0, 0.9, 0.7, 0.9))
			draw_circle(Vector2(lx, 314), 14.0, Color(1.0, 0.8, 0.5, 0.18))
		var fs := 54
		var word := "UNITY"
		var w := FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		for i in 4:
			draw_string(FONT, Vector2(sx - w * 0.5, 470), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + i * 2, Color(1.0, 0.75, 0.4, 0.08))
		draw_string(FONT, Vector2(sx - w * 0.5, 470), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.92, 0.75, 0.95))
		# Bleachers: two seat rows on a stepped frame.
		var x0 := -260.0
		var x1 := 430.0
		draw_colored_polygon(PackedVector2Array([Vector2(x0, 612), Vector2(x0, 556), Vector2(x0 + 40, 556), Vector2(x0 + 40, 584),
			Vector2(x1, 584), Vector2(x1 + 30, 612)]), ink)
		for row in 2:
			var seat := 586.0 - float(row) * 28.0
			draw_rect(Rect2(x0, seat, x1 - x0, 5), ink)
			draw_line(Vector2(x0, seat), Vector2(x1, seat), Color(gold, 0.55), 1.5)
		var lx2 := x0 + 20.0
		while lx2 < x1:
			draw_line(Vector2(lx2, 586), Vector2(lx2, 612), Color(gold, 0.18), 2.0)
			lx2 += 46.0


func _ready() -> void:
	cam = Camera2D.new()
	cam.position = Vector2(640, 360)
	add_child(cam)
	cam.make_current()
	played_this_launch = true
	ui = CinematicUI.new()
	ui.skip_button = true
	add_child(ui)
	ui.fade(1.0, 0.01)
	Audio.music(true)
	Audio.theme(true)
	Audio.set_intensity(0.0)
	_play.call_deferred()


func _play() -> void:
	ui.skip_requested.connect(_finish, CONNECT_ONE_SHOT)
	await ui.letterbox(true, 0.01)
	_build_all()
	# Pre-render every shot once behind the black: shaders compile, city
	# bakes and static room drawings happen now, not at the cuts.
	var city_for := {"festival": "warm", "watched": "warm", "blast": "warm", "panic": "alarm",
		"swarm": "alarm", "castro": "alarm", "gap": "alarm"}
	for k in _shots:
		_show(k, city_for.get(k, ""))
		for i in 3:
			await get_tree().process_frame
	for i in 4:
		await get_tree().process_frame
	await _shot_festival()
	await _shot_watched()
	await _shot_eye()
	await _shot_blast()
	await _shot_panic()
	await _shot_swarm()
	await _shot_iris()
	await _shot_castro()
	await _shot_gap()
	await _shot_room()
	await _shot_hands()
	await _shot_found()
	_finish()


# --------------------------------------------------------------------------
# Building blocks
# --------------------------------------------------------------------------

func _city(pal: Dictionary, seed_base: int) -> Node2D:
	var root := Node2D.new()
	root.visible = false
	add_child(root)
	move_child(root, 0)
	var sky := VistaSky.new()
	sky.position = Vector2(-320, -140)
	sky.size = Vector2(1920, 900)
	sky.top_color = pal.sky[0]
	sky.mid_color = pal.sky[1]
	sky.horizon_color = pal.sky[2]
	sky.glow_color = pal.sky[3]
	sky.horizon_y = 0.8
	sky.shaft_color = Color(pal.sky[3], 0.06)
	if pal == ALARM:
		sky.alarm_color = Color(1.0, 0.35, 0.2, 0.8)
		sky.glow_x = 0.6
	root.add_child(sky)
	var specs := [
		[0.9, 560.0, Vector2(250, 470), Vector2(45, 110), 9.0, 0.3],
		[0.6, 590.0, Vector2(170, 380), Vector2(90, 190), 15.0, 0.6],
		[0.3, 620.0, Vector2(120, 300), Vector2(160, 280), 23.0, 1.0],
	]
	for i in specs.size():
		var sp: Array = specs[i]
		var l := VistaLayer.new()
		l.seed_value = seed_base + i * 7
		l.width = 2300.0
		l.position = Vector2(-340, 0)
		l.depth = sp[0]
		l.base_y = sp[1]
		l.height_range = sp[2]
		l.width_range = sp[3]
		l.floor_h = sp[4]
		l.detail = sp[5]
		l.face_color = pal.face
		l.shade_color = pal.shade
		l.edge_color = pal.edge
		l.haze_color = pal.haze
		l.window_dark = pal.win_dark
		l.window_lit = pal.win_lit
		l.glow_color = pal.glow
		l.lit_ratio = pal.lit
		l.fog_height = 170.0
		root.add_child(l)
	return root


func _shot(name: String) -> Node2D:
	var n := Node2D.new()
	n.name = name
	n.visible = false
	add_child(n)
	_shots[name] = n
	return n


## Show one shot (and its city), hide everything else, reset the camera.
func _show(shot: String, city: String = "") -> Node2D:
	for k in _cities:
		(_cities[k] as Node2D).visible = (k == city)
		(_cities[k] as Node2D).modulate = Color.WHITE
	for k in _shots:
		(_shots[k] as Node2D).visible = (k == shot)
	cam.position = Vector2(640, 360)
	cam.zoom = Vector2.ONE
	cam.offset = Vector2.ZERO
	cam.rotation = 0.0
	return _shots[shot]


func _ground(parent: Node, y: float, color: Color = INK) -> void:
	var g := ColorRect.new()
	g.color = color
	g.position = Vector2(-600, y)
	g.size = Vector2(2600, 600)
	parent.add_child(g)


func _model(parent: Node, character: String, pos: Vector2, ppu: float, rim: Color, res := 1.5) -> SilhouetteModel:
	var m := SilhouetteModel.new()
	m.character = character
	m.px_per_unit = ppu
	m.res_scale = res
	m.position = pos
	m.rim_color = rim
	m.body_color = INK
	parent.add_child(m)
	return m


func _drone(parent: Node, pos: Vector2, eye: Color, s: float, beam_alpha: float = 0.0, beam_len: float = 500.0) -> DroneVisual:
	var dv := DroneVisual.new()
	dv.eye_color = eye
	dv.position = pos
	dv.scale = Vector2(s, s)
	dv.beam_alpha = beam_alpha
	dv.beam_enabled = beam_alpha > 0.0
	dv.beam_length = beam_len
	dv.drift = 6.0 + 6.0 * randf()
	dv.drift_seed = randf() * 10.0
	parent.add_child(dv)
	return dv


func _move(node: Object, prop: String, to: Variant, time: float, trans := Tween.TRANS_SINE, ease := Tween.EASE_IN_OUT) -> Tween:
	var tw := create_tween()
	tw.tween_property(node, prop, to, time).set_trans(trans).set_ease(ease)
	return tw


## A smooth camera move (position + zoom together).
func _camera(to_pos: Vector2, to_zoom: float, time: float, ease := Tween.EASE_IN_OUT) -> void:
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(ease)
	tw.tween_property(cam, "position", to_pos, time)
	tw.tween_property(cam, "zoom", Vector2.ONE * to_zoom, time)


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
# Build every shot up front (during the black), so the film never hitches.
# --------------------------------------------------------------------------

var d: Dictionary = {}


func _build_all() -> void:
	_cities["warm"] = _city(WARM, 11)
	_cities["alarm"] = _city(ALARM, 40)

	# 1. Festival: fireworks, string lights, a stage on the right, bleachers
	# on the left with a seated crowd, a standing crowd facing the stage.
	var s := _shot("festival")
	var fw := Fireworks.new()
	fw.area = Rect2(-150, 20, 1600, 260)
	fw.interval = 0.28
	s.add_child(fw)
	var lights := StringLights.new()
	lights.position = Vector2(-160, 430)
	lights.end_point = Vector2(1600, -20)
	lights.sag = 80.0
	lights.alive_ratio = 1.0
	s.add_child(lights)
	_ground(s, 612.0)
	s.add_child(FestivalSet.new())
	d.seated = []
	for row in [1, 0]:
		var sc := SilhouetteCrowd.new()
		sc.position = Vector2(-250, 612.0 - float(row) * 28.0)
		sc.width_px = 660.0
		sc.px_per_unit = 60.0
		sc.rim_color = Color(GOLD, 0.45)
		s.add_child(sc)
		d.seated.append(sc)
	var crowd := SilhouetteCrowd.new()
	crowd.position = Vector2(440, 616)
	crowd.width_px = 300.0
	crowd.px_per_unit = 64.0
	crowd.rim_color = Color(GOLD, 0.5)
	s.add_child(crowd)
	d.festival_crowd = crowd
	d.festival_drones = [_drone(s, Vector2(-120, 170), CYAN, 0.8, 0.05, 420.0), _drone(s, Vector2(1500, 230), CYAN, 0.6, 0.05, 420.0)]

	# 2. Watched: a giant scan screen, people walking, a drone, tracking frames.
	s = _shot("watched")
	var tower := ColorRect.new()
	tower.color = INK
	tower.position = Vector2(300, 40)
	tower.size = Vector2(680, 640)
	s.add_child(tower)
	var screen := GiantScreen.new()
	screen.position = Vector2(640, 250)
	screen.size = Vector2(560, 300)
	s.add_child(screen)
	_ground(s, 612.0)
	var walkers := SilhouetteCrowd.new()
	walkers.position = Vector2(-240, 616)
	walkers.width_px = 1760.0
	walkers.px_per_unit = 86.0
	walkers.rim_color = Color(CYAN, 0.4)
	s.add_child(walkers)
	d.walkers = walkers
	d.watch_drone = _drone(s, Vector2(-160, 120), CYAN, 1.6, 0.1, 520.0)
	var br := ScanBrackets.new()
	br.head_offset = Vector2.ZERO
	br.box = 46.0
	s.add_child(br)
	d.brackets = br

	# 3. The drone's eye: an extreme close-up of a SENTINEL in the rain.
	s = _shot("eye")
	var eye := DroneCloseup.new()
	eye.position = Vector2(0, 0)
	s.add_child(eye)
	d.eye = eye

	# 4. The blast.
	s = _shot("blast")
	var fw2 := Fireworks.new()
	fw2.area = Rect2(0, 40, 1300, 220)
	fw2.interval = 0.32
	s.add_child(fw2)
	d.blast_fireworks = fw2
	var spire := Polygon2D.new()
	spire.color = INK
	spire.polygon = PackedVector2Array([Vector2(600, 640), Vector2(612, 210), Vector2(636, 120), Vector2(660, 210), Vector2(672, 640)])
	s.add_child(spire)
	var boom := Explosion.new()
	boom.position = Vector2(636, 200)
	boom.scale_factor = 1.7
	s.add_child(boom)
	d.boom = boom
	_ground(s, 612.0)
	var watchers := SilhouetteCrowd.new()
	watchers.position = Vector2(-240, 616)
	watchers.width_px = 1760.0
	watchers.px_per_unit = 62.0
	watchers.rim_color = Color(GOLD, 0.45)
	s.add_child(watchers)
	d.watchers = watchers

	# 5. Panic under BLACKOUT PROTOCOL.
	s = _shot("panic")
	var tower2 := ColorRect.new()
	tower2.color = INK
	tower2.position = Vector2(340, 60)
	tower2.size = Vector2(600, 620)
	s.add_child(tower2)
	var screen2 := GiantScreen.new()
	screen2.position = Vector2(640, 250)
	screen2.size = Vector2(500, 230)
	s.add_child(screen2)
	d.panic_screen = screen2
	d.panic_drones = [_drone(s, Vector2(200, 90), RED, 1.5, 0.22, 760.0), _drone(s, Vector2(1080, 60), RED, 1.2, 0.2, 760.0), _drone(s, Vector2(-80, 200), RED, 0.9, 0.16, 600.0)]
	for dv: DroneVisual in d.panic_drones:
		dv.alert = randf_range(0.4, 0.9)
		dv.auto_sweep = false
		dv.beam_spread = randf_range(8.0, 13.0)
	_ground(s, 612.0)
	var runners := SilhouetteCrowd.new()
	runners.position = Vector2(-300, 616)
	runners.width_px = 1880.0
	runners.px_per_unit = 96.0
	runners.rim_color = Color(RED, 0.55)
	s.add_child(runners)
	d.runners = runners

	# 6. SENTINEL takes the sky.
	s = _shot("swarm")
	var swarm := Node2D.new()
	swarm.position = Vector2(0, 0)
	s.add_child(swarm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	d.swarm_drones = []
	for i in 16:
		var depth := rng.randf()
		var dv := _drone(swarm, Vector2(rng.randf_range(-80, 900), rng.randf_range(80, 380) - depth * 60.0),
			RED, 0.4 + 0.7 * depth, 0.07 if rng.randf() < 0.45 else 0.0, 600.0)
		dv.alert = 1.0
		dv.beam_angle = rng.randf_range(-25, 25)
		dv.modulate = Color(1, 1, 1).lerp(Color(1.0, 0.6, 0.5), 1.0 - depth)
		dv.z_index = int(depth * 10.0)
		d.swarm_drones.append([dv, depth, rng.randf_range(0.0, 1.0)])
	d.swarm = swarm

	# 7. Castro on the rooftop, backlit by the burning district.
	s = _shot("castro")
	var roof := RooftopBlock.new()
	roof.position = Vector2(-400, 600)
	roof.size = Vector2(1500, 320)
	roof.seed_value = 4
	roof.rim_color = Color(1.0, 0.55, 0.3, 0.9)
	s.add_child(roof)
	d.castro = _model(s, "castro", Vector2(520, 600), 95.0, Color(1.0, 0.55, 0.3, 0.7), 1.6)
	var wrist := BoneGlow.new()
	wrist.model = d.castro
	wrist.bone = "LeftHand"
	wrist.radius = 5.0
	wrist.strength = 0.0
	s.add_child(wrist)
	d.wrist = wrist

	# 8. The gap.
	s = _shot("gap")
	for r in [Rect2(-500, 540, 1000, 320), Rect2(780, 580, 1000, 320)]:
		var b := RooftopBlock.new()
		b.position = r.position
		b.size = r.size
		b.seed_value = int(r.position.x) & 7
		b.rim_color = Color(1.0, 0.55, 0.3, 0.9)
		s.add_child(b)
	d.gap_castro = _model(s, "castro", Vector2(-120, 540), 78.0, Color(1.0, 0.55, 0.3, 0.6), 1.5)

	# The server room (Iris's extraction, Castro's arrival, the handover,
	# found). One room design; each shot has its own copy.
	for name in ["iris", "room", "hands", "found"]:
		s = _shot(name)
		var room := PerspectiveRoom.new()
		room.position = Vector2(-80, -40)
		room.size = Vector2(1440, 800)
		room.back = Rect2(470, 180, 500, 330)
		if name == "hands":
			room.terminal_text = ""
		s.add_child(room)
		d[name + "_room"] = room
	d.iris_alone = _model(_shots.iris, "iris", Vector2(690, 610), 150.0, Color(1.0, 0.5, 0.28, 0.6), 1.4)
	var dev := BoneGlow.new()
	dev.model = d.iris_alone
	dev.bone = "RightHand"
	dev.strength = 0.0
	_shots.iris.add_child(dev)
	d.iris_device = dev
	d.room_iris = _model(_shots.room, "iris", Vector2(820, 610), 120.0, Color(1.0, 0.5, 0.28, 0.55))
	d.room_castro = _model(_shots.room, "castro", Vector2(-160, 616), 120.0, Color(CYAN, 0.5))
	d.hand_iris = _model(_shots.hands, "iris", Vector2(790, 690), 230.0, Color(1.0, 0.5, 0.28, 0.7), 1.2)
	d.hand_castro = _model(_shots.hands, "castro", Vector2(530, 696), 230.0, Color(CYAN, 0.6), 1.2)
	var dev2 := BoneGlow.new()
	dev2.model = d.hand_iris
	dev2.bone = "RightHand"
	dev2.to_model = d.hand_castro
	dev2.to_bone = "LeftHand"
	dev2.radius = 13.0
	_shots.hands.add_child(dev2)
	d.hand_device = dev2
	d.found_drone = _drone(_shots.found, Vector2(560, 250), RED, 1.6)
	d.found_drone.alert = 1.0
	d.found_iris = _model(_shots.found, "iris", Vector2(860, 610), 120.0, Color(RED, 0.65))
	d.found_castro = _model(_shots.found, "castro", Vector2(690, 612), 120.0, Color(RED, 0.65))

	# Crowds get their people (each crowd is one render).
	_fill_crowd(d.festival_crowd, 6, ["cheer", "cheer_b", "clap_stand", "fist_pump", "clap"], 0.0, 0.88)
	_fill_crowd(d.seated[0], 9, ["cheer_sit", "clap_sit"], 0.0, 0.88)
	_fill_crowd(d.seated[1], 9, ["cheer_sit", "clap_sit"], 0.0, 0.88)
	_fill_crowd(d.watchers, 22, ["cheer", "clap_stand", "fist_pump", "idle"], 0.0)
	_fill_crowd(d.walkers, 12, ["walk"], 1.0)
	_fill_crowd(d.runners, 14, ["sprint", "run_panic"], 2.0)


## Populate a crowd. motion: 0 = in place, 1 = walking, 2 = fleeing.
func _fill_crowd(c: SilhouetteCrowd, n: int, clips: Array, motion: float, face_right: float = 0.5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 13 + int(c.px_per_unit)
	for i in n:
		var x := (float(i) + rng.randf_range(0.1, 0.9)) / float(n) * c.width_px
		var face := 1 if rng.randf() < face_right else -1
		# Mostly the lighter model: crowds must stay cheap on phones.
		var who := "iris" if rng.randf() < 0.7 else "castro"
		var clip: String = clips[rng.randi() % clips.size()]
		var idx := c.add_member(who, x, clip, face, rng.randf_range(0.9, 1.1), rng.randf_range(0.92, 1.06))
		if motion == 1.0:
			c.set_velocity(idx, float(face) * rng.randf_range(55.0, 75.0) * c.px_per_unit / 86.0)
		elif motion == 2.0:
			# Flee away from the centre (the blast).
			face = -1 if x < c.width_px * 0.5 else 1
			c.set_facing(idx, face)
			c.set_velocity(idx, float(face) * rng.randf_range(420.0, 560.0))
			if clip == "sprint":
				c.play(idx, "sprint", 1.25)


# --------------------------------------------------------------------------
# The film
# --------------------------------------------------------------------------

## 1. Halcyon, festival night.
func _shot_festival() -> void:
	_show("festival", "warm")
	cam.position = Vector2(560, 380)
	for i in 2:
		_move(d.festival_drones[i], "position:x", 700.0 if i == 0 else 980.0, 9.0)
	await ui.fade(0.0, 1.4)
	_camera(Vector2(740, 370), 1.08, 8.0)
	await ui.caption("HALCYON", "UNITY FESTIVAL NIGHT", 3.2, Color(1.0, 0.95, 0.85))
	await ui.wait(2.6)


## 2. Being watched.
func _shot_watched() -> void:
	_show("watched", "warm")
	(_cities.warm as Node2D).modulate = Color(0.62, 0.75, 1.0)
	cam.position = Vector2(600, 360)
	cam.zoom = Vector2.ONE * 1.04
	_camera(Vector2(700, 350), 1.1, 6.0)
	_move(d.watch_drone, "position", Vector2(1120, 150), 6.0)
	var w: SilhouetteCrowd = d.walkers
	var br: ScanBrackets = d.brackets
	var picks := [2, 5, 7, 9, 4]
	for i in picks:
		var m := HeadMarker.new()
		m.crowd = w
		m.index = i
		_shots.watched.add_child(m)
		br.targets.append(m)
	await ui.wait(1.0)
	for i in picks.size():
		await ui.wait(0.55)
		br.shown = i + 1
		Audio.sfx(&"ui_click", null, -6.0)
	await ui.wait(1.6)


## 3. Extreme close on a SENTINEL in the rain: the lens is calm cyan...
## then the aperture snaps shut and it burns red.
func _shot_eye() -> void:
	_show("eye")
	cam.zoom = Vector2.ONE * 1.02
	_camera(Vector2(640, 350), 1.14, 3.4)
	await ui.wait(1.4)
	_move(d.eye, "alarm", 1.0, 0.25, Tween.TRANS_QUAD, Tween.EASE_OUT)
	Audio.sfx(&"lock_on")
	_shake(4.0, 0.2)
	await ui.wait(1.7)


## 4. The blast: the central spire erupts; the festival dies.
func _shot_blast() -> void:
	_show("blast", "warm")
	cam.position = Vector2(640, 380)
	_camera(Vector2(640, 360), 1.06, 4.2)
	await ui.wait(1.0)
	d.boom.detonate()
	d.blast_fireworks.stop()
	Audio.sfx(&"explosion")
	Audio.set_intensity(0.6)
	ui.flash(0.3)
	_shake(18.0, 0.9)
	_move(_cities.warm, "modulate", Color(1.4, 0.6, 0.48), 1.2)
	# Reaction ripples out from the blast: nearest first.
	var c: SilhouetteCrowd = d.watchers
	var order := range(c.members.size())
	order.sort_custom(func(i: int, j: int) -> bool: return absf(c.feet(i).x + c.position.x - 636.0) < absf(c.feet(j).x + c.position.x - 636.0))
	for k in order.size():
		var i: int = order[k]
		var clip: String = ["fall_over", "injured", "idle", "run_panic"][(i * 7) % 4]
		var tw := create_tween()
		tw.tween_interval(0.05 + float(k) * 0.03)
		tw.tween_callback(func() -> void: c.play(i, clip, randf_range(0.9, 1.2), 0.15))
		if clip == "fall_over":
			# Knocked flat: down onto the ground at the others' feet.
			tw.tween_callback(func() -> void: c.drop(i, 0.82, 0.32))
	await ui.wait(2.9)


## 5. The city's screens cut to an emergency broadcast: the official story.
## Drones drop into the plaza and hunt; the crowd runs.
func _shot_panic() -> void:
	_show("panic", "alarm")
	cam.zoom = Vector2.ONE * 1.02
	_camera(Vector2(640, 340), 1.1, 5.6)
	Audio.set_intensity(1.0)
	await ui.wait(0.4)
	d.panic_screen.switch_to_alarm()
	Audio.sfx(&"lock_on", null, -4.0)
	# Each drone hunts on its own rhythm: different paths, speeds and sweeps.
	var targets := [Vector2(330, 120), Vector2(900, 110), Vector2(140, 260)]
	for i in d.panic_drones.size():
		var dv: DroneVisual = d.panic_drones[i]
		var tw := create_tween()
		tw.tween_interval(0.2 * float(i))
		tw.tween_property(dv, "position", targets[i], randf_range(1.6, 2.6)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(dv, "position", targets[i] + Vector2(randf_range(-160, 160), randf_range(-30, 40)), randf_range(1.8, 2.8)).set_trans(Tween.TRANS_SINE)
		var bt := create_tween().set_loops(3)
		var a0 := randf_range(20, 45) * (1.0 if i % 2 == 0 else -1.0)
		bt.tween_property(dv, "beam_angle", a0, randf_range(0.6, 1.1)).set_trans(Tween.TRANS_SINE)
		bt.tween_property(dv, "beam_angle", -a0 * randf_range(0.4, 0.9), randf_range(0.7, 1.2)).set_trans(Tween.TRANS_SINE)
	_shake(5.0, 0.4)
	await ui.wait(5.0)


## 6. SENTINEL takes the sky: drones arrive in uneven waves, at different
## heights and speeds, drifting and banking.
func _shot_swarm() -> void:
	_show("swarm", "alarm")
	for e in d.swarm_drones:
		var dv: DroneVisual = e[0]
		var depth: float = e[1]
		var delay: float = e[2] * 1.4
		var from := dv.position - Vector2(900.0 + 300.0 * depth, randf_range(-60, 60))
		var to := dv.position + Vector2(randf_range(120, 380) * (0.6 + depth), randf_range(-40, 40))
		dv.position = from
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.tween_property(dv, "position", to, randf_range(2.6, 3.8) - depth * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	Audio.sfx(&"bolt_fire", null, -6.0)
	_camera(Vector2(640, 330), 1.1, 4.4)
	await ui.wait(4.2)


## 7. Meanwhile, deep in the city's server hall: Iris finishes pulling the
## BLACKGLASS files onto a device. The alarm finds her; she sends an SOS
## out on every courier channel (she needs someone to carry it out) and
## staggers away from the terminal.
func _shot_iris() -> void:
	_show("iris")
	var room: PerspectiveRoom = d.iris_room
	var iris: SilhouetteModel = d.iris_alone
	var dev: BoneGlow = d.iris_device
	room.terminal_progress = 0.72
	iris.facing = 1
	iris.segment("gather", 0.4, 1.6, 0.9, 0.0)
	cam.position = Vector2(780, 430)
	cam.zoom = Vector2.ONE * 1.2
	_camera(Vector2(760, 420), 1.3, 5.4)
	ui.caption("SERVER HALL 7", "SAME NIGHT", 2.0, Color(0.8, 0.95, 1.0))
	_move(room, "terminal_progress", 1.0, 1.6, Tween.TRANS_LINEAR)
	await ui.wait(1.7)
	Audio.sfx(&"device_beep")
	_move(dev, "strength", 1.0, 0.3)
	await ui.wait(0.5)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(room, "alarm", 0.8, 0.4)
	tw.tween_property(room, "sweep", 1.0, 3.0)
	Audio.sfx(&"lock_on", null, -3.0)
	iris.facing = -1
	iris.play("injured_hurt", 0.25)
	await ui.wait(0.8)
	dev.ping = 0.0
	Audio.sfx(&"device_beep", null, 2.0)
	ui.dialogue("", "SOS SENT TO ALL COURIER CHANNELS", 1.0)
	await ui.wait(2.4)


## 8. Castro on a rooftop, backlit by the fire. His courier wrist unit
## lights up with her SOS. Every courier heard it; he is the one who goes.
func _shot_castro() -> void:
	_show("castro", "alarm")
	var c: SilhouetteModel = d.castro
	var wrist: BoneGlow = d.wrist
	c.facing = -1
	c.play("idle", 0.0)
	cam.position = Vector2(520, 420)
	cam.zoom = Vector2.ONE * 1.05
	_camera(Vector2(540, 440), 1.18, 5.0)
	ui.caption("CASTRO", "", 2.2, Color(1.0, 0.92, 0.85))
	await ui.wait(1.6)
	Audio.sfx(&"device_beep")
	wrist.ping = 0.0
	_move(wrist, "strength", 1.0, 0.2)
	ui.dialogue("", "COURIER SOS: IRIS VALE, SERVER HALL 7", 0.4)
	await ui.wait(1.5)
	c.facing = 1
	ui.dialogue("CASTRO", "Server Hall 7... Hold on.", 0.8, CASTRO_CYAN)
	c.play("sprint", 0.25, 1.1)
	Audio.sfx(&"whoosh", null, -4.0)
	_move(c, "position:x", 1500.0, 1.3, Tween.TRANS_QUAD, Tween.EASE_IN)
	_move(wrist, "strength", 0.3, 0.8)
	await ui.wait(1.1)


## 9. Wide: he leaps a rooftop gap and lands in a roll, still running.
func _shot_gap() -> void:
	_show("gap", "alarm")
	var c: SilhouetteModel = d.gap_castro
	c.play("sprint", 0.0, 1.45)
	cam.position = Vector2(420, 380)
	_camera(Vector2(860, 380), 1.06, 3.6)
	await _move(c, "position:x", 470.0, 0.85, Tween.TRANS_LINEAR).finished
	# The leap: the body follows an arc; the clip gives the pose.
	Audio.sfx(&"jump")
	c.segment("jump", 0.12, 0.6, 0.9, 0.05)
	c.hips_anchor = Vector2(0, -0.95 * c.px_per_unit)
	_move(c, "position:x", 850.0, 0.78, Tween.TRANS_LINEAR)
	var up := create_tween()
	up.tween_property(c, "position:y", 430.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.tween_property(c, "position:y", 580.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await ui.wait(0.78)
	Audio.sfx(&"land_hard")
	c.hips_anchor = Vector2(NAN, NAN)
	c.segment("roll", 0.34, 1.05, 1.9, 0.05)
	await _move(c, "position:x", 1010.0, 0.38, Tween.TRANS_LINEAR).finished
	c.play("sprint", 0.12, 1.45)
	_move(c, "position:x", 1700.0, 1.1, Tween.TRANS_LINEAR)
	await ui.wait(0.95)


## 10. Castro runs in and kneels by her.
func _shot_room() -> void:
	_show("room")
	var iris: SilhouetteModel = d.room_iris
	var c: SilhouetteModel = d.room_castro
	d.room_room.alarm = 0.35
	iris.facing = -1
	iris.segment("gather", 1.4, 2.2, 1.0, 0.0)
	c.facing = 1
	c.play("sprint", 0.0, 1.2)
	_camera(Vector2(660, 370), 1.06, 4.4)
	await _move(c, "position:x", 600.0, 1.3, Tween.TRANS_QUAD, Tween.EASE_OUT).finished
	c.segment("kneel", 0.9, 2.3, 1.5, 0.15)
	await ui.wait(0.3)
	await ui.dialogue("IRIS", "You came. No one else answered.", 0.5)
	await ui.dialogue("CASTRO", "I'm here. Can you stand?", 0.4, CASTRO_CYAN)


## 11. Close two-shot: the device passes from her hand to his.
func _shot_hands() -> void:
	_show("hands")
	var iris: SilhouetteModel = d.hand_iris
	var c: SilhouetteModel = d.hand_castro
	d.hands_room.alarm = 0.25
	iris.facing = -1
	iris.segment("gather", 2.0, 2.2, 1.0, 0.0)
	c.facing = 1
	c.segment("kneel", 2.3, 2.35, 1.0, 0.0)
	cam.position = Vector2(660, 470)
	cam.zoom = Vector2.ONE * 1.15
	_camera(Vector2(660, 480), 1.3, 4.6)
	await ui.dialogue("IRIS", "It wasn't an attack. They planned it.", 0.7)
	# Cut off: she talks over him before his line can fade.
	ui.dialogue("CASTRO", "Planned it? Who—", 1.0, CASTRO_CYAN)
	await ui.wait(0.75)
	_move(d.hand_device, "travel", 1.0, 1.8)
	ui.dialogue("IRIS", "The proof is all on there. And the key.", 1.0)
	await ui.wait(1.9)
	Audio.sfx(&"device_beep")
	var s := create_tween()
	s.tween_property(d.hand_device, "radius", 30.0, 0.2)
	s.tween_property(d.hand_device, "radius", 15.0, 0.8)
	await ui.wait(1.4)


## 12. Found: a red searchlight floods the room. He stands.
func _shot_found() -> void:
	_show("found")
	var room: PerspectiveRoom = d.found_room
	var iris: SilhouetteModel = d.found_iris
	var c: SilhouetteModel = d.found_castro
	iris.facing = -1
	iris.segment("gather", 2.0, 2.2, 1.0, 0.0)
	c.facing = 1
	c.segment("kneel", 2.3, 2.35, 1.0, 0.0)
	Audio.sfx(&"lock_on")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(room, "alarm", 1.0, 0.4)
	tw.tween_property(room, "sweep", 1.0, 3.4)
	tw.tween_property(d.found_drone, "position", Vector2(860, 280), 3.4)
	_camera(Vector2(700, 380), 1.12, 3.6)
	await ui.dialogue("IRIS", "Don't let them scan you. Run!", 0.5)
	c.segment("stand_up", 0.3, 1.9, 1.5, 0.15)
	await ui.wait(1.9)


func _finish() -> void:
	if _done:
		return
	_done = true
	var next := NEXT_SCENE
	if Progress.completed("level_01"):
		next = MENU_SCENE
	else:
		Level.play_intro = true
	await ui.fade(1.0, 0.25)
	if ResourceLoader.exists(next):
		get_tree().change_scene_to_file(next)
	else:
		push_error("Opening: missing %s" % next)
