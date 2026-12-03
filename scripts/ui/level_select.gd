extends Control
## Level select, three districts per page: each card shows a real snapshot
## of the level (tools/ui/render_level_previews.gd), its best time and rank.
## Locked cards say what opens them; spare slots on the last page tease
## what comes after the Core.
## Page with the arrows, a swipe, or left/right past the edge cards.
## BACK returns to the title. (The film is only the game's opening.)

const TITLE_SCENE := "res://scenes/main/boot_screen.tscn"
const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const CYAN := Color(0.45, 0.9, 1.0)
const GOLD := Color(1.0, 0.82, 0.45)
const PER_PAGE := 3
## Accent per level (matches each district's palette).
const ACCENTS := [
	Color(0.45, 0.9, 1.0), Color(1.0, 0.78, 0.55), Color(1.0, 0.45, 0.4),
	Color(0.55, 1.0, 0.9), Color(1.0, 0.6, 0.3), Color(0.72, 0.66, 1.0),
	Color(0.92, 0.94, 1.0), Color(1.0, 0.55, 0.62), Color(1.0, 0.76, 0.56), Color(1.0, 0.36, 0.3),
]
## Spare slots after the last district: the story is to be continued.
const SOON := ["11", "12"]

var _time: float = 0.0
var _fade: ColorRect
var _row: HBoxContainer
var _cards: Array[Button] = []
var _page: int = 0
var _pages: int = 1
var _page_label: Label
var _prev: Button
var _next: Button
var _leaving: bool = false
var _swipe_from: Vector2 = Vector2(NAN, NAN)
var _tex: Dictionary = {}


func _ready() -> void:
	GameSettings.load_settings()
	Audio.music(true)
	Audio.theme(true)
	get_tree().paused = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()
	_pages = ceili(float(Progress.LEVELS.size()) / PER_PAGE)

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

	_row = HBoxContainer.new()
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_row.add_theme_constant_override("separation", 22)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_row)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	root.add_child(foot)
	foot.add_child(UIKit.button("BACK", func() -> void: _go(TITLE_SCENE), 220))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	_prev = UIKit.button("◀", func() -> void: _show_page(_page - 1, true), 90)
	foot.add_child(_prev)
	_page_label = Label.new()
	_page_label.add_theme_font_override(&"font", FONT_BOLD)
	_page_label.add_theme_font_size_override(&"font_size", 22)
	_page_label.custom_minimum_size = Vector2(90, 0)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(_page_label)
	_next = UIKit.button("▶", func() -> void: _show_page(_page + 1, true), 90)
	foot.add_child(_next)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.5)
	# Open on the page of the furthest unlocked level, focused on it.
	var pick := 0
	for i in Progress.LEVELS.size():
		if Progress.unlocked(i):
			pick = i
	_show_page(pick / PER_PAGE, false)
	_cards[pick % PER_PAGE].grab_focus()


func _preview(id: String) -> Texture2D:
	if not _tex.has(id):
		var path := "res://assets/ui/levels/%s.png" % id
		_tex[id] = load(path) if ResourceLoader.exists(path) else null
	return _tex[id]


func _show_page(p: int, animate: bool) -> void:
	p = clampi(p, 0, _pages - 1)
	if p == _page and not _cards.is_empty():
		return
	var dir := signf(float(p - _page))
	_page = p
	for c in _cards:
		c.queue_free()
	_cards.clear()
	for k in PER_PAGE:
		var i := _page * PER_PAGE + k
		var card := _card(i)
		_row.add_child(card)
		_cards.append(card)
	# Edge cards page on left / right.
	_cards[0].focus_neighbor_left = _cards[0].get_path_to(_cards[0])
	_cards[-1].focus_neighbor_right = _cards[-1].get_path_to(_cards[-1])
	_page_label.text = "%d / %d" % [_page + 1, _pages]
	_prev.disabled = _page == 0
	_next.disabled = _page == _pages - 1
	if animate:
		Audio.sfx(&"ui_click")
		_row.modulate.a = 0.0
		_row.position.x += 60.0 * dir
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_row, "modulate:a", 1.0, 0.25)
		tw.tween_property(_row, "position:x", _row.position.x - 60.0 * dir, 0.25)
		_cards[0 if dir > 0 else PER_PAGE - 1].grab_focus.call_deferred()


