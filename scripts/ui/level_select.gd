extends Control
## Level select: three district cards, each a small painted vista in that
## level's palette, with best time and rank. Locked cards say what opens
## them. BACK returns to the title. (The film is only the game's opening.)

const TITLE_SCENE := "res://scenes/main/boot_screen.tscn"
const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const CYAN := Color(0.45, 0.9, 1.0)
const GOLD := Color(1.0, 0.82, 0.45)
## Card palettes: sky top, horizon, city haze, accent.
const PALETTES := [
	[Color("08234a"), Color("74cfee"), Color("2c6da4"), Color(0.45, 0.9, 1.0)],
	[Color("1f2a52"), Color("ffb070"), Color("7a5878"), Color(1.0, 0.78, 0.55)],
	[Color("0a0614"), Color("c2384a"), Color("4a2140"), Color(1.0, 0.45, 0.4)],
]

var _time: float = 0.0
var _fade: ColorRect
var _cards: Array[Button] = []
var _leaving: bool = false


func _ready() -> void:
	GameSettings.load_settings()
	Audio.music(true)
	Audio.theme(true)
	get_tree().paused = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 56)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 18)
	margin.add_child(root)

	var head := Label.new()
	head.text = "SELECT DISTRICT"
	head.add_theme_font_override(&"font", FONT_BOLD)
	head.add_theme_font_size_override(&"font_size", 44)
	root.add_child(head)
	var sub := Label.new()
	sub.text = "FINISH A DISTRICT TO OPEN THE NEXT"
	sub.add_theme_font_override(&"font", FONT_MED)
	sub.add_theme_font_size_override(&"font_size", 18)
	sub.add_theme_color_override(&"font_color", Color(CYAN, 0.8))
	root.add_child(sub)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(row)
	for i in Progress.LEVELS.size():
		var card := _card(i)
		row.add_child(card)
		_cards.append(card)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	root.add_child(foot)
	foot.add_child(UIKit.button("BACK", func() -> void: _go(TITLE_SCENE), 220))

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.5)
	# Focus the furthest unlocked level.
	var pick := 0
	for i in _cards.size():
		if Progress.unlocked(i):
			pick = i
	_cards[pick].grab_focus()


func _card(i: int) -> Button:
	var info: Dictionary = Progress.LEVELS[i]
	var open := Progress.unlocked(i)
	var b := Button.new()
	b.custom_minimum_size = Vector2(320, 0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.disabled = not open
	b.clip_contents = true
	var art := Control.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_card.bind(art, b, i, open))
	b.add_child(art)
	b.pressed.connect(func() -> void:
		Audio.sfx(&"ui_click")
		Level.play_intro = true
		_go(info.scene))
	b.focus_entered.connect(func() -> void: Audio.sfx(&"ui_click", null, -12.0))
	return b


func _process(delta: float) -> void:
	_time += delta
	for c in _cards:
		(c.get_child(0) as Control).queue_redraw()


func _go(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.35)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(path))


