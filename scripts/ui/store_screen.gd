class_name StoreScreen
extends Control
## The courier's store: spend DATA on trick skills, gear and styles.
##
## Three tabs of five tiles. Skills show their glass card (the mocap still)
## behind a padlock until bought; gear shows a drawn icon and, once owned,
## an ON / OFF switch; styles show the rim colour and are previewed live on
## Kael (the mocap idle) at the right. Buying plays a flash, rings, sparks
## and the padlock springing open while the wallet counts down; a tile the
## courier can't afford shakes and says how much more DATA it needs.

signal closed

const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const CYAN := Color(0.45, 0.92, 1.0)
const GOLD := Color(1.0, 0.82, 0.4)
const RED := Color(1.0, 0.36, 0.22)
const TABS := {"skill": "SKILLS", "gear": "GEAR", "style": "STYLE"}
const TILE := Vector2(212, 196)
const UNLOCK_TIME := 0.7

var _tab: String = "skill"
var _sel: String = ""
var _time: float = 0.0
var _tab_buttons: Dictionary = {}
var _tiles: Array = []          ## [Button, item id]
var _row: HBoxContainer
var _wallet: WalletChip
var _name: Label
var _blurb: Label
var _status: Label
var _action: Button
var _kael: SilhouetteModel
var _fx: Control
var _unlock: Dictionary = {}    ## id -> seconds since bought
var _shake: Dictionary = {}     ## id -> seconds since refused
var _burst_at: Vector2
var _burst_t: float = -1.0
var _burst_col: Color = CYAN
var _sparks: Array = []         ## [dir, speed, size]
var _need_t: float = -1.0
var _need_text: String = ""
var _need_at: Vector2


func _ready() -> void:
	theme = UIKit.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 56)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	# Header: title, tabs, wallet.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root.add_child(head)
	var back := UIKit.button("BACK", _close, 140)
	head.add_child(back)
	var title := UIKit.title("STORE", 40)
	title.custom_minimum_size.x = 170
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(title)
	for kind in TABS:
		var b := UIKit.button(TABS[kind], _set_tab.bind(kind), 150)
		b.toggle_mode = true
		head.add_child(b)
		_tab_buttons[kind] = b
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_wallet = WalletChip.new()
	_wallet.font_size = 30
	_wallet.custom_minimum_size = Vector2(170, 50)
	_wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_wallet)

	# The tiles.
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 14)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_row)

	# Detail (left) and Kael (right).
	var foot := HBoxContainer.new()
	foot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(foot)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	foot.add_child(info)
	_name = UIKit.title("", 34)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(_name)
	_blurb = UIKit.caption("", 20)
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.custom_minimum_size.x = 520
	info.add_child(_blurb)
	_status = UIKit.caption("", 17, CYAN)
	info.add_child(_status)
	_action = UIKit.button("", _act, 300)
	_action.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	info.add_child(_action)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(360, 0)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(stage)
	stage.draw.connect(func() -> void: _draw_stage(stage))
	_kael = SilhouetteModel.new()
	_kael.start_clip = "idle"
	_kael.scale = Vector2.ONE * 1.9
	stage.add_child(_kael)
	_kael.facing = -1
	stage.resized.connect(func() -> void: _kael.position = Vector2(stage.size.x * 0.5, stage.size.y - 10.0))

	_fx = Control.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	add_child(_fx)

	_set_tab("skill")


func _set_tab(kind: String) -> void:
	_tab = kind
	for k in _tab_buttons:
		(_tab_buttons[k] as Button).set_pressed_no_signal(k == kind)
	for t in _tiles:
		(t[0] as Node).queue_free()
	_tiles.clear()
	var first: Button = null
	for id: String in Store.ORDER:
		if Store.ITEMS[id].kind != kind:
			continue
		var b := Button.new()
		b.flat = true
		b.custom_minimum_size = TILE
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
		b.add_theme_stylebox_override(&"hover", StyleBoxEmpty.new())
		b.add_theme_stylebox_override(&"pressed", StyleBoxEmpty.new())
		b.add_theme_stylebox_override(&"normal", StyleBoxEmpty.new())
		b.draw.connect(_draw_tile.bind(b, id))
		b.pressed.connect(func() -> void:
			if _sel == id:
				_act()
			else:
				_select(id))
		b.focus_entered.connect(_select.bind(id))
		_row.add_child(b)
		_tiles.append([b, id])
		if first == null:
			first = b
	_select(_tiles[0][1])
	first.grab_focus.call_deferred()


