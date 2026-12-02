extends Node2D
## Opening film ("living film"): the Unity Festival -> the attack -> SENTINEL
## turns -> Castro finds Engineer Iris Vale -> the device -> the window jump,
## which hands straight into Level 1 (it bursts through the server-room glass).
##
## Built from still illustrations (Gemini) that are cut into layers and
## animated in-engine: slow push-ins, crossfades, real-time rain, a sweeping
## red searchlight, the blast flash and screen shake. Text is minimal -- two
## title cards plus short subtitles -- following docs/opening_prompt_pack.md.
## No dialogue boxes, no "tap to continue".
##
## Story canon (owner-approved): Castro, Engineer Iris Vale, the city of
## Halcyon. The failsafe, the faction and Iris's own role are left open.

const NEXT_SCENE := "res://scenes/levels/level_01_rooftops.tscn"
const RED := Color(1.0, 0.33, 0.2)
const CYAN := Color(0.55, 0.9, 1.0)
const WARM := Color(1.0, 0.82, 0.55)
const CENTER := Vector2(640, 360)

const BG := "res://assets/opening/%s.jpg"
const CUT := "res://assets/opening/cutouts/%s.png"

var ui: CinematicUI
var world: Node2D          # Holds the film sprites; jittered for screen shake.
var rain: RainLayer
var red_wash: ColorRect
var _bgs: Array[Sprite2D] = []
var _bg_i: int = 0


func _ready() -> void:
	world = Node2D.new()
	add_child(world)
	for i in 2:
		var s := Sprite2D.new()
		s.position = CENTER
		s.modulate.a = 0.0
		world.add_child(s)
		_bgs.append(s)

	rain = RainLayer.new()
	rain.area = Vector2(1360, 820)
	rain.count = 150
	rain.color = Color(0.6, 0.8, 0.95, 0.0)
	rain.z_index = 50
	add_child(rain)

	red_wash = ColorRect.new()
	red_wash.color = Color(RED.r, RED.g, RED.b, 0.0)
	red_wash.position = Vector2.ZERO
	red_wash.size = Vector2(1280, 720)
	red_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	red_wash.z_index = 60
	add_child(red_wash)

	ui = CinematicUI.new()
	add_child(ui)
	ui.fade(1.0, 0.01)

	Audio.music(true)
	Audio.set_intensity(0.0)
	_play.call_deferred()


# --------------------------------------------------------------------------
# Film helpers
# --------------------------------------------------------------------------

func _tex(name: String, folder: String = BG) -> Texture2D:
	var path := folder % name
	return load(path) if ResourceLoader.exists(path) else null


## Crossfade to a new background and push in on it (Ken Burns). Returns the
## new sprite so a shot can punch or shift it further.
func _show_bg(name: String, s0: float, s1: float, dur: float, fade_time: float = 0.7) -> Sprite2D:
	var nxt := 1 - _bg_i
	var spr := _bgs[nxt]
	var old := _bgs[_bg_i]
	spr.texture = _tex(name)
	spr.scale = Vector2(s0, s0)
	spr.position = CENTER
	spr.modulate = Color(1, 1, 1, 0.0)
	var t := 0.0 if ui.skipping else fade_time
	var tw := create_tween().set_parallel(true)
	tw.tween_property(spr, "modulate:a", 1.0, t)
	tw.tween_property(old, "modulate:a", 0.0, t)
	tw.tween_property(spr, "scale", Vector2(s1, s1), dur).set_trans(Tween.TRANS_SINE)
	_bg_i = nxt
	return spr


