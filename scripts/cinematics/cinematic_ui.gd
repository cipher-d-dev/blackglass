class_name CinematicUI
extends CanvasLayer
## Screen-space layer for story sequences: letterbox bars, captions, a
## typewriter dialogue box, full-screen fades and "hold to skip".
## Every helper is awaitable and returns immediately once skipping starts,
## so a sequence written as a list of awaits skips cleanly to its end.

signal skip_requested

const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const FONT_SEMI := preload("res://assets/fonts/chakra_petch/ChakraPetch-SemiBold.ttf")
const BAR_HEIGHT := 86.0
const SKIP_HOLD := 0.8

## Set true by tests/recordings: dialogue advances on its own.
@export var auto_advance: bool = true
@export var allow_skip: bool = true

var skipping: bool = false

var _top_bar: ColorRect
var _bottom_bar: ColorRect
var _fade: ColorRect
var _caption: Label
var _sub_caption: Label
var _subtitle: Label
var _speaker: Label
var _line: Label
var _skip_label: Label
var _hold: float = 0.0
var _advance: bool = false


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_top_bar = _rect(Color(0, 0, 0, 1))
	_bottom_bar = _rect(Color(0, 0, 0, 1))
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_bottom = 0.0
	_bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_bar.offset_top = 0.0

	_caption = _label(FONT_BOLD, 54, Color(0.94, 0.97, 1.0))
	_caption.set_anchors_preset(Control.PRESET_CENTER)
	_caption.offset_left = -600.0
	_caption.offset_right = 600.0
	_caption.offset_top = -70.0
	_caption.offset_bottom = 0.0
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_sub_caption = _label(FONT_MED, 20, Color(0.6, 0.85, 1.0))
	_sub_caption.set_anchors_preset(Control.PRESET_CENTER)
	_sub_caption.offset_left = -600.0
	_sub_caption.offset_right = 600.0
	_sub_caption.offset_top = 6.0
	_sub_caption.offset_bottom = 40.0
	_sub_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Film subtitle: a plain centered line in the lower third (no dialogue box),
	# used by the opening film for system text and the engineer's short lines.
	_subtitle = _label(FONT_MED, 26, Color(0.92, 0.95, 1.0))
	_subtitle.set_anchors_preset(Control.PRESET_CENTER)
	_subtitle.offset_left = -560.0
	_subtitle.offset_right = 560.0
	_subtitle.offset_top = 150.0
	_subtitle.offset_bottom = 230.0
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_speaker = _label(FONT_BOLD, 18, Color(0.45, 0.9, 1.0))
	_speaker.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_speaker.offset_left = 120.0
	_speaker.offset_right = 700.0
	_speaker.offset_top = -BAR_HEIGHT + 6.0
	_speaker.offset_bottom = -BAR_HEIGHT + 30.0
	_line = _label(FONT_SEMI, 24, Color(0.93, 0.96, 1.0))
	_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_line.offset_left = 120.0
	_line.offset_right = -120.0
	_line.offset_top = -BAR_HEIGHT + 30.0
	_line.offset_bottom = -6.0
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_skip_label = _label(FONT_MED, 14, Color(0.6, 0.68, 0.75, 0.0))
	_skip_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_label.offset_left = -320.0
	_skip_label.offset_right = -24.0
	_skip_label.offset_top = 18.0
	_skip_label.offset_bottom = 40.0
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_label.text = "HOLD TO SKIP"

	_fade = _rect(Color(0.01, 0.012, 0.02, 0.0))
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_skip_label.visible = allow_skip
	clear_text()
	_layout()


## Bars and fade are sized from the viewport directly every frame, so they
## never depend on anchor resolution (which failed when created mid-scene).
var _bar_h: float = 0.0