func _select(id: String) -> void:
	if _sel != id:
		Audio.sfx(&"type_tick", null, -4.0)
	_sel = id
	_refresh()


func _refresh() -> void:
	var it: Dictionary = Store.ITEMS[_sel]
	_name.text = it.name
	_blurb.text = Store.blurb(_sel)
	var owned := Store.owns(_sel)
	var price := Store.price(_sel)
	match it.kind:
		"skill":
			if owned:
				_status.text = "OWNED" if price > 0 else "STARTER SKILL"
				_action.text = "OWNED"
				_action.disabled = true
			else:
				_status.text = "Attempt it in a skill zone to buy it on the spot. Required ones unlock even when you're short."
				_action.text = "BUY  ◆ %d" % price
				_action.disabled = false
		"gear":
			if owned:
				var on := Store.equipped(_sel)
				_status.text = "EQUIPPED" if on else "IN YOUR LOCKER"
				_action.text = "SWITCH OFF" if on else "SWITCH ON"
			else:
				_status.text = ""
				_action.text = "BUY  ◆ %d" % price
			_action.disabled = false
		"style":
			if owned:
				var wearing := Store.style() == _sel
				_status.text = "WEARING" if wearing else "OWNED"
				_action.text = "WEARING" if wearing else "WEAR"
				_action.disabled = wearing
			else:
				_status.text = ""
				_action.text = "BUY  ◆ %d" % price
				_action.disabled = false
	if not owned:
		var short := price - Store.balance()
		_status.add_theme_color_override(&"font_color", CYAN if short <= 0 else Color(1, 0.7, 0.55))
		if short > 0 and it.kind != "skill":
			_status.text = "You need %d more DATA. Shards pay 1 the first time; clearing a level and S ranks pay more." % short
	else:
		_status.add_theme_color_override(&"font_color", CYAN)
	# Preview the style on Kael (the selected one in the STYLE tab).
	var rim: Color = it.rim if it.kind == "style" else Store.rim_color()
	_kael.set_colors(_kael.body_color, rim)
	for t in _tiles:
		(t[0] as Control).queue_redraw()


func _act() -> void:
	var it: Dictionary = Store.ITEMS[_sel]
	if not Store.owns(_sel):
		if Store.buy(_sel):
			_unlock[_sel] = 0.0
			_burst(_tile_of(_sel), CYAN if it.kind != "style" else (it.rim as Color))
			Audio.sfx(&"lock_on")
			Audio.sfx(&"shard", null, 2.0)
			Audio.sfx(&"checkpoint", null, -4.0)
			if it.kind == "style":
				Store.set_style(_sel)
			_wallet.refresh()
		else:
			_shake[_sel] = 0.0
			_need_text = "NEED %d MORE DATA" % (Store.price(_sel) - Store.balance())
			_need_t = 0.0
			_need_at = _tile_center(_tile_of(_sel))
			Audio.sfx(&"head_bump")
		_refresh()
		return
	match it.kind:
		"gear":
			var on := not Store.equipped(_sel)
			Store.set_equipped(_sel, on)
			Audio.sfx(&"device_beep" if on else &"ui_back")
		"style":
			Store.set_style(_sel)
			_burst(_tile_of(_sel), it.rim)
			Audio.sfx(&"device_beep")
	_refresh()


func _tile_of(id: String) -> Button:
	for t in _tiles:
		if t[1] == id:
			return t[0]
	return null


func _tile_center(b: Control) -> Vector2:
	return b.global_position - global_position + b.size * 0.5 if b != null else size * 0.5


