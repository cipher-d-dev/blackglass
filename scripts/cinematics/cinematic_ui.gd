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
const FONT_TYPE := preload("res://assets/fonts/courier_prime/CourierPrime-Regular.woff2")
const FONT_TYPE_BOLD := preload("res://assets/fonts/courier_prime/CourierPrime-Bold.woff2")
const BAR_HEIGHT := 86.0
const SKIP_HOLD := 0.8

## Set true by tests/recordings: dialogue advances on its own.
@export var auto_advance: bool = true
@export var allow_skip: bool = true
## Show the ad-style SKIP button (bottom right) as well as hold-to-skip.
@export var skip_button: bool = false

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
var _skip_btn: SkipButton
var _dlg: DialogueBox
var _dlg_id: int = 0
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
	if allow_skip and skip_button:
		_skip_btn = SkipButton.new()
		_skip_btn.pressed_skip.connect(skip)
		add_child(_skip_btn)
	_dlg = DialogueBox.new()
	add_child(_dlg)
	move_child(_dlg, _fade.get_index())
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
	if _skip_btn != null:
		_skip_btn.dismiss()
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


## Film dialogue: the speaker's name on its own plate, the line typed out
## underneath in a typewriter face with a key tick per letter, held, then
## faded. With an empty speaker it is a device / system readout ("> ...").
## Skipping-aware.
func dialogue(speaker: String, text: String, hold: float = 1.8, color: Color = Color(1.0, 0.78, 0.5)) -> void:
	if skipping:
		return
	_dlg_id += 1
	var my_id := _dlg_id
	_dlg.speaker = speaker
	_dlg.text = text
	_dlg.color = color
	_dlg.shown = 0
	_dlg.alpha = 0.0
	create_tween().tween_property(_dlg, "alpha", 1.0, 0.18)
	var t := 0.0
	var per := 0.034 if speaker != "" else 0.022
	while _dlg.shown < text.length() and not skipping and my_id == _dlg_id:
		await get_tree().process_frame
		t += get_process_delta_time()
		var n := mini(int(t / per), text.length())
		if n > _dlg.shown:
			# One tick per new letter (not every frame or space).
			if text[n - 1] != " " and n % 2 == 0:
				Audio.sfx(&"type_tick", null, -9.0, 0.12)
			_dlg.shown = n
		if _dlg.shown > 0 and text[_dlg.shown - 1] in [".", ",", "!", "?"]:
			t -= get_process_delta_time() * 0.6  # A beat at punctuation.
	if my_id != _dlg_id:
		return  # A newer line took the box.
	_dlg.shown = text.length()
	await wait(hold)
	if my_id != _dlg_id:
		return
	var out := create_tween()
	out.tween_property(_dlg, "alpha", 0.0, 0.3)
	await wait(0.3)


func clear_text() -> void:
	_caption.text = ""
	_sub_caption.text = ""
	_subtitle.text = ""
	_speaker.text = ""
	_line.text = ""
	if _dlg != null:
		_dlg.alpha = 0.0


