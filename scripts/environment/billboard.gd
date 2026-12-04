@tool
class_name Billboard
extends Node2D
## A city screen on a frame. Lockdown screens (red) carry SENTINEL notices;
## festival screens (teal/gold) are the leftover celebration. Text glitches
## and flickers. Decorative: no collision. Origin = bottom-centre of the post.

const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")

@export var lines: PackedStringArray = ["BLACKOUT PROTOCOL", "REMAIN INDOORS"]:
	set(v): lines = v; queue_redraw()
@export var panel_size: Vector2 = Vector2(260, 90):
	set(v): panel_size = v; queue_redraw()
@export var post_height: float = 60.0:
	set(v): post_height = v; queue_redraw()
@export_enum("lockdown", "festival", "dead") var mode: int = 0:
	set(v): mode = v; queue_redraw()
@export var font_size: int = 22:
	set(v): font_size = v; queue_redraw()
@export var seed_value: int = 1
## Draws a person silhouette on the left of the panel (wanted notices).
@export var show_silhouette: bool = false:
	set(v): show_silhouette = v; queue_redraw()

var _time: float = 0.0
var _clock: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	if _clock >= 1.0 / 15.0 and (Engine.is_editor_hint() or OnScreen.check(self, 500.0)):
		_clock = 0.0
		queue_redraw()


func _draw() -> void:
	var frame := Color(0.03, 0.035, 0.045)
	var top := -post_height - panel_size.y
	var panel := Rect2(-panel_size.x * 0.5, top, panel_size.x, panel_size.y)
	# Posts and frame.
	for px in [-panel_size.x * 0.3, panel_size.x * 0.3]:
		Draw2D.rect(self, Rect2(px - 3, -post_height, 6, post_height), frame)
	Draw2D.rect(self, panel.grow(5.0), frame)

	var ink: Color
	var bg: Color
	match mode:
		0:
			ink = Color(1.0, 0.36, 0.22)
			bg = Color(0.18, 0.03, 0.03)
		1:
			ink = Color(0.98, 0.78, 0.4)
			bg = Color(0.03, 0.13, 0.15)
		_:
			ink = Color(0.2, 0.22, 0.25)
			bg = Color(0.02, 0.025, 0.03)
	# Flicker + occasional glitch blackout.
	var phase := _time + float(seed_value) * 1.7
	var flick := 0.88 + 0.12 * sin(phase * 13.0) * sin(phase * 3.1)
	var glitch := fmod(phase, 5.3) < 0.09 or fmod(phase * 1.3, 7.7) < 0.05
	if mode == 2:
		flick = 1.0
		glitch = false
	Draw2D.rect(self, panel, Color(bg, 1.0) if not glitch else Color(0.01, 0.01, 0.015))
	if not glitch and mode != 2:
		# Glow spill onto the surroundings.
		Draw2D.rect(self, panel.grow(18.0), Color(ink, 0.035 * flick))
		Draw2D.rect(self, panel.grow(8.0), Color(ink, 0.05 * flick))
		# Scanlines.
		var y := panel.position.y + 2.0
		while y < panel.end.y:
			Draw2D.line(self, Vector2(panel.position.x, y), Vector2(panel.end.x, y), Color(0, 0, 0, 0.18), 1.0)
			y += 4.0
	var text_shift := 0.0
	if show_silhouette and not glitch and mode != 2:
		var sc := Vector2(panel.position.x + panel.size.y * 0.5 + 6.0, panel.get_center().y + 6.0)
		var hh := panel.size.y * 0.32
		Draw2D.circle(self, sc + Vector2(0, -hh * 0.9), hh * 0.38, Color(ink, flick * 0.9))
		Draw2D.colored_polygon(self, PackedVector2Array([
			sc + Vector2(-hh * 0.75, hh), sc + Vector2(-hh * 0.45, -hh * 0.35),
			sc + Vector2(hh * 0.45, -hh * 0.35), sc + Vector2(hh * 0.75, hh)]), Color(ink, flick * 0.9))
		text_shift = panel.size.y * 0.45
	# Text, centred line by line.
	var n := lines.size()
	if n == 0:
		return
	# Shrink the font until every line fits in the space beside the icon.
	var avail := panel.size.x - 16.0 - text_shift * 2.0
	var fs := font_size
	for i in n:
		while fs > 8 and FONT.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > avail:
			fs -= 1
	var line_h := float(fs) * 1.15
	var start_y := panel.get_center().y - line_h * float(n) * 0.5 + float(fs) * 0.85
	for i in n:
		var text := lines[i]
		var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := Vector2(panel.get_center().x - w * 0.5 + text_shift, start_y + line_h * float(i))
		var c := Color(ink, flick if not glitch else 0.0)
		if glitch:
			continue
		# Slight horizontal tear on one line now and then.
		if fmod(phase * 2.0 + float(i), 3.7) < 0.12:
			pos.x += 6.0
		draw_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