func _burst(b: Control, col: Color) -> void:
	_burst_at = _tile_center(b)
	_burst_t = 0.0
	_burst_col = Color(col, 1.0)
	_sparks.clear()
	for i in 22:
		_sparks.append([Vector2.from_angle(randf() * TAU), randf_range(160, 420), randf_range(2, 5)])


func _process(delta: float) -> void:
	_time += delta
	for d: Dictionary in [_unlock, _shake]:
		for k in d.keys():
			d[k] += delta
			if d[k] > 1.5:
				d.erase(k)
	if _burst_t >= 0.0:
		_burst_t += delta
		if _burst_t > 1.0:
			_burst_t = -1.0
	if _need_t >= 0.0:
		_need_t += delta
		if _need_t > 1.4:
			_need_t = -1.0
	for t in _tiles:
		(t[0] as Control).queue_redraw()
	_fx.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var r := get_rect()
	draw_rect(r, Color(0.01, 0.015, 0.025, 0.96))
	for i in 12:
		var x := fposmod(float(i) * 180.0 + _time * 24.0, r.size.x + 400.0) - 200.0
		draw_line(Vector2(x, r.size.y), Vector2(x + 300.0, 0), Color(CYAN, 0.025), 40.0)
	draw_rect(Rect2(0, 0, r.size.x, 3), Color(CYAN, 0.6))
	draw_rect(Rect2(0, r.size.y - 3, r.size.x, 3), Color(CYAN, 0.6))


## A pad of light under Kael.
func _draw_stage(stage: Control) -> void:
	var c := Vector2(stage.size.x * 0.5, stage.size.y - 10.0)
	var rim: Color = Store.ITEMS[_sel].rim if _sel != "" and Store.ITEMS[_sel].kind == "style" else Store.rim_color()
	var col := CYAN if rim.a < 0.1 else Color(rim, 1.0)
	# Backlight, so even the pure silhouette reads against the dark.
	var mid := c + Vector2(0, -95)
	for i in 12:
		stage.draw_circle(mid, 150.0 - i * 11.0, Color(col.lerp(Color.WHITE, 0.3), 0.022 + i * 0.004))
	for i in 3:
		var w := 90.0 - i * 26.0
		var pts := PackedVector2Array()
		for k in 25:
			var a := TAU * float(k) / 24.0
			pts.append(c + Vector2(cos(a) * w, sin(a) * w * 0.12))
		stage.draw_colored_polygon(pts, Color(col, 0.06 + i * 0.05))
	stage.draw_line(c + Vector2(-110, 0), c + Vector2(110, 0), Color(col, 0.35), 1.0)