func _draw_card(art: Control, b: Button, i: int, open: bool) -> void:
	var info: Dictionary = Progress.LEVELS[i]
	var pal: Array = PALETTES[i]
	var r := Rect2(Vector2.ZERO, art.size)
	var w := r.size.x
	var h := r.size.y
	var art_h := h * 0.56
	var focus := b.has_focus() or b.is_hovered()
	# Painted vista: sky gradient, horizon glow, two city layers.
	var steps := 12
	for k in steps:
		var t0 := float(k) / steps
		art.draw_rect(Rect2(0, art_h * t0, w, art_h / steps + 1.0), (pal[0] as Color).lerp(pal[1], pow(t0, 1.6)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + i * 13
	for layer in 2:
		var x := -10.0
		var c: Color = (pal[2] as Color).lerp(pal[1], 0.45 if layer == 0 else 0.1)
		while x < w:
			var bw := rng.randf_range(20, 46) * (1.0 + layer * 0.6)
			var bh := rng.randf_range(0.25, 0.55) * art_h * (0.7 + layer * 0.35)
			art.draw_rect(Rect2(x, art_h - bh, bw, bh), c)
			x += bw + rng.randf_range(0, 8)
	# Landmark per district.
	var ink := Color(0.015, 0.02, 0.03)
	match i:
		0:
			art.draw_rect(Rect2(0, art_h - 26, w, 26), ink)
			art.draw_rect(Rect2(w * 0.55, art_h - 70, w * 0.45, 70), ink)
		1:
			var mx := w * 0.62
			art.draw_line(Vector2(mx, art_h), Vector2(mx, art_h * 0.22), ink, 6.0)
			art.draw_line(Vector2(mx - 60, art_h * 0.22), Vector2(w + 10, art_h * 0.22), ink, 5.0)
			art.draw_line(Vector2(w * 0.86, art_h * 0.22), Vector2(w * 0.86, art_h * 0.5), ink, 1.5)
			art.draw_rect(Rect2(w * 0.8, art_h * 0.5, w * 0.12, art_h * 0.08), ink)
			art.draw_rect(Rect2(0, art_h - 34, w, 34), ink)
			for k in 3:
				art.draw_rect(Rect2(10 + k * w * 0.3, art_h - 58, w * 0.28, 26), ink)
		2:
			var cx := w * 0.6
			art.draw_colored_polygon(PackedVector2Array([Vector2(cx - 34, art_h), Vector2(cx + 34, art_h),
				Vector2(cx + 10, art_h * 0.12), Vector2(cx - 10, art_h * 0.12)]), ink)
			art.draw_line(Vector2(cx, art_h * 0.12), Vector2(cx, 0), ink, 3.0)
			var pulse := 0.5 + 0.5 * sin(_time * 3.0)
			art.draw_circle(Vector2(cx, art_h * 0.06), 3.0 + pulse * 3.0, Color(1, 0.3, 0.25, 0.8))
			art.draw_rect(Rect2(0, art_h - 22, w, 22), ink)
	# Info panel.
	art.draw_rect(Rect2(0, art_h, w, h - art_h), Color(0.02, 0.028, 0.04, 0.97))
	var accent: Color = pal[3]
	art.draw_rect(Rect2(0, art_h, w, 3), Color(accent, 0.9 if focus else 0.5))
	var f := FONT_BOLD
	var m := FONT_MED
	art.draw_string(f, Vector2(18, art_h + 58), info.num, HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Color(accent, 0.9))
	art.draw_string(f, Vector2(96, art_h + 40), info.title, HORIZONTAL_ALIGNMENT_LEFT, w - 110, 26, Color(0.95, 0.98, 1.0))
	art.draw_string(m, Vector2(96, art_h + 64), info.place, HORIZONTAL_ALIGNMENT_LEFT, w - 110, 14, Color(0.6, 0.72, 0.82))
	if open:
		var best := Progress.best_time(info.id)
		var rank := Progress.best_rank(info.id)
		var y := art_h + 112
		art.draw_string(m, Vector2(18, y), "BEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.72, 0.82))
		art.draw_string(f, Vector2(70, y), RunHUD._fmt(best) if best >= 0.0 else "--:--.--", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.95, 0.98, 1.0))
		if rank != "":
			var rc := Vector2(w - 44, y - 10)
			art.draw_arc(rc, 24, 0, TAU, 40, Color(GOLD, 0.8), 2.0)
			art.draw_string(f, rc + Vector2(-13, 12), rank, HORIZONTAL_ALIGNMENT_CENTER, 26, 32, GOLD)
		var play := "PLAY" if not Progress.completed(info.id) else "REPLAY"
		art.draw_string(f, Vector2(18, h - 20), play + "  ▸", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(accent, 1.0 if focus else 0.7))
		if focus:
			art.draw_rect(r.grow(-2), Color(accent, 0.85), false, 3.0)
	else:
		# Locked: wash the whole card, padlock, requirement.
		art.draw_rect(r, Color(0, 0, 0, 0.62))
		var c := Vector2(w * 0.5, art_h * 0.5)
		art.draw_arc(c + Vector2(0, -16), 16, PI, TAU, 16, Color(0.75, 0.82, 0.9), 4.0)
		art.draw_rect(Rect2(c + Vector2(-22, -16), Vector2(44, 36)), Color(0.75, 0.82, 0.9))
		art.draw_circle(c + Vector2(0, 0), 4.0, Color(0.05, 0.06, 0.08))
		var need: String = "FINISH %s TO UNLOCK" % Progress.LEVELS[i - 1].num
		art.draw_string(m, Vector2(18, h - 22), need, HORIZONTAL_ALIGNMENT_LEFT, w - 36, 16, Color(0.75, 0.82, 0.9))
