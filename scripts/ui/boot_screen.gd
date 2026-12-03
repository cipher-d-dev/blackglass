extends Control
## Title screen and main menu: the burning skyline, the title, and
## PLAY / LEVELS / SETTINGS (/ QUIT on desktop). The first PLAY starts the
## opening film, which hands into Level 1; after Level 1 has been finished,
## PLAY goes to level select. The film also opens every launch, before this
## menu appears.

const NEXT_SCENE := "res://scenes/cinematics/opening.tscn"
const SELECT_SCENE := "res://scenes/main/level_select.tscn"

@onready var _title: Label = %Title
@onready var _status: Label = %Status
@onready var _prompt: Label = %Prompt
@onready var _version: Label = %Version
@onready var _fade: ColorRect = %Fade

var _time: float = 0.0
var _leaving: bool = false
var _menu: VBoxContainer


func _ready() -> void:
	GameSettings.load_settings()
	# Every launch opens with the film (hold or tap SKIP to pass it).
	var film := load(NEXT_SCENE) as PackedScene
	if film != null and not _film_played():
		_leaving = true
		get_tree().change_scene_to_packed.call_deferred(film)
		return
	Audio.music(true)
	Audio.theme(true)
	Audio.set_intensity(0.0)
	get_tree().paused = false
	Engine.time_scale = 1.0
	_version.text = "v%s" % ProjectSettings.get_setting("application/config/version", "0.0.0")
	_prompt.visible = false
	_fade.color.a = 1.0
	_title.modulate.a = 0.0
	_build_menu()
	_menu.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.8)
	tw.tween_property(_title, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_menu, "modulate:a", 1.0, 0.4)
	tw.tween_callback(func() -> void: (_menu.get_child(0) as Button).grab_focus())


func _film_played() -> bool:
	var script := load("res://scripts/cinematics/opening.gd") as GDScript
	return script == null or bool(script.get("played_this_launch"))


func _build_menu() -> void:
	_menu = VBoxContainer.new()
	_menu.theme = UIKit.theme()
	_menu.add_theme_constant_override(&"separation", 8)
	_menu.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu.offset_bottom = -34.0
	add_child(_menu)
	move_child(_menu, _fade.get_index())  # Keep the fade on top.
	_menu.add_child(UIKit.button("PLAY", _play, 320))
	_menu.add_child(UIKit.button("LEVELS", func() -> void: _go(SELECT_SCENE), 320))
	_menu.add_child(UIKit.button("SETTINGS", _settings, 320))
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		_menu.add_child(UIKit.button("QUIT", func() -> void: get_tree().quit(), 320))


func _process(delta: float) -> void:
	_time += delta
	_status.modulate.a = 0.55 + 0.45 * absf(sin(_time * 2.2))


func _play() -> void:
	_go(SELECT_SCENE if Progress.completed("level_01") else NEXT_SCENE)


func _go(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.35)
	tw.tween_callback(func() -> void:
		if ResourceLoader.exists(path):
			get_tree().change_scene_to_file(path)
		else:
			push_error("Boot screen: missing scene %s" % path))


func _settings() -> void:
	_menu.visible = false
	var s := SettingsPanel.new()
	add_child(s)
	move_child(s, _fade.get_index())
	s.closed.connect(func() -> void:
		_menu.visible = true
		(_menu.get_child(2) as Button).grab_focus())