func _draw_tile(b: Button, id: String) -> void:
	var it: Dictionary = Store.ITEMS[id]
	var sel := id == _sel
	var owned := Store.owns(id)
	var ut: float = _unlock.get(id, -1.0)
	var lock := 0.0 if owned else 1.0
	if ut >= 0.0:
		lock = 1.0 - clampf(ut / UNLOCK_TIME, 0.0, 1.0)
		lock = lock * lock
	var off := Vector2.ZERO
	var st: float = _shake.get(id, -1.0)
	if st >= 0.0 and st < 0.45:
		off.x = sin(st * 60.0) * 7.0 * (1.0 - st / 0.45)
	var c := b.size * 0.5 + off + Vector2(0, -12)
	var hot := 1.0 if sel else 0.0
	if it.kind == "skill":
		SkillCard.draw_card(b, c, it.card, _time, hot, false, 1.0, Vector2(NAN, NAN), lock, Store.price(id) if lock > 0.99 else -1)
	else:
		var r := Rect2(c - SkillCard.SIZE * 0.5, SkillCard.SIZE)
		var accent: Color = CYAN if it.kind == "gear" else (GOLD if it.rim.a < 0.1 else Color(it.rim, 1.0))
		var a := 1.0 - 0.55 * lock
		for i in 3:
			SkillCard._panel(b, r.grow(4.0 + i * 4.0), Color(accent, (0.05 - i * 0.015) * a * (0.5 + hot)), Color(0, 0, 0, 0), 0)
		SkillCard._panel(b, r, Color(0.03, 0.07, 0.1, 0.72 * a), Color(accent, (0.55 + 0.4 * hot) * a), 2)
		var inner := r.grow(-3)
		b.draw_rect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.42)), Color(0.7, 0.95, 1.0, 0.07 * a))
		var ic := r.get_center() + Vector2(0, -12)
		if it.kind == "gear":
			_draw_icon(b, it.icon, ic, Color(1, 1, 1, a), accent)
		else:
			_draw_swatch(b, it, ic, a)
		b.draw_string(FONT, Vector2(r.position.x, r.end.y - 14), it.name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color(1, 1, 1, a))
		if lock > 0.01:
			var la := clampf(lock * 1.6, 0.0, 1.0)
			SkillCard.draw_padlock(b, ic + Vector2(0, -4), 1.0 + 0.25 * (1.0 - lock), 1.0 - lock, Color(1, 1, 1, la))
		if lock > 0.99:
			var tag := Rect2(r.position.x + 8, r.end.y + 6, r.size.x - 16, 22)
			SkillCard._panel(b, tag, Color(0.02, 0.03, 0.05, 0.85), Color(accent, 0.6), 1)
			SkillCard.draw_diamond(b, tag.position + Vector2(tag.size.x * 0.5 - 22, 11), 6.0, CYAN)
			b.draw_string(FONT, tag.position + Vector2(tag.size.x * 0.5 - 12, 17), str(Store.price(id)), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1))
	# State pill under owned tiles.
	if owned and lock < 0.01:
		var pill := ""
		var pc := CYAN
		match it.kind:
			"skill":
				pill = "OWNED"
			"gear":
				pill = "ON" if Store.equipped(id) else "OFF"
				pc = CYAN if Store.equipped(id) else Color(0.55, 0.62, 0.7)
			"style":
				if Store.style() == id:
					pill = "WEARING"
					pc = GOLD
		if pill != "":
			var tag := Rect2(c.x - 50, c.y + SkillCard.SIZE.y * 0.5 + 6, 100, 22)
			SkillCard._panel(b, tag, Color(pc, 0.18), Color(pc, 0.8), 1)
			b.draw_string(FONT, tag.position + Vector2(0, 16), pill, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 13, pc)
	# Selection brackets.
	if sel:
		var r2 := Rect2(c - SkillCard.SIZE * 0.5, SkillCard.SIZE).grow(10)
		var k := 14.0
		var col := Color(1, 1, 1, 0.55 + 0.35 * sin(_time * 5.0))
		for corner in [r2.position, Vector2(r2.end.x, r2.position.y), r2.end, Vector2(r2.position.x, r2.end.y)]:
			var sx := 1.0 if corner.x < r2.get_center().x else -1.0
			var sy := 1.0 if corner.y < r2.get_center().y else -1.0
			b.draw_line(corner, corner + Vector2(k * sx, 0), col, 2.0)
			b.draw_line(corner, corner + Vector2(0, k * sy), col, 2.0)


func _draw_swatch(ci: CanvasItem, it: Dictionary, c: Vector2, a: float) -> void:
	var rim: Color = it.rim
	var col := Color(0.6, 0.65, 0.72) if rim.a < 0.1 else Color(rim, 1.0)
	# A head-and-shoulders bust in silhouette with the rim light on its edge.
	var body := Color(0.016, 0.022, 0.032, a)
	ci.draw_circle(c + Vector2(0, -22), 26.0, Color(col, 0.1 * a))
	var bust := PackedVector2Array([c + Vector2(-34, 30), c + Vector2(-30, 10), c + Vector2(-14, 2), c + Vector2(-8, -6),
		c + Vector2(8, -6), c + Vector2(14, 2), c + Vector2(30, 10), c + Vector2(34, 30)])
	ci.draw_colored_polygon(bust, body)
	ci.draw_circle(c + Vector2(0, -20), 13.0, body)
	if rim.a > 0.1:
		var glow := Color(col, rim.a * a)
		ci.draw_arc(c + Vector2(0, -20), 13.0, -PI * 0.95, -PI * 0.05, 16, glow, 2.0, true)
		ci.draw_polyline(PackedVector2Array([bust[0], bust[1], bust[2], bust[3]]), glow, 2.0, true)
		ci.draw_polyline(PackedVector2Array([bust[4], bust[5], bust[6], bust[7]]), glow, 2.0, true)
	else:
		ci.draw_arc(c + Vector2(0, -20), 13.0, -PI * 0.95, -PI * 0.05, 16, Color(1, 1, 1, 0.12 * a), 1.0, true)


