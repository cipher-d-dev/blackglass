class_name DeviceReadout
extends Control
## Close-up of the BLACKGLASS device face waking up: header, a status line
## and a live countdown. Drawn in code; fades/scales in via show_device().

const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const CYAN := Color(0.45, 0.92, 1.0)
const RED := Color(1.0, 0.36, 0.22)

## Seconds on the countdown when it appears.
@export var countdown_start: float = 6.0 * 3600.0 - 1.0

var _remaining: float = 0.0
var _time: float = 0.0
var _boot: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Lower-centre, under the wanted screens rather than over them.
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(520, 250)
	offset_left = -260.0
	offset_right = 260.0
	offset_top = -40.0
	offset_bottom = 210.0
	pivot_offset = Vector2(260, 125)
	modulate.a = 0.0
	_remaining = countdown_start


func show_device() -> void:
	_boot = 0.0
	scale = Vector2(0.9, 0.9)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.4)
	tw.tween_property(self, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	_boot += delta
	if modulate.a > 0.0:
		_remaining = maxf(_remaining - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size if size.x > 0 else custom_minimum_size)
	var pulse := 0.6 + 0.4 * sin(_time * 3.0)
	# Housing + screen.
	draw_rect(r.grow(10.0), Color(0.02, 0.025, 0.035, 0.96))
	draw_rect(r.grow(10.0), Color(CYAN, 0.35 * pulse), false, 2.0)
	draw_rect(r.grow(22.0), Color(CYAN, 0.05 * pulse), false, 10.0)
	var y := r.position.y + 40.0
	_text(FONT_BOLD, "BLACKGLASS", Vector2(r.position.x + 28, y), 28, CYAN)
	_text(FONT_MED, "AUTHENTICATION KEY  ·  LINKED", Vector2(r.position.x + 28, y + 30), 14, Color(CYAN, 0.7))
	draw_line(Vector2(r.position.x + 28, y + 46), Vector2(r.end.x - 28, y + 46), Color(CYAN, 0.35), 1.0)
	if _boot < 0.9:
		var dots := ".".repeat(int(_boot * 6.0) % 4)
		_text(FONT_MED, "DECRYPTING" + dots, Vector2(r.position.x + 28, y + 96), 22, Color(CYAN, 0.8))
		return
	_text(FONT_MED, "NEXT STAGE OF OPERATION IN", Vector2(r.position.x + 28, y + 80), 16, Color(RED, 0.9))
	var h := int(_remaining / 3600.0)
	var m := int(fmod(_remaining, 3600.0) / 60.0)
	var s := int(fmod(_remaining, 60.0))
	_text(FONT_BOLD, "STAGE 2   %02d:%02d:%02d" % [h, m, s], Vector2(r.position.x + 28, y + 140), 44, RED)


func _text(font: Font, t: String, pos: Vector2, sz: int, c: Color) -> void:
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)


func countdown_remaining() -> float:
	return _remaining