func _card(i: int) -> Button:
	var real := i < Progress.LEVELS.size()
	var open := real and Progress.unlocked(i)
	var b := Button.new()
	b.custom_minimum_size = Vector2(320, 0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = true
	var art := Control.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_card.bind(art, b, i, open))
	b.add_child(art)
	if open:
		var info: Dictionary = Progress.LEVELS[i]
		b.pressed.connect(func() -> void:
			Audio.sfx(&"ui_click")
			Level.play_intro = true
			_go(info.scene))
	else:
		b.pressed.connect(func() -> void: Audio.sfx(&"ui_back"))
	b.focus_entered.connect(func() -> void: Audio.sfx(&"ui_click", null, -12.0))
	return b


func _unhandled_input(event: InputEvent) -> void:
	# Left / right past the edge cards turns the page.
	var f := get_viewport().gui_get_focus_owner()
	if event.is_action_pressed(&"ui_right") and not _cards.is_empty() and f == _cards[-1] and _page < _pages - 1:
		_show_page(_page + 1, true)
		accept_event()
	elif event.is_action_pressed(&"ui_left") and not _cards.is_empty() and f == _cards[0] and _page > 0:
		_show_page(_page - 1, true)
		accept_event()


func _input(event: InputEvent) -> void:
	# Swipe to turn the page.
	var press := event as InputEventScreenTouch
	if press != null:
		if press.pressed:
			_swipe_from = press.position
		elif not is_nan(_swipe_from.x):
			var d := press.position - _swipe_from
			_swipe_from = Vector2(NAN, NAN)
			if absf(d.x) > 120.0 and absf(d.x) > absf(d.y) * 1.5:
				_show_page(_page + (1 if d.x < 0.0 else -1), true)
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	for c in _cards:
		if is_instance_valid(c):
			(c.get_child(0) as Control).queue_redraw()


func _go(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.35)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(path))


