extends Control
## Title screen: the burning skyline, the title, "tap to start".
## Starts the opening sequence (which hands into Level 1) until the real
## main menu exists (Phase 6).
## The movement sandbox stays available in the editor for tuning.

const NEXT_SCENE := "res://scenes/cinematics/opening.tscn"

@onready var _title: Label = %Title
@onready var _status: Label = %Status
@onready var _prompt: Label = %Prompt
@onready var _version: Label = %Version
@onready var _fade: ColorRect = %Fade

var _time: float = 0.0
var _leaving: bool = false


func _ready() -> void:
	_version.text = "v%s" % ProjectSettings.get_setting("application/config/version", "0.0.0")
	_prompt.text = "TAP TO START" if DisplayServer.is_touchscreen_available() else "PRESS ANY KEY"
	_fade.color.a = 1.0
	_title.modulate.a = 0.0
	_prompt.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.8)
	tw.tween_property(_title, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_prompt, "modulate:a", 1.0, 0.5)


func _process(delta: float) -> void:
	_time += delta
	_status.modulate.a = 0.55 + 0.45 * absf(sin(_time * 2.2))
	if not _leaving and _prompt.modulate.a >= 0.99:
		_prompt.self_modulate.a = 0.5 + 0.5 * absf(sin(_time * 1.8))


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	var go: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if go:
		_leaving = true
		get_viewport().set_input_as_handled()
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 0.35)
		tw.tween_callback(func() -> void:
			if ResourceLoader.exists(NEXT_SCENE):
				get_tree().change_scene_to_file(NEXT_SCENE)
			else:
				push_error("Boot screen: missing scene %s" % NEXT_SCENE))
