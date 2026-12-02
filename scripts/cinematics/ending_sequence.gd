class_name EndingSequence
extends Node
## Level 1 ending, played when the run finishes: Castro lands outside the
## district wall, the screens of the next district switch to wanted notices,
## the device wakes with the Stage 2 countdown, title card, then results.
## Tap / any key on the results returns to the title screen.

const TITLE_SCENE := "res://scenes/main/boot_screen.tscn"
const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")

@export var level: Level
@export var camera: FollowCamera
## Where Castro stops running.
@export var stop_x: float = 15950.0
## Camera focus while the screens light up.
@export var look_at: Vector2 = Vector2(16200, -620)
## Billboards that switch to wanted notices.
@export var screens: Array[NodePath] = []
## Tests / recordings: don't wait for a tap at the end.
@export var auto_continue: bool = false

var ui: CinematicUI
var finished: bool = false
var _results: Label
var _prompt: Label
var _waiting_input: bool = false


func _ready() -> void:
	if level == null:
		push_error("EndingSequence: no level assigned.")
		return
	level.run_finished.connect(_play)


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
		var tw := create_tween()
		tw.tween_interval(0.3)
		tw.tween_callback(func() -> void: hud.visible = false)

	# Run out to the stop point, then stand.
	var t := 0.0
	while p.global_position.x < stop_x and t < 4.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	p.scripted_input_x = 0.0
	await ui.wait(0.4)

	# Camera lifts to the district beyond; every screen turns on him.
	if camera != null:
		camera.target = null
		var ct := create_tween()
		ct.tween_property(camera, "global_position", look_at, 1.6).set_trans(Tween.TRANS_SINE)
	await ui.wait(1.0)
	for path in screens:
		var b := get_node_or_null(path) as Billboard
		if b == null:
			continue
		b.mode = 0
		b.lines = PackedStringArray(["UNCLEARED PERSON", "REPORT ON SIGHT"])
		b.show_silhouette = true
		await ui.wait(0.25)
	await ui.wait(1.4)

	# The device wakes.
	var dev := DeviceReadout.new()
	ui.add_child(dev)
	dev.show_device()
	Audio.set_intensity(0.0)
	Audio.sfx(&"device_beep")
	await ui.wait(3.4)
	var fade := create_tween()
	fade.tween_property(dev, "modulate:a", 0.0, 0.5)
	await ui.wait(0.6)
	await ui.caption("BLACKGLASS", "TO BE CONTINUED", 2.6)

	_show_results(run_time)
	finished = true
	if auto_continue:
		return
	_waiting_input = true


func _show_results(run_time: float) -> void:
	var lines := PackedStringArray()
	lines.append("DISTRICT ESCAPED")
	lines.append("TIME   %s" % RunHUD._fmt(run_time))
	if level.shards_total > 0:
		lines.append("DATA   %d / %d" % [level.shards_collected, level.shards_total])
	lines.append("TRICKS   %d" % level.tricks_performed)
	_results = Label.new()
	_results.text = "\n".join(lines)
	_results.add_theme_font_override(&"font", FONT_BOLD)
	_results.add_theme_font_size_override(&"font_size", 30)
	_results.add_theme_color_override(&"font_color", Color(0.85, 0.95, 1.0))
	_results.add_theme_constant_override(&"line_spacing", 8)
	_results.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results.set_anchors_preset(Control.PRESET_CENTER)
	_results.offset_left = -400.0
	_results.offset_right = 400.0
	_results.offset_top = -120.0
	_results.offset_bottom = 120.0
	_results.modulate.a = 0.0
	ui.add_child(_results)
	_prompt = Label.new()
	_prompt.text = "TAP TO CONTINUE"
	_prompt.add_theme_font_override(&"font", FONT_MED)
	_prompt.add_theme_font_size_override(&"font_size", 18)
	_prompt.add_theme_color_override(&"font_color", Color(0.6, 0.85, 1.0))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -300.0
	_prompt.offset_right = 300.0
	_prompt.offset_top = -140.0
	_prompt.offset_bottom = -110.0
	_prompt.modulate.a = 0.0
	ui.add_child(_prompt)
	var tw := create_tween()
	tw.tween_property(_results, "modulate:a", 1.0, 0.6)
	tw.tween_property(_prompt, "modulate:a", 1.0, 0.4)


func _input(event: InputEvent) -> void:
	if not _waiting_input:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed)
	if pressed:
		_waiting_input = false
		get_viewport().set_input_as_handled()
		await ui.fade(1.0, 0.5)
		get_tree().change_scene_to_file(TITLE_SCENE)
