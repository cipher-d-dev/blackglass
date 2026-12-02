class_name DebugOverlay
extends CanvasLayer
## TEMPORARY development overlay (F3): movement state, velocity, contacts, FPS.

@export var player: PlayerController
@export var start_visible: bool = true

var _label: Label


func _ready() -> void:
	layer = 50
	_label = Label.new()
	_label.position = Vector2(16, 110)
	_label.add_theme_font_size_override(&"font_size", 15)
	_label.add_theme_color_override(&"font_color", Color(0.75, 1.0, 0.8))
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 4)
	add_child(_label)
	visible = start_visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle"):
		visible = not visible


func _process(_delta: float) -> void:
	if not visible or player == null:
		return
	var info := player.debug_info()
	var lines: PackedStringArray = ["FPS %d" % Engine.get_frames_per_second()]
	for k: String in info:
		lines.append("%s: %s" % [k, str(info[k])])
	_label.text = "\n".join(lines)