## Gear icons, drawn in a ~70 px box around `c`.
func _draw_icon(ci: CanvasItem, icon: String, c: Vector2, ink: Color, accent: Color) -> void:
	var acc := Color(accent, ink.a)
	var dark := Color(0.02, 0.03, 0.045, ink.a)
	match icon:
		"boots":
			var boot := PackedVector2Array([c + Vector2(-18, -26), c + Vector2(4, -26), c + Vector2(6, 6), c + Vector2(28, 12),
				c + Vector2(30, 22), c + Vector2(-20, 22)])
			ci.draw_colored_polygon(boot, dark)
			ci.draw_polyline(boot + PackedVector2Array([boot[0]]), Color(ink, 0.8 * ink.a), 2.0, true)
			ci.draw_line(c + Vector2(-20, 18), c + Vector2(30, 18), acc, 3.0)
			for i in 3:
				var y := 30.0 + i * 7.0
				var k := 0.5 + 0.5 * sin(_time * 6.0 - i)
				ci.draw_polyline(PackedVector2Array([c + Vector2(-8, y), c + Vector2(5, y + 5), c + Vector2(18, y)]), Color(accent, ink.a * (0.3 + 0.6 * k)), 2.0, true)
		"jet":
			for sx: float in [-11.0, 11.0]:
				var r := Rect2(c + Vector2(sx - 9, -28), Vector2(18, 44))
				ci.draw_rect(r, dark)
				ci.draw_rect(r, Color(ink, 0.8 * ink.a), false, 2.0)
				ci.draw_rect(Rect2(c + Vector2(sx - 6, 16), Vector2(12, 6)), Color(ink, 0.6 * ink.a))
				var len := 18.0 + 4.0 * sin(_time * 30.0 + sx)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(sx - 6, 22), c + Vector2(sx + 6, 22), c + Vector2(sx, 22 + len)]),
					Color(1.0, 0.62, 0.25, 0.9 * ink.a))
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(sx - 3, 22), c + Vector2(sx + 3, 22), c + Vector2(sx, 22 + len * 0.6)]),
					Color(1, 0.95, 0.8, ink.a))
			ci.draw_rect(Rect2(c + Vector2(-20, -8), Vector2(40, 5)), acc)
		"gauntlet":
			var arm := PackedVector2Array([c + Vector2(-30, 4), c + Vector2(-4, -6), c + Vector2(14, -14), c + Vector2(26, -6),
				c + Vector2(26, 12), c + Vector2(10, 16), c + Vector2(-26, 20)])
			ci.draw_colored_polygon(arm, dark)
			ci.draw_polyline(arm + PackedVector2Array([arm[0]]), Color(ink, 0.8 * ink.a), 2.0, true)
			ci.draw_line(c + Vector2(-16, 0), c + Vector2(-12, 18), acc, 3.0)
			ci.draw_circle(c + Vector2(4, 4), 5.0, acc)
			var k := fmod(_time * 0.9, 1.0)
			for i in 2:
				var kk := fmod(k + i * 0.5, 1.0)
				ci.draw_arc(c + Vector2(30, 3), 8.0 + 24.0 * kk, -0.9, 0.9, 16, Color(accent, ink.a * (1.0 - kk)), 2.0, true)
		"magnet":
			ci.draw_arc(c + Vector2(0, -2), 22.0, 0.0, PI, 24, Color(ink, 0.85 * ink.a), 14.0, true)
			ci.draw_rect(Rect2(c + Vector2(-29, -26), Vector2(14, 24)), Color(ink, 0.85 * ink.a))
			ci.draw_rect(Rect2(c + Vector2(15, -26), Vector2(14, 24)), Color(ink, 0.85 * ink.a))
			ci.draw_rect(Rect2(c + Vector2(-29, -32), Vector2(14, 8)), Color(1.0, 0.4, 0.3, ink.a))
			ci.draw_rect(Rect2(c + Vector2(15, -32), Vector2(14, 8)), acc)
			for i in 3:
				var k := fmod(_time * 0.7 + i / 3.0, 1.0)
				var p := c + Vector2(-18 + i * 18, -40 - 26.0 * (1.0 - k))
				SkillCard.draw_diamond(ci, p, 4.0, Color(accent, ink.a * k))
		"jacket":
			var j := PackedVector2Array([c + Vector2(-12, -28), c + Vector2(12, -28), c + Vector2(34, -18), c + Vector2(30, 8),
				c + Vector2(22, 4), c + Vector2(22, 28), c + Vector2(-22, 28), c + Vector2(-22, 4), c + Vector2(-30, 8), c + Vector2(-34, -18)])
			ci.draw_colored_polygon(j, dark)
			ci.draw_polyline(j + PackedVector2Array([j[0]]), Color(ink, 0.8 * ink.a), 2.0, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-12, -28), c + Vector2(0, -14), c + Vector2(12, -28)]), Color(ink, 0.8 * ink.a), 2.0, true)
			ci.draw_line(c + Vector2(0, -14), c + Vector2(0, 28), Color(ink, 0.5 * ink.a), 1.5)
			for sx: float in [-11.0, 11.0]:
				ci.draw_rect(Rect2(c + Vector2(sx - 7, -6), Vector2(14, 8)), acc, false, 1.5)
				ci.draw_rect(Rect2(c + Vector2(sx - 7, 6), Vector2(14, 8)), acc, false, 1.5)


