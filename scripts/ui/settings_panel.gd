class_name SettingsPanel
extends PanelContainer
## Settings, shared by the main menu and the pause menu.
## Two tabs: GAMEPLAY (speed, controls, camera, tutorial) and
## SOUND & SCREEN (volumes, shake, graphics, FPS).

signal closed

var _scheme_button: Button
var _shake_button: Button
var _gfx_button: Button
var _fps_button: Button
var _tut_button: Button
var _cam_button: Button
var _scheme_caption: Label
var _diff_button: Button
var _diff_caption: Label
var _speed_button: Button
var _speed_caption: Label
var _tab_game: Button
var _tab_av: Button
var _pages: Array = []


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(700, 0)
	GameSettings.load_settings()
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 10)
	add_child(v)
	v.add_child(UIKit.title("SETTINGS", 36))
	# Two groups, one shown at a time.
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override(&"separation", 12)
	v.add_child(tabs)
	var game := VBoxContainer.new()
	game.add_theme_constant_override(&"separation", 10)
	var av := VBoxContainer.new()
	av.add_theme_constant_override(&"separation", 10)
	v.add_child(game)
	v.add_child(av)
	_tab_game = _tab("GAMEPLAY", tabs, func() -> void: _show_tab(0))
	_tab_av = _tab("SOUND & SCREEN", tabs, func() -> void: _show_tab(1))
	_pages = [game, av]

	# GAMEPLAY
	_diff_button = _choice(game, "Difficulty", func() -> void:
		var order := ["easy", "medium", "hard"]
		GameSettings.difficulty = order[(order.find(GameSettings.difficulty) + 1) % order.size()]
		_refresh())
	_diff_caption = UIKit.caption("", 15)
	game.add_child(_diff_caption)
	_speed_button = _choice(game, "Game speed", func() -> void:
		GameSettings.game_speed = "fast" if GameSettings.game_speed == "slow" else "slow"
		# Mid-run (from the pause menu): the new pace applies on resume.
		if get_tree().current_scene is Level:
			Engine.time_scale = GameSettings.pace()
		_refresh())
	_speed_caption = UIKit.caption("", 15)
	game.add_child(_speed_caption)
	_scheme_button = _choice(game, "Touch controls", _toggle_scheme)
	_scheme_caption = UIKit.caption("", 15)
	game.add_child(_scheme_caption)
	_cam_button = _choice(game, "Camera", func() -> void:
		GameSettings.camera_view = "close" if GameSettings.camera_view == "wide" else "wide"
		GameSettings.apply()
		_refresh())
	_tut_button = _choice(game, "Level 1 tutorial", func() -> void:
		var order := ["first", "always", "off"]
		GameSettings.tutorial = order[(order.find(GameSettings.tutorial) + 1) % order.size()]
		_refresh())

	# SOUND & SCREEN
	av.add_child(UIKit.row("Music", UIKit.slider(GameSettings.music_volume, func(x: float) -> void:
		GameSettings.music_volume = x
		GameSettings.apply())))
	av.add_child(UIKit.row("Effects", UIKit.slider(GameSettings.sfx_volume, func(x: float) -> void:
		GameSettings.sfx_volume = x
		GameSettings.apply())))
	_shake_button = _choice(av, "Screen shake", func() -> void:
		GameSettings.screen_shake = not GameSettings.screen_shake
		_refresh())
	_gfx_button = _choice(av, "Graphics", func() -> void:
		GameSettings.graphics = "quality" if GameSettings.graphics == "performance" else "performance"
		GameSettings.apply()
		_refresh())
	_fps_button = _choice(av, "Show FPS", func() -> void:
		GameSettings.show_fps = not GameSettings.show_fps
		_refresh())

	var back := UIKit.button("BACK", _close, 260)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	_show_tab(0)
	_refresh()
	_speed_button.grab_focus.call_deferred()
	# Centre once the size is known.
	resized.connect(func() -> void: pivot_offset = size * 0.5; position = (get_viewport_rect().size - size) * 0.5)


func _tab(text: String, parent: Control, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(250, 48)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _choice(parent: Control, label_text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(260, 54)
	b.pressed.connect(on_press)
	parent.add_child(UIKit.row(label_text, b))
	return b


func _show_tab(i: int) -> void:
	for k in _pages.size():
		(_pages[k] as Control).visible = k == i
	_tab_game.button_pressed = i == 0
	_tab_av.button_pressed = i == 1
	# The panel shrinks or grows to the page: re-centre.
	reset_size.call_deferred()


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
	_diff_button.text = GameSettings.difficulty.to_upper()
	_diff_caption.text = {
		"easy": "Falls are free · the original pace of danger",
		"medium": "Falls cost a life · faster lasers and Sentinels",
		"hard": "2 lives · no healing · lasers and Sentinels at full aggression",
	}.get(GameSettings.difficulty, "")
	if get_tree().current_scene is Level:
		_diff_caption.text += "  (next run)"
	_speed_button.text = "SLOW" if GameSettings.game_speed == "slow" else "FAST"
	_speed_caption.text = "A calmer pace, more time to react" if GameSettings.game_speed == "slow" else "Full speed, for experienced runners"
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
