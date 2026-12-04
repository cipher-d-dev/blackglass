class_name ResultsScreen
extends Control
## End-of-level results, laid out with containers inside safe margins so it
## fits any screen shape: title, stats that count up one by one, a rank,
## the Stage 2 teaser and RETRY / CONTINUE buttons (touch-sized).

signal retry_pressed
signal continue_pressed

const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const CYAN := Color(0.45, 0.92, 1.0)
const RED := Color(1.0, 0.36, 0.22)
const GOLD := Color(1.0, 0.82, 0.45)
## Where a shared run sends people: the Mavuly launch link (direct download,
## counted on the hackathon dashboard).
const SHARE_LINK := "https://api.mavuly.com/api/v1/hackathon/launch/IFI4206"

var run_time: float = 0.0
var best_time: float = -1.0
var new_record: bool = false
var shards: int = 0
var shards_total: int = 0
var tricks: int = 0
## Stage 2 countdown for the teaser; < 0 hides it.
var countdown: float = 6.0 * 3600.0 - 1.0
var kicker: String = "DISTRICT 01  ·  CENTRAL"
var title_text: String = "ESCAPED"
var par: Vector3 = Vector3(45, 60, 80)
var continue_text: String = "CONTINUE"
## This run opened the next level: say so in the footer.
var unlocked_next: bool = false
## DATA paid this run (new shards + first-clear / first-S bonuses).
var data_earned: int = 0

var _time: float = 0.0
var _rank_label: Label
var _rank_box: Control
var _rows: Array = []   # [value Label, final text, numeric target, formatter]
var _record_tag: Label
var _teaser: Label
var _buttons: HBoxContainer
var _toast_t: float = 0.0


static func rank_for(t: float, got: int, total: int, p: Vector3 = Vector3(45, 60, 80)) -> String:
	var r := 3
	if t < p.x:
		r = 0
	elif t < p.y:
		r = 1
	elif t < p.z:
		r = 2
	if total > 0 and got * 2 < total:
		r = mini(r + 1, 3)
	return ["S", "A", "B", "C"][r]


## The run as a WhatsApp message: *bold*, then the download link.
static func share_text(kicker_text: String, t: float, rank: String, got: int, total: int, trick_count: int, record: bool) -> String:
	var where := " ".join(kicker_text.split(" ", false)).replace("DISTRICT", "District")
	var lines: Array[String] = []
	lines.append("🏃 *HALCYON*  ·  %s" % where)
	lines.append("⏱ *%s*  ·  *%s rank*%s" % [RunHUD._fmt(t), rank, "  ·  🏆 new personal best" if record else ""])
	var extra := "🤸 %d trick%s" % [trick_count, "" if trick_count == 1 else "s"]
	if total > 0:
		extra = "💠 %d/%d shards  ·  " % [got, total] + extra
	lines.append(extra)
	lines.append("")
	lines.append("Think you can beat my time? 👇")
	lines.append(SHARE_LINK)
	return "\n".join(lines)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 0.0

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 72)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 44)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var kicker := _label(kicker, FONT_MED, 20, CYAN)
	root.add_child(kicker)
	var title := _label(title_text, FONT_BOLD, 76, Color(0.95, 0.98, 1.0))
	root.add_child(title)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 56)
	root.add_child(body)

	var stats := VBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_theme_constant_override("separation", 6)
	body.add_child(stats)
	_row(stats, "TIME", RunHUD._fmt(run_time), run_time, func(v: float) -> String: return RunHUD._fmt(v))
	_row(stats, "BEST", RunHUD._fmt(best_time) if best_time >= 0.0 else "--:--.--", -1.0, Callable())
	if shards_total > 0:
		_row(stats, "SHARDS", "%d / %d" % [shards, shards_total], float(shards), func(v: float) -> String: return "%d / %d" % [int(v), shards_total])
	_row(stats, "TRICKS", str(tricks), float(tricks), func(v: float) -> String: return str(int(v)))
	_row(stats, "DATA EARNED", "+%d" % data_earned, float(data_earned), func(v: float) -> String: return "+%d" % int(v))
	_record_tag = _label("NEW RECORD", FONT_BOLD, 22, GOLD)
	_record_tag.modulate.a = 0.0
	stats.add_child(_record_tag)

	_rank_box = Control.new()
	_rank_box.custom_minimum_size = Vector2(220, 220)
	_rank_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rank_box.draw.connect(_draw_rank_ring)
	body.add_child(_rank_box)
	_rank_label = _label(rank_for(run_time, shards, shards_total, par), FONT_BOLD, 120, GOLD)
	_rank_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rank_label.pivot_offset = Vector2(110, 110)
	_rank_label.modulate.a = 0.0
	_rank_box.add_child(_rank_label)
	var rank_cap := _label("RANK", FONT_MED, 16, Color(GOLD, 0.8))
	rank_cap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rank_cap.offset_left = -60
	rank_cap.offset_right = 60
	rank_cap.offset_top = -6
	rank_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_box.add_child(rank_cap)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 18)
	root.add_child(foot)
	_teaser = _label("", FONT_BOLD, 22, RED)
	_teaser.modulate.a = 0.0
	_teaser.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_teaser.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(_teaser)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 14)
	_buttons.modulate.a = 0.0
	foot.add_child(_buttons)
	_buttons.add_child(_button("RETRY", false, func() -> void: retry_pressed.emit()))
	var share := _button("SHARE", false, _share)
	share.custom_minimum_size.x = 150
	share.add_theme_color_override(&"font_color", GOLD)
	_buttons.add_child(share)
	_buttons.add_child(_button(continue_text, true, func() -> void: continue_pressed.emit()))