func _draw_card(art: Control, b: Button, i: int, open: bool) -> void:
	var r := Rect2(Vector2.ZERO, art.size)
	var w := r.size.x
	var h := r.size.y
	var art_h := h * 0.58
	var focus := b.has_focus() or b.is_hovered()
	var real := i < Progress.LEVELS.size()
	var accent: Color = ACCENTS[i % ACCENTS.size()] if real else Color(0.6, 0.68, 0.78)
	var shot := Rect2(0, 0, w, art_h)
	if real:
		var info: Dictionary = Progress.LEVELS[i]
		var tex := _preview(info.id)
		if tex != null:
			# Cover-crop the 16:9 snapshot into the card's art area, with a
			# slow drift so the card feels alive.
			var ts := Vector2(tex.get_size())
			var s := maxf(w / ts.x, art_h / ts.y) * (1.06 if focus else 1.02)
			var src_size := Vector2(w, art_h) / s
			var drift := (sin(_time * 0.3 + float(i)) * 0.5 + 0.5) * maxf(ts.x - src_size.x, 0.0)
			var src := Rect2(Vector2(drift, (ts.y - src_size.y) * 0.5), src_size)
			var tint := Color.WHITE if open else Color(0.45, 0.47, 0.5)
			art.draw_texture_rect_region(tex, shot, src, tint)
		# Fade the bottom of the shot into the info panel.
		for k in 8:
			var y := art_h - 40.0 + k * 5.0
			art.draw_rect(Rect2(0, y, w, 5.0), Color(0.02, 0.028, 0.04, float(k + 1) / 9.0))
	else:
		# Coming soon: static and scan lines over a dark frame.
		art.draw_rect(shot, Color(0.03, 0.04, 0.055))
		var rng := RandomNumberGenerator.new()
		rng.seed = int(_time * 12.0) + i * 7
		for k in 60:
			art.draw_rect(Rect2(rng.randf() * w, rng.randf() * art_h, rng.randf_range(6, 40), 1.5), Color(1, 1, 1, rng.randf() * 0.06))
		var cy := art_h * 0.5
		art.draw_string(FONT_BOLD, Vector2(0, cy + 10), "COMING SOON", HORIZONTAL_ALIGNMENT_CENTER, w, 28, Color(0.75, 0.82, 0.9, 0.8))
	# Info panel.
	art.draw_rect(Rect2(0, art_h, w, h - art_h), Color(0.02, 0.028, 0.04, 0.97))
	art.draw_rect(Rect2(0, art_h, w, 3), Color(accent, 0.9 if focus else 0.5))
	var num: String = Progress.LEVELS[i].num if real else SOON[mini(i - Progress.LEVELS.size(), SOON.size() - 1)]
	var title: String = Progress.LEVELS[i].title if real else "TO BE CONTINUED"
	var place: String = Progress.LEVELS[i].place if real else "AFTER THE CORE"
	art.draw_string(FONT_BOLD, Vector2(18, art_h + 58), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Color(accent, 0.9 if real else 0.4))
	art.draw_string(FONT_BOLD, Vector2(96, art_h + 40), title, HORIZONTAL_ALIGNMENT_LEFT, w - 110, 26, Color(0.95, 0.98, 1.0, 1.0 if real else 0.5))
	art.draw_string(FONT_MED, Vector2(96, art_h + 64), place, HORIZONTAL_ALIGNMENT_LEFT, w - 110, 14, Color(0.6, 0.72, 0.82))
	if open:
		var id: String = Progress.LEVELS[i].id
		var best := Progress.best_time(id)
		var rank := Progress.best_rank(id)
		var y := art_h + 108
		art.draw_string(FONT_MED, Vector2(18, y), "BEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.72, 0.82))
		art.draw_string(FONT_BOLD, Vector2(70, y), RunHUD._fmt(best) if best >= 0.0 else "--:--.--", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.95, 0.98, 1.0))
		if rank != "":
			var rc := Vector2(w - 44, y - 10)
			art.draw_arc(rc, 24, 0, TAU, 40, Color(GOLD, 0.8), 2.0)
			art.draw_string(FONT_BOLD, rc + Vector2(-13, 12), rank, HORIZONTAL_ALIGNMENT_CENTER, 26, 32, GOLD)
		var play := "PLAY" if not Progress.completed(id) else "REPLAY"
		art.draw_string(FONT_BOLD, Vector2(18, h - 20), play + "  ▸", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(accent, 1.0 if focus else 0.7))
	elif real:
		# Locked: padlock over the snapshot, requirement below.
		art.draw_rect(shot, Color(0, 0, 0, 0.35))
		var c := Vector2(w * 0.5, art_h * 0.45)
		art.draw_circle(c + Vector2(0, -4), 40, Color(0, 0, 0, 0.45))
		art.draw_arc(c + Vector2(0, -16), 16, PI, TAU, 16, Color(0.85, 0.9, 0.95), 4.0)
		art.draw_rect(Rect2(c + Vector2(-22, -16), Vector2(44, 36)), Color(0.85, 0.9, 0.95))
		art.draw_circle(c, 4.0, Color(0.05, 0.06, 0.08))
		var need: String = "FINISH %s TO UNLOCK" % Progress.LEVELS[i - 1].num
		art.draw_string(FONT_MED, Vector2(18, h - 22), need, HORIZONTAL_ALIGNMENT_LEFT, w - 36, 16, Color(0.75, 0.82, 0.9))
	else:
		art.draw_string(FONT_MED, Vector2(18, h - 22), "MORE DISTRICTS ON THE WAY", HORIZONTAL_ALIGNMENT_LEFT, w - 36, 16, Color(0.6, 0.68, 0.78))
	if focus:
		art.draw_rect(r.grow(-2), Color(accent, 0.85), false, 3.0)
