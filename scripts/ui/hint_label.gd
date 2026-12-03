class_name HintLabel
extends Label
## A world-space tutorial hint whose wording matches the player's input:
## keyboard, swipe gestures or on-screen buttons. Fades in as the player
## approaches and out once they are past it.

@export var keyboard_text: String = ""
@export var swipe_text: String = ""
@export var buttons_text: String = ""
@export var show_distance: float = 900.0

var _player: Node2D


func _ready() -> void:
	refresh()
	# Readable over the bright painted city.
	add_theme_color_override(&"font_color", Color(0.94, 0.98, 1.0))
	add_theme_color_override(&"font_outline_color", Color(0.01, 0.03, 0.07, 0.92))
	add_theme_constant_override(&"outline_size", 8)
	add_to_group(&"hints")
	modulate.a = 0.0


func refresh() -> void:
	GameSettings.load_settings()
	var touch := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	var t := keyboard_text
	if touch:
		t = buttons_text if GameSettings.control_scheme == "buttons" else swipe_text
	if t.is_empty():
		t = keyboard_text
	if GameSettings.control_scheme == "simple":
		# Simple mode runs for you: drop the run instructions.
		t = t.replace("HOLD LEFT SIDE TO RUN · ", "").replace("A / D  RUN      ", "")
		if t == "RUN":
			t = ""
	text = t


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
		return
	var dx := global_position.x - _player.global_position.x
	var want := 1.0 if (dx < show_distance and dx > -250.0) else 0.0
	modulate.a = move_toward(modulate.a, want, delta * 2.0)
