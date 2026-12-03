class_name SystemText
extends Node2D
## SENTINEL talking, in the world: white typewriter text in the same
## typeface as the opening SOS readout, typed out with the same tick when
## Kael comes within `trigger_range`. Used sparingly; it is foreshadowing.

@export_multiline var text: String = "COURIER: PROCEED."
@export var trigger_range: float = 420.0
@export var font_size: int = 30
@export var color: Color = Color(0.95, 0.97, 1.0)
## Start typing at once (films), instead of waiting for Kael.
@export var autostart: bool = false

var _shown: int = 0
var _started := false
var _acc: float = 0.0
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if not _started and autostart:
		_started = true
	if not _started:
		var p := get_tree().get_first_node_in_group(&"player") as Node2D
		if p != null and absf(p.global_position.x - global_position.x) < trigger_range:
			_started = true
		return
	if _shown < text.length():
		_acc += delta
		while _acc >= 0.06 and _shown < text.length():
			_acc -= 0.06
			_shown += 1
			if text[_shown - 1] != " ":
				Audio.sfx(&"type_tick", null, -8.0)
	queue_redraw()


func _draw() -> void:
	if not _started:
		return
	var f := CinematicUI.FONT_TYPE
	var s := text.substr(0, _shown)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var o := Vector2(-w * 0.5, 0)
	# Dark plate so it reads on any world, pale or dark.
	var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_rect(Rect2(o + Vector2(-16, -font_size - 6), Vector2(maxf(tw, 1.0) + font_size + 32, font_size + 22)), Color(0.04, 0.04, 0.05, 0.88))
	draw_string(f, o + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.6))
	draw_string(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	if _shown < text.length() or fmod(_time, 0.9) < 0.45:
		var cx := o.x + f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 4.0
		draw_rect(Rect2(cx, -font_size * 0.75, font_size * 0.5, font_size * 0.85), Color(color, 0.85))