## Copy the run card and open WhatsApp with it filled in (wa.me falls back
## to the browser when WhatsApp isn't installed; the copy works anywhere).
func _share() -> void:
	var text := share_text(kicker, run_time, rank_for(run_time, shards, shards_total, par), shards, shards_total, tricks, new_record)
	DisplayServer.clipboard_set(text)
	_toast_t = 3.0
	OS.shell_open("https://wa.me/?text=" + text.uri_encode())


func _label(text: String, font: Font, fs: int, c: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", fs)
	l.add_theme_color_override(&"font_color", c)
	l.clip_text = false
	return l


func _row(parent: Control, name: String, final_text: String, target: float, fmt: Callable) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 48)
	row.modulate.a = 0.0
	parent.add_child(row)
	var bar := ColorRect.new()
	bar.color = CYAN
	bar.custom_minimum_size = Vector2(4, 0)
	row.add_child(bar)
	var n := _label("  " + name, FONT_MED, 24, Color(0.75, 0.85, 0.95))
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(n)
	var v := _label(final_text if target < 0.0 else (fmt.call(0.0) as String), FONT_BOLD, 34, Color(0.95, 0.98, 1.0))
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(v)
	_rows.append([row, v, final_text, target, fmt])


func _button(text: String, primary: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(190, 64)
	b.add_theme_font_override(&"font", FONT_BOLD)
	b.add_theme_font_size_override(&"font_size", 24)
	var col := CYAN if primary else Color(0.75, 0.85, 0.95)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(col, 0.22 if st == "pressed" else (0.14 if primary else 0.05))
		sb.border_color = Color(col, 0.9 if st != "normal" else 0.7)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override(&"font_color", col)
	b.add_theme_color_override(&"font_hover_color", Color.WHITE)
	b.pressed.connect(func() -> void:
		Audio.sfx(&"ui_click")
		cb.call())
	return b


func _process(delta: float) -> void:
	_time += delta
	if countdown >= 0.0:
		countdown = maxf(countdown - delta, 0.0)
	var h := int(countdown / 3600.0)
	var m := int(fmod(countdown, 3600.0) / 60.0)
	var s := int(fmod(countdown, 60.0))
	_toast_t = maxf(_toast_t - delta, 0.0)
	if _teaser != null and _teaser.modulate.a > 0.0:
		if _toast_t > 0.0:
			_teaser.text = "RUN COPIED  ·  OPENING WHATSAPP"
			_teaser.add_theme_color_override(&"font_color", GOLD)
		elif countdown >= 0.0 and not unlocked_next:
			_teaser.text = "STAGE 2 BEGINS IN  %02d:%02d:%02d" % [h, m, s]
			_teaser.add_theme_color_override(&"font_color", RED)
		elif unlocked_next:
			_teaser.text = "NEXT LEVEL UNLOCKED"
			_teaser.add_theme_color_override(&"font_color", GOLD)
		else:
			_teaser.text = ""
	if _rank_box != null:
		_rank_box.queue_redraw()
	queue_redraw()


func _draw() -> void:
	# Dark wash with a cool edge, and slow diagonal light lines.
	var r := get_rect()
	draw_rect(r, Color(0.01, 0.015, 0.025, 0.82))
	for i in 12:
		var x := fposmod(float(i) * 180.0 + _time * 30.0, r.size.x + 400.0) - 200.0
		draw_line(Vector2(x, r.size.y), Vector2(x + 300.0, 0), Color(CYAN, 0.03), 40.0)
	draw_rect(Rect2(0, 0, r.size.x, 3), Color(CYAN, 0.6))
	draw_rect(Rect2(0, r.size.y - 3, r.size.x, 3), Color(CYAN, 0.6))


func _draw_rank_ring() -> void:
	var c := _rank_box.size * 0.5
	var rad := minf(c.x, c.y) - 10.0
	var k := _rank_label.modulate.a
	_rank_box.draw_arc(c, rad, 0, TAU, 64, Color(GOLD, 0.25 * k), 2.0)
	_rank_box.draw_arc(c, rad - 10.0, _time * 0.8, _time * 0.8 + TAU * 0.7 * k, 48, Color(GOLD, 0.8 * k), 4.0)
	for i in 6:
		var a := float(i) * TAU / 6.0 - _time * 0.3
		_rank_box.draw_line(c + Vector2.from_angle(a) * (rad + 4.0), c + Vector2.from_angle(a) * (rad + 14.0), Color(GOLD, 0.6 * k), 2.0)


## Animate everything in. Await it; returns when the buttons are live.
func reveal() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.45)
	await tw.finished
	for row in _rows:
		var rnode: Control = row[0]
		var v: Label = row[1]
		var target: float = row[3]
		var fmt: Callable = row[4]
		var t2 := create_tween()
		t2.tween_property(rnode, "modulate:a", 1.0, 0.2)
		if target > 0.0:
			t2.parallel().tween_method(func(x: float) -> void: v.text = fmt.call(x), 0.0, target, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		Audio.sfx(&"ui_click")
		await t2.finished
		v.text = row[2]
		await get_tree().create_timer(0.08).timeout
	if new_record:
		var t3 := create_tween()
		_record_tag.scale = Vector2(1.3, 1.3)
		t3.tween_property(_record_tag, "modulate:a", 1.0, 0.2)
		t3.parallel().tween_property(_record_tag, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Audio.sfx(&"checkpoint")
	await get_tree().create_timer(0.2).timeout
	_rank_label.scale = Vector2(1.8, 1.8)
	var t4 := create_tween().set_parallel(true)
	t4.tween_property(_rank_label, "modulate:a", 1.0, 0.25)
	t4.tween_property(_rank_label, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.sfx(&"trick")
	await t4.finished
	var t5 := create_tween().set_parallel(true)
	t5.tween_property(_teaser, "modulate:a", 1.0, 0.4)
	t5.tween_property(_buttons, "modulate:a", 1.0, 0.4)
	Audio.sfx(&"device_beep")
	await t5.finished
	(_buttons.get_child(_buttons.get_child_count() - 1) as Button).grab_focus()
