class_name SettingsPanel
extends PanelContainer
## Settings, shared by the main menu and the pause menu.
## Touch controls (swipe / buttons), music and effects volume, screen shake.

signal closed

var _scheme_button: Button
var _shake_button: Button
var _gfx_button: Button
var _fps_button: Button


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(700, 0)
	GameSettings.load_settings()
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 18)
	add_child(v)
	v.add_child(UIKit.title("SETTINGS", 36))
	_scheme_button = Button.new()
	_scheme_button.custom_minimum_size = Vector2(260, 56)
	_scheme_button.pressed.connect(_toggle_scheme)
	v.add_child(UIKit.row("Touch controls", _scheme_button))
	v.add_child(UIKit.caption("Swipe: hold left side to run · swipe up jump · swipe down slide · tap pulse", 15))
	v.add_child(UIKit.row("Music", UIKit.slider(GameSettings.music_volume, func(x: float) -> void:
		GameSettings.music_volume = x
		GameSettings.apply())))
	v.add_child(UIKit.row("Effects", UIKit.slider(GameSettings.sfx_volume, func(x: float) -> void:
		GameSettings.sfx_volume = x
		GameSettings.apply())))
	_shake_button = Button.new()
	_shake_button.custom_minimum_size = Vector2(260, 56)
	_shake_button.pressed.connect(func() -> void:
		GameSettings.screen_shake = not GameSettings.screen_shake
		_refresh())
	v.add_child(UIKit.row("Screen shake", _shake_button))
	_gfx_button = Button.new()
	_gfx_button.custom_minimum_size = Vector2(260, 56)
	_gfx_button.pressed.connect(func() -> void:
		GameSettings.graphics = "quality" if GameSettings.graphics == "performance" else "performance"
		GameSettings.apply()
		_refresh())
	v.add_child(UIKit.row("Graphics", _gfx_button))
	_fps_button = Button.new()
	_fps_button.custom_minimum_size = Vector2(260, 56)
	_fps_button.pressed.connect(func() -> void:
		GameSettings.show_fps = not GameSettings.show_fps
		_refresh())
	v.add_child(UIKit.row("Show FPS", _fps_button))
	var back := UIKit.button("BACK", _close, 260)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	_refresh()
	_scheme_button.grab_focus.call_deferred()
	# Centre once the size is known.
	resized.connect(func() -> void: pivot_offset = size * 0.5; position = (get_viewport_rect().size - size) * 0.5)


func _toggle_scheme() -> void:
	GameSettings.control_scheme = "buttons" if GameSettings.control_scheme == "swipe" else "swipe"
	_refresh()
	get_tree().call_group(&"touch_controls", &"refresh_scheme")
	get_tree().call_group(&"hints", &"refresh")


func _refresh() -> void:
	_scheme_button.text = "SWIPE" if GameSettings.control_scheme == "swipe" else "BUTTONS"
	_shake_button.text = "ON" if GameSettings.screen_shake else "OFF"
	_gfx_button.text = "PERFORMANCE" if GameSettings.graphics == "performance" else "QUALITY"
	_fps_button.text = "ON" if GameSettings.show_fps else "OFF"


func _close() -> void:
	Audio.sfx(&"ui_back")
	GameSettings.save()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_close()