func _draw_fx() -> void:
	if _burst_t >= 0.0:
		var t := _burst_t
		var k := t / 1.0
		var c := _burst_at
		# Flash, two rings, sparks.
		_fx.draw_circle(c, 70.0 * (1.0 + k), Color(1, 1, 1, 0.35 * maxf(0.0, 1.0 - t / 0.25)))
		for i in 2:
			var rk := clampf((t - i * 0.12) / 0.6, 0.0, 1.0)
			if rk > 0.0 and rk < 1.0:
				_fx.draw_arc(c, 30.0 + 150.0 * rk, 0, TAU, 48, Color(_burst_col, 0.8 * (1.0 - rk)), 4.0 * (1.0 - rk) + 1.0, true)
		for s in _sparks:
			var d: Vector2 = s[0]
			var dist: float = s[1] * (1.0 - pow(1.0 - minf(t / 0.7, 1.0), 3.0))
			var p := c + d * dist + Vector2(0, 60.0 * t * t)
			var a := clampf(1.0 - t / 0.9, 0.0, 1.0)
			_fx.draw_line(p, p - d * 10.0, Color(_burst_col, a), s[2])
			_fx.draw_circle(p, s[2] * 0.7, Color(1, 1, 1, a))
		# "UNLOCKED" rising over the tile.
		var ta := clampf(t / 0.15, 0.0, 1.0) * clampf((1.0 - t) / 0.3, 0.0, 1.0)
		_fx.draw_string(FONT, c + Vector2(-150, 122 - 8.0 * t), "UNLOCKED", HORIZONTAL_ALIGNMENT_CENTER, 300, 20, Color(_burst_col.lerp(Color.WHITE, 0.4), ta))
	if _need_t >= 0.0:
		var a := clampf(_need_t / 0.1, 0.0, 1.0) * clampf((1.4 - _need_t) / 0.4, 0.0, 1.0)
		_fx.draw_string(FONT, _need_at + Vector2(-150, 122 - 6.0 * _need_t), _need_text, HORIZONTAL_ALIGNMENT_CENTER, 300, 17, Color(RED, a))


func _close() -> void:
	Audio.sfx(&"ui_back")
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_close()
