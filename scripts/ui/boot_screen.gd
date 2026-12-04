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
var _hero_roof: Node2D
## The furthest unlocked district not yet finished (CONTINUE goes there).
var _continue_i: int = -1


func _ready() -> void:
	GameSettings.load_settings()
	# Mavuly Hackathon user tracking: real Android app only (see the class).
	MavulyTracker.start(get_tree())
	# Every launch opens with the film (hold or tap SKIP to pass it).
	var film := load(NEXT_SCENE) as PackedScene
	if film != null and not _film_played():
		_leaving = true
		get_tree().change_scene_to_packed.call_deferred(film)
		return
	Audio.music(true)
	Audio.theme(true)
	Audio.solemn(false)
	Audio.set_intensity(0.0)
	get_tree().paused = false
	Engine.time_scale = 1.0
	_version.text = "v%s" % ProjectSettings.get_setting("application/config/version", "0.0.0")
	_prompt.visible = false
	if Progress.completed("level_12"):
		_status.text = "THANK YOU, COURIER."
	elif Progress.completed("level_10"):
		_status.text = "BLACKOUT PROTOCOL LIFTED"
	_fade.color.a = 1.0
	_title.modulate.a = 0.0
	_layout_left()
	_build_hero()
	_build_menu()
	_menu.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.8)
	tw.tween_property(_title, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_menu, "modulate:a", 1.0, 0.4)
	tw.tween_callback(func() -> void: (_menu.get_child(0) as Button).grab_focus())


## Title block on the left; the right side is Kael's.
func _layout_left() -> void:
	var rule := get_node(^"Rule") as Control
	for c: Control in [_title, _status]:
		c.anchor_left = 0.0
		c.anchor_right = 0.6
		c.anchor_top = 0.26
		c.anchor_bottom = 0.26
		c.offset_left = 72.0
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title.add_theme_font_size_override(&"font_size", 104)
	rule.anchor_left = 0.0
	rule.anchor_right = 0.0
	rule.anchor_top = 0.26
	rule.anchor_bottom = 0.26
	rule.offset_left = 78.0
	rule.offset_right = 78.0 + 240.0


## Foreground: a black roof edge on the right with Kael (the real model)
## standing on it, watching the city; a rim of cyan from the street glow.
func _build_hero() -> void:
	var world := get_node(^"World") as Node2D
	var roof := Node2D.new()
	roof.draw.connect(func() -> void:
		var vs := get_viewport_rect().size
		var top := vs.y * 0.8
		var x0 := vs.x * 0.64
		var ink := Color(0.012, 0.014, 0.022)
		roof.draw_colored_polygon(PackedVector2Array([Vector2(x0, top), Vector2(vs.x + 10, top),
			Vector2(vs.x + 10, vs.y + 10), Vector2(x0 - 30, vs.y + 10), Vector2(x0 - 6, top + 40)]), ink)
		roof.draw_line(Vector2(x0, top), Vector2(vs.x, top), Color(0.45, 0.92, 1.0, 0.35), 2.0)
		# Parapet, a vent and an antenna mast with a red lamp.
		roof.draw_rect(Rect2(x0, top - 10, 16, 10), ink)
		roof.draw_rect(Rect2(vs.x * 0.86, top - 46, 70, 46), ink)
		roof.draw_rect(Rect2(vs.x * 0.86 + 8, top - 52, 54, 6), ink)
		roof.draw_line(Vector2(vs.x * 0.95, top), Vector2(vs.x * 0.95, top - 210), ink, 4.0)
		roof.draw_line(Vector2(vs.x * 0.95 - 18, top - 160), Vector2(vs.x * 0.95 + 18, top - 160), ink, 3.0)
		roof.draw_line(Vector2(vs.x * 0.95 - 12, top - 190), Vector2(vs.x * 0.95 + 12, top - 190), ink, 3.0)
		if fmod(_time, 1.6) < 0.8:
			roof.draw_circle(Vector2(vs.x * 0.95, top - 214), 10.0, Color(1, 0.25, 0.15, 0.25))
			roof.draw_circle(Vector2(vs.x * 0.95, top - 214), 4.0, Color(1, 0.3, 0.2)))
	world.add_child(roof)
	var kael := SilhouetteModel.new()
	kael.start_clip = "idle"
	kael.rim_color = Store.rim_color() if Store.rim_color().a > 0.1 else Color(0.45, 0.92, 1.0, 0.55)
	var vs := get_viewport_rect().size
	kael.position = Vector2(vs.x * 0.74, vs.y * 0.8)
	kael.scale = Vector2.ONE * 2.1
	world.add_child(kael)
	kael.facing = -1
	_hero_roof = roof


func _film_played() -> bool:
	var script := load("res://scripts/cinematics/opening.gd") as GDScript
	return script == null or bool(script.get("played_this_launch"))


func _build_menu() -> void:
	_menu = VBoxContainer.new()
	_menu.theme = UIKit.theme()
	_menu.add_theme_constant_override(&"separation", 8)
	_menu.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_menu.grow_horizontal = Control.GROW_DIRECTION_END
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu.offset_left = 72.0
	_menu.offset_bottom = -40.0
	add_child(_menu)
	move_child(_menu, _fade.get_index())  # Keep the fade on top.
	if Progress.completed("level_01"):
		for i in Progress.LEVELS.size():
			if Progress.unlocked(i) and (_continue_i < 0 or not Progress.completed(Progress.LEVELS[i].id)):
				_continue_i = i
				if not Progress.completed(Progress.LEVELS[i].id):
					break
	var play_text := "PLAY"
	if _continue_i >= 0:
		play_text = "CONTINUE  ·  %s %s" % [Progress.LEVELS[_continue_i].num, Progress.LEVELS[_continue_i].title]
	_menu.add_child(UIKit.button(play_text, _play, 400))
	_menu.add_child(UIKit.button("LEVELS", func() -> void: _go(SELECT_SCENE), 400))
	_menu.add_child(UIKit.button("STORE", _store, 400))
	_menu.add_child(UIKit.button("SETTINGS", _settings, 400))
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		_menu.add_child(UIKit.button("QUIT", func() -> void: get_tree().quit(), 400))


func _process(delta: float) -> void:
	_time += delta
	_status.modulate.a = 0.55 + 0.45 * absf(sin(_time * 2.2))
	if _hero_roof != null:
		_hero_roof.queue_redraw()


func _play() -> void:
	if _continue_i >= 0:
		Level.play_intro = true
		_go(Progress.LEVELS[_continue_i].scene)
	else:
		_go(NEXT_SCENE)


func _go(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.35)
	tw.tween_callback(func() -> void:
		if ResourceLoader.exists(path):
			SceneLoader.go(get_tree(), path)
		else:
			push_error("Boot screen: missing scene %s" % path))


func _store() -> void:
	_menu.visible = false
	var s := StoreScreen.new()
	add_child(s)
	move_child(s, _fade.get_index())
	s.closed.connect(func() -> void:
		_menu.visible = true
		(_menu.get_child(2) as Button).grab_focus())


func _settings() -> void:
	_menu.visible = false
	var s := SettingsPanel.new()
	add_child(s)
	move_child(s, _fade.get_index())
	s.closed.connect(func() -> void:
		_menu.visible = true
		(_menu.get_child(3) as Button).grab_focus())