func _char(name: String, pos: Vector2, sc: float, flip: bool = false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(name, CUT)
	s.position = pos
	s.scale = Vector2(-sc if flip else sc, sc)
	s.modulate.a = 0.0
	s.z_index = 10
	world.add_child(s)
	return s


func _fade_node(node: CanvasItem, to_a: float, time: float = 0.5) -> void:
	var t := 0.0 if ui.skipping else time
	var tw := create_tween()
	tw.tween_property(node, "modulate:a", to_a, maxf(t, 0.01))
	await tw.finished


func _wash(to_a: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(red_wash, "color:a", to_a, time if not ui.skipping else 0.01)


func _rain_to(a: float, time: float = 1.0) -> void:
	var tw := create_tween()
	tw.tween_property(rain, "color:a", a, time if not ui.skipping else 0.01)


func _shake(time: float, amount: float) -> void:
	if ui.skipping:
		return
	var tw := create_tween()
	var steps := int(time / 0.04)
	for i in steps:
		var k := 1.0 - float(i) / float(maxi(steps, 1))
		tw.tween_property(world, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * amount * k, 0.04)
	tw.tween_property(world, "position", Vector2.ZERO, 0.05)


# --------------------------------------------------------------------------
# Sequence (8 shots, following the prompt pack)
# --------------------------------------------------------------------------

func _play() -> void:
	ui.skip_requested.connect(_finish, CONNECT_ONE_SHOT)
	await ui.letterbox(true, 0.01)

	# Shot 1 -- City celebration: BG1. Title card HALCYON.
	_show_bg("bg_festival", 0.98, 1.06, 9.0, 0.01)
	_rain_to(0.10, 2.0)
	await ui.fade(0.0, 1.4)
	await ui.caption("HALCYON", "UNITY FESTIVAL", 2.4, WARM)

	# Shot 2 -- Being watched: BG2.
	_show_bg("bg_scan", 1.0, 1.06, 6.0)
	Audio.set_intensity(0.18)
	await ui.wait(0.5)
	await ui.subtitle("Every street watched by SENTINEL", 2.4, CYAN)

	# Shot 3 -- The blast: BG3, with an in-engine flash and shake.
	var blast := _show_bg("bg_blast", 1.02, 1.12, 4.0, 0.3)
	Audio.sfx(&"explosion")
	Audio.set_intensity(0.85)
	await ui.flash(0.55)
	_shake(0.8, 16.0)
	var punch := create_tween()
	punch.tween_property(blast, "scale", Vector2(1.14, 1.14), 0.25)
	await ui.wait(1.6)

	# Shot 4 -- Lockdown: BG4 + a SENTINEL drone with a red beam. BLACKOUT PROTOCOL.
	_show_bg("bg_lockdown", 1.0, 1.07, 6.0)
	_rain_to(0.16, 1.0)
	var dr := _char("ch_drone", Vector2(430, 150), 0.5)
	var drv := _drone_light(Vector2(430, 150), 70.0, RED)
	_fade_node(dr, 1.0, 0.5)
	var dr_drift := create_tween().set_parallel(true)
	dr_drift.tween_property(dr, "position:x", 560.0, 5.0).set_trans(Tween.TRANS_SINE)
	dr_drift.tween_property(drv, "position:x", 560.0, 5.0).set_trans(Tween.TRANS_SINE)
	await ui.wait(0.6)
	await ui.subtitle("BLACKOUT PROTOCOL", 2.2, RED)
	_fade_node(dr, 0.0, 0.5)
	drv.beam_enabled = false

	# Shot 5 -- Castro: BG5, he watches then runs. Title card CASTRO.
	_show_bg("bg_rooftop_fire", 1.0, 1.08, 8.0)
	Audio.set_intensity(0.6)
	var watch := _char("ch_castro_watch", Vector2(815, 452), 0.56)
	_fade_node(watch, 1.0, 0.8)
	await ui.caption("CASTRO", "ROOFTOP COURIER", 2.2, Color(0.94, 0.97, 1.0))
	# He turns and runs: swap the standing pose for the run and carry him off.
	var run := _char("ch_castro_run", Vector2(815, 452), 0.56)
	_fade_node(watch, 0.0, 0.3)
	_fade_node(run, 1.0, 0.3)
	Audio.sfx(&"whoosh")
	var run_tw := create_tween().set_parallel(true)
	run_tw.tween_property(run, "position", Vector2(1120, 452), 1.3).set_trans(Tween.TRANS_SINE)
	run_tw.tween_property(run, "modulate:a", 0.0, 1.3)
	await ui.wait(1.0)

	# Shot 6 -- Handover: BG6 interior. Castro kneels by the slumped Iris.
	_show_bg("bg_server_room", 1.02, 1.07, 12.0)
	_rain_to(0.0, 1.0)
	Audio.set_intensity(0.32)
	var kneel := _char("ch_castro_kneel", Vector2(430, 474), 0.82)
	var iris := _char("ch_iris", Vector2(880, 486), 0.82, true)  # Mirror: she faces Castro.
	_fade_node(iris, 1.0, 0.7)
	await ui.wait(0.4)
	await _fade_node(kneel, 1.0, 0.7)
	await ui.subtitle("\"It wasn't an attack. They planned it.\"", 2.8, WARM)

	# Shot 7 -- Found: the room floods red as a searchlight sweeps in (BG7 made
	# in-engine from BG6). The device passes to Castro.
	Audio.sfx(&"lock_on")
	Audio.set_intensity(0.85)
	_wash(0.42, 1.2)
	var sweep_dr := _char("ch_drone", Vector2(1180, 120), 0.46)
	var sweep_lt := _drone_light(Vector2(1180, -40), -150.0, RED)
	sweep_lt.beam_length = 900.0
	sweep_lt.beam_alpha = 0.22
	_fade_node(sweep_dr, 1.0, 0.5)
	var sw := create_tween().set_parallel(true)
	sw.tween_property(sweep_dr, "position", Vector2(980, 150), 2.2).set_trans(Tween.TRANS_SINE)
	sw.tween_property(sweep_lt, "beam_angle", -210.0, 2.6).set_trans(Tween.TRANS_SINE)
	await ui.wait(0.5)
	await ui.subtitle("\"Evidence, and the key. Don't let them scan you. Run.\"", 3.0, WARM)

	# Shot 8 -- The jump: Castro sprints at the window and leaps. The glass
	# shatter happens in-engine at the start of Level 1.
	_fade_node(kneel, 0.0, 0.3)
	_fade_node(iris, 0.0, 0.3)
	_fade_node(sweep_dr, 0.0, 0.3)
	Audio.set_intensity(1.0)
	var leap := _char("ch_castro_leap_alt", Vector2(430, 400), 0.9)
	_fade_node(leap, 1.0, 0.25)
	var leap_tw := create_tween().set_parallel(true)
	leap_tw.tween_property(leap, "position", Vector2(880, 360), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	leap_tw.tween_property(leap, "scale", Vector2(1.08, 1.08), 1.0)
	await ui.wait(0.85)
	Audio.sfx(&"glass")
	await ui.flash(0.3)
	_finish()


func _drone_light(pos: Vector2, angle: float, col: Color) -> DroneVisual:
	var d := DroneVisual.new()
	d.position = pos
	d.beam_angle = angle
	d.beam_length = 520.0
	d.beam_alpha = 0.14
	d.eye_color = col
	d.auto_sweep = false
	d.z_index = 6
	world.add_child(d)
	return d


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
