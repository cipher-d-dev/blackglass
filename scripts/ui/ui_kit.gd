class_name UIKit
extends RefCounted
## Shared look for menus: one Theme (Chakra Petch, dark glass panels, cyan
## focus) plus helpers to build buttons, toggles and sliders in code.
## Touch-friendly: big hit targets, keyboard/gamepad focus works too.

const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_SEMI := preload("res://assets/fonts/chakra_petch/ChakraPetch-SemiBold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const CYAN := Color(0.45, 0.9, 1.0)
const RED := Color(1.0, 0.36, 0.22)
const INK := Color(0.9, 0.95, 1.0)

static var _theme: Theme


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = FONT_SEMI
	t.default_font_size = 24
	var normal := _box(Color(0.03, 0.045, 0.065, 0.88), Color(CYAN, 0.25), 1)
	var hover := _box(Color(0.05, 0.09, 0.12, 0.95), Color(CYAN, 0.7), 2)
	var pressed := _box(Color(0.1, 0.22, 0.28, 0.95), CYAN, 2)
	var focus := _box(Color(0, 0, 0, 0), CYAN, 2)
	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		t.set_stylebox("pressed", type, pressed)
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, INK)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, CYAN)
		t.set_color("font_focus_color", type, Color.WHITE)
	t.set_color("font_color", "Label", INK)
	var panel := _box(Color(0.015, 0.022, 0.035, 0.94), Color(CYAN, 0.3), 1)
	panel.set_content_margin_all(28)
	t.set_stylebox("panel", "PanelContainer", panel)
	var track := _box(Color(0.1, 0.14, 0.18), Color(0, 0, 0, 0), 0)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill := _box(Color(CYAN, 0.8), Color(0, 0, 0, 0), 0)
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	_theme = t
	return t


static func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(2)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


static func button(text: String, on_press: Callable, min_width: float = 360.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 62)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void: Audio.sfx(&"ui_click"))
	b.pressed.connect(on_press)
	return b


static func title(text: String, size: int = 44, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", FONT_BOLD)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func caption(text: String, size: int = 18, color: Color = Color(0.6, 0.72, 0.82)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", FONT_MED)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l


## A row: label on the left, control on the right.
static func row(label_text: String, control: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 24)
	var l := caption(label_text, 22, INK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	control.custom_minimum_size.x = maxf(control.custom_minimum_size.x, 260.0)
	h.add_child(control)
	return h


static func slider(value: float, on_change: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(260, 40)
	s.focus_mode = Control.FOCUS_ALL
	s.value_changed.connect(on_change)
	return s