## Like the skip button on a video ad: a small glass tab in the bottom-right
## corner. It slides in after a moment, counts down while a bar fills, then
## reads SKIP with a fast-forward glyph and skips on tap.
class SkipButton extends Control:
	signal pressed_skip
	const DELAY := 1.5
	const COUNT := 3.0
	const SIZE := Vector2(156, 46)
	const CYAN := Color(0.5, 0.92, 1.0)
	var _t: float = 0.0
	var _in: float = 0.0
	var _press: float = 0.0
	var _gone: bool = false
	var _box: StyleBoxFlat

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		size = SIZE
		_box = StyleBoxFlat.new()
		_box.set_corner_radius_all(8)
		_box.anti_aliasing = true

	func ready_to_skip() -> bool:
		return _t >= DELAY + COUNT and not _gone

	func dismiss() -> void:
		_gone = true

	func _process(delta: float) -> void:
		_t += delta
		var target := 0.0 if (_gone or _t < DELAY) else 1.0
		_in = move_toward(_in, target, delta * 3.0)
		_press = move_toward(_press, 0.0, delta * 4.0)
		var vs := get_viewport().get_visible_rect().size
		position = Vector2(vs.x - SIZE.x - 22.0 + (1.0 - ease(_in, 0.4)) * 60.0, vs.y - SIZE.y - 20.0)
		modulate.a = _in
		mouse_filter = Control.MOUSE_FILTER_STOP if _in > 0.5 else Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed)
		if tap:
			accept_event()
			if ready_to_skip():
				_press = 1.0
				pressed_skip.emit()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, SIZE)
		var ready := ready_to_skip()
		_box.bg_color = Color(0.02, 0.04, 0.06, 0.78).lerp(Color(0.1, 0.24, 0.3, 0.9), _press)
		_box.border_color = Color(CYAN, 0.8 if ready else 0.3)
		_box.set_border_width_all(2 if ready else 1)
		_box.draw(get_canvas_item(), r)
		# Gloss on the top half.
		draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, r.size.y * 0.4)), Color(0.7, 0.95, 1.0, 0.06))
		var font := CinematicUI.FONT_SEMI
		if not ready:
			var left := ceili(DELAY + COUNT - _t)
			var k := clampf((_t - DELAY) / COUNT, 0.0, 1.0)
			draw_rect(Rect2(Vector2(8, SIZE.y - 7), Vector2((SIZE.x - 16) * k, 2)), Color(CYAN, 0.7))
			draw_string(font, Vector2(0, 29), "SKIP IN %d" % left, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 17, Color(0.75, 0.85, 0.9, 0.75))
			return
		draw_string(font, Vector2(24, 30), "SKIP", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.94, 0.99, 1.0))
		# Fast-forward glyph: two triangles and a bar.
		var g := Vector2(SIZE.x - 58, SIZE.y * 0.5)
		for i in 2:
			var o := g + Vector2(i * 13, 0)
			draw_colored_polygon(PackedVector2Array([o + Vector2(0, -9), o + Vector2(13, 0), o + Vector2(0, 9)]), CYAN)
		draw_rect(Rect2(g + Vector2(28, -9), Vector2(3, 18)), CYAN)


## The dialogue line in the bottom letterbox bar: a filled name plate
## (IRIS) over the typed line, a blinking block cursor while it types.
class DialogueBox extends Control:
	var speaker: String = ""
	var text: String = ""
	var color: Color = Color(1.0, 0.78, 0.5)
	var shown: int = 0
	var alpha: float = 0.0
	var _time: float = 0.0
	var _drawn: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _process(delta: float) -> void:
		_time += delta
		# Keep redrawing until a final frame at zero, so no ghost is left.
		if alpha > 0.0 or _drawn > 0.0:
			queue_redraw()

	func _draw() -> void:
		_drawn = alpha
		if alpha <= 0.01 or text.is_empty():
			_drawn = 0.0
			return
		var vs := get_viewport().get_visible_rect().size
		var x := 120.0
		var top := vs.y - CinematicUI.BAR_HEIGHT
		var y := top + 62.0
		var fs := 26
		if speaker != "":
			# Name plate: solid colour, dark letters, a rule running off it.
			var bold := CinematicUI.FONT_BOLD
			var nw := bold.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			var plate := Rect2(x, top + 8.0, nw + 24.0, 25.0)
			draw_rect(plate, Color(color, 0.95 * alpha))
			draw_string(bold, Vector2(plate.position.x + 12.0, plate.position.y + 19.0), speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.03, 0.03, 0.05, alpha))
			draw_line(Vector2(plate.end.x + 8.0, plate.get_center().y), Vector2(plate.end.x + 120.0, plate.get_center().y), Color(color, 0.35 * alpha), 1.0)
		else:
			y = top + 50.0
		var font := CinematicUI.FONT_TYPE if speaker != "" else CinematicUI.FONT_TYPE_BOLD
		var ink := Color(0.95, 0.96, 0.98, alpha) if speaker != "" else Color(0.55, 0.93, 1.0, alpha)
		var s := text.substr(0, shown)
		draw_string(font, Vector2(x, y) + Vector2(0, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.6 * alpha))
		draw_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		# Block cursor: solid while typing, blinking once done.
		var typing := shown < text.length()
		if typing or fmod(_time, 0.9) < 0.5:
			var cx := x + font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 3.0
			draw_rect(Rect2(cx, y - fs * 0.78, fs * 0.5, fs * 0.95), Color(ink, 0.85 * alpha))
