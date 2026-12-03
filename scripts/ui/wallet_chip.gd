class_name WalletChip
extends Control
## The DATA wallet: a glass diamond and the balance. Counts up or down to
## the new value with a pop and a floating "+n" / "-n" whenever it changes.
## Used by the run HUD, the store and the results screen.

const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const CYAN := Color(0.45, 0.92, 1.0)

@export var font_size: int = 22
@export var show_label: bool = true

var _shown: float = 0.0
var _target: int = 0
var _pop: float = 0.0
var _delta_text: String = ""
var _delta_t: float = -1.0
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target = Store.balance()
	_shown = _target
	custom_minimum_size = Vector2(font_size * 6.0, font_size * 1.6)


## Re-read the wallet (after earning or spending).
func refresh() -> void:
	var b := Store.balance()
	if b == _target:
		return
	_delta_text = ("+%d" if b > _target else "-%d") % absi(b - _target)
	_delta_t = 0.0
	_pop = 1.0
	_target = b


func _process(delta: float) -> void:
	_time += delta
	_shown = move_toward(_shown, float(_target), maxf(8.0, absf(float(_target) - _shown) * 6.0) * delta)
	_pop = maxf(_pop - delta * 3.0, 0.0)
	if _delta_t >= 0.0:
		_delta_t += delta
		if _delta_t > 1.1:
			_delta_t = -1.0
	queue_redraw()


func _draw() -> void:
	var fs := float(font_size)
	var s := 1.0 + 0.18 * _pop
	var c := Vector2(fs * 0.55, fs * 0.8)
	SkillCard.draw_diamond(self, c, fs * 0.32 * s, Color(CYAN, 1.0))
	draw_circle(c, fs * 0.6 * _pop, Color(CYAN, 0.25 * _pop))
	var txt := str(int(round(_shown)))
	draw_string(FONT, Vector2(fs * 1.2, fs * 1.15), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * s), Color(1, 1, 1).lerp(CYAN, _pop))
	if show_label:
		var w := FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(FONT_MED, Vector2(fs * 1.2 + w + 8.0, fs * 1.1), "DATA", HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * 0.55), Color(CYAN, 0.75))
	if _delta_t >= 0.0:
		var a := clampf(1.0 - (_delta_t - 0.6) / 0.5, 0.0, 1.0)
		var up := _delta_t * 26.0
		var col := CYAN if _delta_text.begins_with("+") else Color(1.0, 0.82, 0.4)
		draw_string(FONT, Vector2(fs * 1.2, -2.0 - up), _delta_text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * 0.8), Color(col, a))
