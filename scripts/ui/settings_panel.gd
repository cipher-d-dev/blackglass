class_name SettingsPanel
extends PanelContainer
## Settings, shared by the main menu and the pause menu.
## Touch controls (swipe / buttons), music and effects volume, screen shake.

signal closed

var _scheme_button: Button
var _shake_button: Button
var _gfx_button: Button
var _fps_button: Button
var _tut_button: Button
var _cam_button: Button
var _scheme_caption: Label


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(700, 0)
	GameSettings.load_settings()
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 10)
	add_child(v)
	v.add_child(UIKit.title("SETTINGS", 36))
	_scheme_button = Button.new()
	_scheme_button.custom_minimum_size = Vector2(260, 56)
	_scheme_button.pressed.connect(_toggle_scheme)
	v.add_child(UIKit.row("Touch controls", _scheme_button))
	_scheme_caption = UIKit.caption("", 15)
	v.add_child(_scheme_caption)
	_cam_button = Button.new()
	_cam_button.custom_minimum_size = Vector2(260, 52)
	_cam_button.pressed.connect(func() -> void:
		GameSettings.camera_view = "close" if GameSettings.camera_view == "wide" else "wide"
		GameSettings.apply()
		_refresh())
	v.add_child(UIKit.row("Camera", _cam_button))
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
	_tut_button = Button.new()
	_tut_button.custom_minimum_size = Vector2(260, 56)
	_tut_button.pressed.connect(func() -> void:
		var order := ["first", "always", "off"]
		GameSettings.tutorial = order[(order.find(GameSettings.tutorial) + 1) % order.size()]
		_refresh())
	v.add_child(UIKit.row("Level 1 tutorial", _tut_button))
	var back := UIKit.button("BACK", _close, 260)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	_refresh()
	_scheme_button.grab_focus.call_deferred()
	# Centre once the size is known.
	resized.connect(func() -> void: pivot_offset = size * 0.5; position = (get_viewport_rect().size - size) * 0.5)


func _toggle_scheme() -> void:
	var order := ["simple", "swipe", "buttons"]
	GameSettings.control_scheme = order[(order.find(GameSettings.control_scheme) + 1) % order.size()]
	GameSettings.apply()
	_refresh()
	get_tree().call_group(&"touch_controls", &"refresh_scheme")
	get_tree().call_group(&"hints", &"refresh")


func _refresh() -> void:
	_scheme_button.text = {"simple": "SIMPLE (AUTO-RUN)", "swipe": "CLASSIC · SWIPE", "buttons": "CLASSIC · BUTTONS"}.get(GameSettings.control_scheme, "SIMPLE (AUTO-RUN)")
	_shake_button.text = "ON" if GameSettings.screen_shake else "OFF"
	_gfx_button.text = "PERFORMANCE" if GameSettings.graphics == "performance" else "QUALITY"
	_fps_button.text = "ON" if GameSettings.show_fps else "OFF"
	_tut_button.text = {"first": "FIRST PLAY", "always": "ALWAYS", "off": "OFF"}.get(GameSettings.tutorial, "FIRST PLAY")
	_cam_button.text = "CLOSE" if GameSettings.camera_view == "close" else "WIDE"
	_scheme_caption.text = {
		"simple": "Runs for you · swipe up jump · swipe down slide · tap pulse",
		"swipe": "Hold left side to run · swipe up jump · swipe down slide · tap pulse",
		"buttons": "On-screen buttons: ◀ ▶ run · jump · slide · pulse",
	}.get(GameSettings.control_scheme, "")


func _close() -> void:
	Audio.sfx(&"ui_back")
	GameSettings.save()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_close()