func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	_top_bar.position = Vector2(0, 0)
	_top_bar.size = Vector2(vs.x, _bar_h)
	_bottom_bar.position = Vector2(0, vs.y - _bar_h)
	_bottom_bar.size = Vector2(vs.x, _bar_h)
	_fade.position = Vector2.ZERO
	_fade.size = vs


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _label(font: Font, size: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", c)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


# --------------------------------------------------------------------------
# Input: tap / any key advances dialogue; holding skips the sequence.
# --------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		_advance = true


func _process(delta: float) -> void:
	_layout()
	if not allow_skip or skipping:
		return
	var held := Input.is_anything_pressed() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_hold = _hold + delta if held else 0.0
	var c := _skip_label.get_theme_color(&"font_color")
	c.a = clampf(_hold / SKIP_HOLD, 0.25, 1.0) if held else move_toward(c.a, 0.45, delta)
	_skip_label.add_theme_color_override(&"font_color", c)
	if _hold >= SKIP_HOLD:
		skip()


func skip() -> void:
	if skipping:
		return
	skipping = true
	skip_requested.emit()


# --------------------------------------------------------------------------
# Awaitable helpers
# --------------------------------------------------------------------------

func wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not skipping:
		await get_tree().process_frame
		t += get_process_delta_time()


func letterbox(on: bool, time: float = 0.6) -> void:
	var h := BAR_HEIGHT if on else 0.0
	if skipping:
		time = 0.0
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_bar_h", h, maxf(time, 0.01))
	await tw.finished


func fade(to_alpha: float, time: float = 0.6) -> void:
	if skipping and to_alpha < 1.0:
		time = 0.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", to_alpha, maxf(time, 0.01))
	await tw.finished


func flash(time: float = 0.35) -> void:
	if skipping:
		return
	_fade.color = Color(1, 0.95, 0.85, 0.9)
	var tw := create_tween()
	tw.tween_property(_fade, "color", Color(0.01, 0.012, 0.02, 0.0), time)
	await tw.finished


func caption(title: String, sub: String = "", hold: float = 2.4, color: Color = Color(0.94, 0.97, 1.0)) -> void:
	_caption.text = title
	_sub_caption.text = sub
	_caption.add_theme_color_override(&"font_color", color)
	# Dark outline: captions stay legible over bright screens and signs.
	for l in [_caption, _sub_caption]:
		l.add_theme_color_override(&"font_outline_color", Color(0.0, 0.01, 0.03, 0.85))
		l.add_theme_constant_override(&"outline_size", 10)
	_caption.modulate.a = 0.0
	_sub_caption.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_caption, "modulate:a", 1.0, 0.5)
	tw.tween_property(_sub_caption, "modulate:a", 1.0, 0.8)
	await wait(hold)
	var out := create_tween().set_parallel(true)
	out.tween_property(_caption, "modulate:a", 0.0, 0.4)
	out.tween_property(_sub_caption, "modulate:a", 0.0, 0.4)
	await wait(0.4)


## Typewriter line. Tap once to finish the line, tap again (or wait) to continue.
func say(speaker: String, text: String, color: Color = Color(0.45, 0.9, 1.0)) -> void:
	if skipping:
		return
	_speaker.text = speaker
	_speaker.add_theme_color_override(&"font_color", color)
	_line.text = text
	_line.visible_ratio = 0.0
	_advance = false
	var chars := float(text.length())
	var t := 0.0
	while _line.visible_ratio < 1.0 and not skipping:
		await get_tree().process_frame
		t += get_process_delta_time()
		_line.visible_ratio = clampf(t / (chars * 0.032), 0.0, 1.0)
		if _advance:
			_line.visible_ratio = 1.0
	_advance = false
	var read := 1.1 + chars * 0.035
	var r := 0.0
	while not skipping:
		await get_tree().process_frame
		r += get_process_delta_time()
		if _advance or (auto_advance and r >= read):
			break
	_advance = false


## A plain subtitle line (no box, no "tap to continue"): fades in, auto-holds,
## fades out. Skipping-aware, so the opening film skips cleanly.
func subtitle(text: String, hold: float = 2.4, color: Color = Color(0.92, 0.95, 1.0)) -> void:
	if skipping:
		return
	_subtitle.text = text
	_subtitle.add_theme_color_override(&"font_color", color)
	_subtitle.modulate.a = 0.0
	var tin := create_tween()
	tin.tween_property(_subtitle, "modulate:a", 1.0, 0.4)
	await wait(hold)
	var tout := create_tween()
	tout.tween_property(_subtitle, "modulate:a", 0.0, 0.4)
	await wait(0.4)


func clear_text() -> void:
	_caption.text = ""
	_sub_caption.text = ""
	_subtitle.text = ""
	_speaker.text = ""
	_line.text = ""
