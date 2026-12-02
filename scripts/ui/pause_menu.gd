class_name PauseMenu
extends CanvasLayer
## In-level pause: Resume, Restart from checkpoint, Restart level, Settings,
## Quit to title. Opens on Esc / P / gamepad Start, the on-screen pause
## button, the Android back button, or when the app loses focus.

const TITLE_SCENE := "res://scenes/main/boot_screen.tscn"

@export var level: Level

var _root: Control
var _menu: VBoxContainer
var _open: bool = false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"pause_menu")
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UIKit.theme()
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.01, 0.02, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override(&"separation", 14)
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(_menu)
	_menu.add_child(UIKit.title("PAUSED", 48))
	_menu.add_child(UIKit.button("RESUME", close))
	_menu.add_child(UIKit.button("RESTART FROM CHECKPOINT", _restart_checkpoint))
	_menu.add_child(UIKit.button("RESTART LEVEL", _restart_level))
	_menu.add_child(UIKit.button("SETTINGS", _settings))
	_menu.add_child(UIKit.button("QUIT TO TITLE", _quit))


func is_open() -> bool:
	return _open


func open() -> void:
	if _open or level == null or not level.running:
		return
	_open = true
	_root.visible = true
	_menu.visible = true
	get_tree().paused = true
	(_menu.get_child(1) as Button).grab_focus()


func close() -> void:
	if not _open:
		return
	_open = false
	_root.visible = false
	get_tree().paused = false
	# Never leave a touch action stuck after resuming.
	for a in [&"move_left", &"move_right", &"jump", &"slide", &"pulse"]:
		Input.action_release(a)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") or (event.is_action_pressed(&"ui_cancel") and _open and _menu.visible):
		get_viewport().set_input_as_handled()
		if _open:
			if _menu.visible:
				close()
		else:
			open()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _open:
			close()
		else:
			open()
	elif what == NOTIFICATION_APPLICATION_PAUSED or (what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile")):
		open()  # Phone call / app switch: never keep running in the background.


func _restart_checkpoint() -> void:
	close()
	level.respawn_player()


func _restart_level() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _settings() -> void:
	_menu.visible = false
	var s := SettingsPanel.new()
	_root.add_child(s)
	s.closed.connect(func() -> void:
		_menu.visible = true
		(_menu.get_child(4) as Button).grab_focus())


func _quit() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)
