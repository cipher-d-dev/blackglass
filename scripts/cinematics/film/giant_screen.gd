class_name GiantScreen
extends Node2D
## A huge city screen: shows an image (with scanlines and glow) or a solid
## alarm colour with text. switch_to_alarm() flips it mid-shot.

const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")

@export var size: Vector2 = Vector2(520, 290)
@export var image: Texture2D
@export var tint: Color = Color(0.75, 0.9, 1.0)
@export var alarm_text: String = "BLACKOUT PROTOCOL"
var alarm: bool = false
var _time: float = 0.0


func switch_to_alarm() -> void:
	alarm = true


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	var glow := Color(1.0, 0.25, 0.15) if alarm else tint
	for i in 4:
		draw_rect(r.grow(14.0 + float(i) * 22.0), Color(glow, 0.05))
	draw_rect(r.grow(8), Color(0.02, 0.02, 0.03))
	if alarm:
		var flick := 0.85 + 0.15 * sin(_time * 17.0)
		draw_rect(r, Color(0.7 * flick, 0.08, 0.05))
		var fs := int(size.y * 0.16)
		var tw := FONT.get_string_size(alarm_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(FONT, Vector2(-tw * 0.5, fs * 0.35), alarm_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.85, 0.8))
	elif image != null:
		draw_texture_rect(image, r, false, Color(tint, 1.0))
	var y := r.position.y
	while y < r.end.y:
		draw_rect(Rect2(r.position.x, y, r.size.x, 1.5), Color(0, 0, 0, 0.22))
		y += 4.0
