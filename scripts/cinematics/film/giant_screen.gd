class_name GiantScreen
extends Node2D
## A huge city screen. Two modes:
## - scan: a live SENTINEL camera feed of the street; tracking boxes wobble
##   over moving heads, IDs and match scores churn, locks fire at random,
##   a log scrolls, the signal glitches;
## - news: an emergency broadcast (switch_to_alarm()) explaining the attack
##   and the blackout, with LIVE footage, a lower third and a ticker.

const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const RED := Color(1.0, 0.25, 0.15)

@export var size: Vector2 = Vector2(520, 290)
@export var image: Texture2D
@export var tint: Color = Color(0.45, 0.92, 1.0)
@export var headline: String = "CENTRAL DISTRICT ATTACKED"
@export var subline: String = "EXTREMIST INFILTRATION CONFIRMED"
@export var lower_third: String = "BLACKOUT PROTOCOL IN EFFECT  ·  ALL DISTRICTS SEALED"
@export var ticker: String = "STAY INDOORS  ·  COMPLY WITH SENTINEL UNITS  ·  REPORT UNCLEARED PERSONS  ·  TRANSIT SUSPENDED  ·  "
var alarm: bool = false
var _time: float = 0.0
var _switch: float = -1.0
var _mask: Node2D
var _tk_rect: Rect2


func switch_to_alarm() -> void:
	alarm = true
	_switch = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _switch >= 0.0:
		_switch += delta
	queue_redraw()


func _h(a: float, b: float = 0.0) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	var glow := RED if alarm else tint
	for i in 4:
		draw_rect(r.grow(14.0 + float(i) * 22.0), Color(glow, 0.05))
	draw_rect(r.grow(8), Color(0.02, 0.02, 0.03))
	if alarm:
		_draw_news(r)
	elif image != null:
		draw_texture_rect(image, r, false, Color(tint, 1.0))
	else:
		_draw_scan(r)
	# Switch-over: a burst of static and a white roll bar.
	if _switch >= 0.0 and _switch < 0.45:
		var k := 1.0 - _switch / 0.45
		for i in 26:
			var y := r.position.y + _h(float(i), floorf(_time * 30.0)) * r.size.y
			draw_rect(Rect2(r.position.x, y, r.size.x, 2.0 + 8.0 * _h(float(i) + 3.0)), Color(1, 1, 1, 0.5 * k))
		draw_rect(r, Color(1, 1, 1, 0.35 * k * k))
	var y := r.position.y
	while y < r.end.y:
		draw_rect(Rect2(r.position.x, y, r.size.x, 1.5), Color(0, 0, 0, 0.22))
		y += 4.0
	draw_rect(r, Color(glow, 0.5), false, 2.0)


func _text(font: Font, s: String, p: Vector2, fs: int, c: Color, max_w: float = -1.0) -> void:
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, max_w, fs, c)


# --------------------------------------------------------------------------
# Live scan feed
# --------------------------------------------------------------------------

func _draw_scan(r: Rect2) -> void:
	var feed := Rect2(r.position, Vector2(r.size.x * 0.74, r.size.y))
	var side := Rect2(Vector2(feed.end.x, r.position.y), Vector2(r.size.x - feed.size.x, r.size.y))
	# Street feed: a lit backdrop with depth, people of mixed size walking
	# both ways at different speeds.
	draw_polygon(PackedVector2Array([feed.position, Vector2(feed.end.x, feed.position.y), feed.end, Vector2(feed.position.x, feed.end.y)]),
		PackedColorArray([Color(0.05, 0.13, 0.2), Color(0.05, 0.13, 0.2), Color(0.1, 0.24, 0.32), Color(0.1, 0.24, 0.32)]))
	var horizon := feed.position.y + feed.size.y * 0.42
	for i in 9:
		var bx := feed.position.x + _h(float(i), 1.0) * feed.size.x
		var bh := 20.0 + 70.0 * _h(float(i), 2.0)
		draw_rect(Rect2(bx, horizon - bh, 14.0 + 30.0 * _h(float(i), 3.0), bh), Color(0.03, 0.08, 0.12))
	draw_rect(Rect2(feed.position.x, horizon, feed.size.x, feed.end.y - horizon), Color(0.06, 0.15, 0.2))
	var people: Array = []
	for i in 16:
		var depth := 0.45 + 0.55 * _h(float(i), 4.0)
		var spd := (18.0 + 40.0 * _h(float(i), 5.0)) * (1.0 if _h(float(i), 6.0) < 0.55 else -1.0) * depth
		var x := feed.position.x + fposmod(_h(float(i), 7.0) * feed.size.x + _time * spd, feed.size.x + 60.0) - 30.0
		var foot := lerpf(horizon + 20.0, feed.end.y - 2.0, depth)
		var hs := 9.0 * depth * (size.y / 290.0) * 1.6
		if x < feed.position.x + hs * 2.0 or x > feed.end.x - hs * 2.0:
			continue
		people.append([x, foot, hs, depth, i])
	people.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	for p in people:
		var x: float = p[0]
		var foot: float = p[1]
		var hs: float = p[2]
		var bob := absf(sin(_time * 6.0 + float(p[4]))) * hs * 0.15
		var head := Vector2(x, foot - hs * 6.2 - bob)
		var col := Color(0.01, 0.03, 0.05, 0.92)
		draw_colored_polygon(PackedVector2Array([head + Vector2(-hs * 1.7, hs * 1.6), head + Vector2(hs * 1.7, hs * 1.6),
			Vector2(x + hs * 1.3, foot), Vector2(x - hs * 1.3, foot)]), col)
		draw_circle(head, hs, col)
	draw_rect(Rect2(feed.position.x, feed.end.y - 2, feed.size.x, 2), Color(0, 0, 0, 0.3))

	# Tracking: every head gets a box that lags and wobbles; scores churn;
	# random locks flash amber for a moment.
	var fs := maxi(int(size.y * 0.032), 8)
	for p in people:
		var x: float = p[0]
		var hs: float = p[2]
		var i: int = p[4]
		if x < feed.position.x + 4.0 or x > feed.end.x - 4.0:
			continue
		var head := Vector2(x + sin(_time * 3.1 + float(i)) * hs * 0.4, float(p[1]) - hs * 6.2 + cos(_time * 2.3 + float(i) * 2.0) * hs * 0.3)
		var bs := hs * (2.6 + 0.3 * sin(_time * 5.0 + float(i)))
		var slot := floorf(_time * 1.3 + _h(float(i), 8.0) * 5.0)
		var locked := _h(float(i), slot) > 0.86
		var c := Color(1.0, 0.8, 0.3) if locked else Color(tint, 0.85)
		var box := Rect2(head - Vector2(bs, bs) * 0.5, Vector2(bs, bs))
		var a := bs * 0.3
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var q: Vector2 = box.get_center() + corner * bs * 0.5
			draw_line(q, q - Vector2(corner.x * a, 0), c, 1.5)
			draw_line(q, q - Vector2(0, corner.y * a), c, 1.5)
		if locked:
			draw_rect(box, Color(c, 0.15))
			draw_line(box.get_center(), Vector2(side.position.x, side.position.y + side.size.y * 0.3), Color(c, 0.25), 1.0)
		if float(p[3]) > 0.6:
			var pct := 40 + int(59.0 * _h(float(i), floorf(_time * 7.0)))
			var id := "C-%04d" % int(9999.0 * _h(float(i), 9.0))
			_text(FONT_MED, id, box.position + Vector2(0, -3), fs, Color(c, 0.9))
			_text(FONT_MED, "%d%%" % pct, Vector2(box.position.x, box.end.y + fs), fs, Color(c, 0.75))

	# Signal glitch: a band of the feed tears sideways now and then.
	var g := _h(floorf(_time * 4.0), 11.0)
	if g > 0.72:
		var gy := feed.position.y + _h(floorf(_time * 4.0), 12.0) * feed.size.y
		draw_rect(Rect2(feed.position.x + 12.0, gy, feed.size.x - 12.0, 6.0 + 14.0 * g), Color(0.2, 0.6, 0.8, 0.25))
		draw_rect(Rect2(feed.position.x, gy + 3.0, feed.size.x, 2.0), Color(1, 1, 1, 0.35))

	# Feed overlay: REC, timestamp, header, sweep.
	var hfs := maxi(int(size.y * 0.05), 9)
	_text(FONT, "SENTINEL  //  CITIZEN SCAN  //  PLAZA CAM 07", feed.position + Vector2(10, hfs + 6), hfs, Color(tint, 0.95))
	if fmod(_time, 1.0) < 0.6:
		draw_circle(feed.position + Vector2(14, hfs * 2.0 + 14), 4.0, RED)
	_text(FONT_MED, "REC  %02d:%02d:%05.2f" % [21, 47 + int(_time / 60.0), fmod(_time + 12.0, 60.0)], feed.position + Vector2(24, hfs * 2.0 + 18), fs, Color(1, 1, 1, 0.8))
	var sy := feed.position.y + fposmod(_time * 70.0, feed.size.y)
	draw_rect(Rect2(feed.position.x, sy, feed.size.x, 2.0), Color(tint, 0.25))

	# Side panel: subject card + scrolling log.
	draw_rect(side, Color(0.02, 0.06, 0.1))
	draw_line(side.position, Vector2(side.position.x, side.end.y), Color(tint, 0.5), 1.0)
	var card := Rect2(side.position + Vector2(8, 10), Vector2(side.size.x - 16, side.size.y * 0.36))
	draw_rect(card, Color(tint, 0.08))
	var who := floorf(_time * 1.3)
	var hc := card.get_center() - Vector2(0, card.size.y * 0.08)
	var hr := card.size.y * 0.2
	draw_circle(hc, hr, Color(tint, 0.35))
	draw_colored_polygon(PackedVector2Array([hc + Vector2(-hr * 1.9, card.size.y * 0.5), hc + Vector2(-hr * 1.2, hr * 0.9),
		hc + Vector2(hr * 1.2, hr * 0.9), hc + Vector2(hr * 1.9, card.size.y * 0.5)]), Color(tint, 0.35))
	draw_rect(card, Color(tint, 0.6), false, 1.0)
	var ly := card.end.y + fs + 6.0
	_text(FONT, "C-%04d" % int(9999.0 * _h(who, 13.0)), Vector2(side.position.x + 8, ly), fs + 2, Color(1, 1, 1, 0.9))
	_text(FONT_MED, "COMPLIANCE %d" % (60 + int(39.0 * _h(who, 14.0))), Vector2(side.position.x + 8, ly + fs + 4), fs, Color(tint, 0.8))
	var log_top := ly + fs * 2.0 + 14.0
	var lines := ["MATCH", "CLEAR", "CLEAR", "FLAG", "CLEAR", "MATCH", "CLEAR", "RESCAN"]
	var scroll := fmod(_time * 22.0, float(fs + 4))
	var n := int((side.end.y - log_top) / float(fs + 4))
	for k in n:
		var idx := int(floorf(_time * 22.0 / float(fs + 4))) + k
		var word: String = lines[int(_h(float(idx), 15.0) * lines.size())]
		var yy := log_top + float(k) * float(fs + 4) - scroll + float(fs)
		if yy < log_top or yy > side.end.y - 2.0:
			continue
		var wc := Color(1.0, 0.8, 0.3, 0.9) if word == "FLAG" else Color(tint, 0.6)
		_text(FONT_MED, "%04d %s" % [int(9999.0 * _h(float(idx), 16.0)), word], Vector2(side.position.x + 8, yy), fs - 1, wc, side.size.x - 12)


# --------------------------------------------------------------------------
# Emergency broadcast
# --------------------------------------------------------------------------

func _draw_news(r: Rect2) -> void:
	var w := r.size.x
	var h := r.size.y
	draw_rect(r, Color(0.06, 0.02, 0.03))
	# Top banner.
	var bh := h * 0.13
	var flash := 0.75 + 0.25 * sin(_time * 8.0)
	draw_rect(Rect2(r.position, Vector2(w, bh)), Color(0.75 * flash, 0.07, 0.05))
	var bfs := int(bh * 0.55)
	_text(FONT, "EMERGENCY BROADCAST", r.position + Vector2(w * 0.03, bh * 0.72), bfs, Color(1, 0.95, 0.9))
	var tag := "HALCYON CIVIC NET"
	var tw := FONT_MED.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, int(bfs * 0.7)).x
	_text(FONT_MED, tag, Vector2(r.end.x - tw - w * 0.03, r.position.y + bh * 0.7), int(bfs * 0.7), Color(1, 0.85, 0.8, 0.9))

	# LIVE footage: the burning spire, smoke rolling, embers.
	var foot := Rect2(r.position + Vector2(w * 0.03, bh + h * 0.04), Vector2(w * 0.44, h * 0.47))
	draw_polygon(PackedVector2Array([foot.position, Vector2(foot.end.x, foot.position.y), foot.end, Vector2(foot.position.x, foot.end.y)]),
		PackedColorArray([Color(0.2, 0.06, 0.05), Color(0.2, 0.06, 0.05), Color(0.9, 0.35, 0.12), Color(0.9, 0.35, 0.12)]))
	var c := foot.get_center()
	for i in 7:
		var k := fposmod(_time * 0.25 + float(i) / 7.0, 1.0)
		var sp := Vector2(c.x + sin(float(i) * 2.1 + _time * 0.5) * foot.size.x * 0.12 * k, foot.end.y - foot.size.y * (0.35 + 0.75 * k))
		draw_circle(sp, foot.size.y * (0.08 + 0.18 * k), Color(0.08, 0.04, 0.04, 0.55 * (1.0 - k * 0.6)))
	draw_colored_polygon(PackedVector2Array([Vector2(c.x - 8, foot.end.y), Vector2(c.x - 4, foot.position.y + foot.size.y * 0.3),
		Vector2(c.x + 4, foot.position.y + foot.size.y * 0.3), Vector2(c.x + 8, foot.end.y)]), Color(0.02, 0.01, 0.01))
	for i in 3:
		draw_circle(Vector2(c.x, foot.position.y + foot.size.y * 0.32), (12.0 + 8.0 * float(i)) * (0.9 + 0.1 * sin(_time * 13.0 + float(i))), Color(1.0, 0.6, 0.2, 0.35 / float(i + 1)))
	for i in 6:
		var bx := foot.position.x + foot.size.x * (0.05 + 0.16 * float(i))
		var bhh := foot.size.y * (0.12 + 0.2 * _h(float(i), 21.0))
		draw_rect(Rect2(bx, foot.end.y - bhh, foot.size.x * 0.1, bhh), Color(0.03, 0.01, 0.01))
	draw_rect(foot, Color(1, 1, 1, 0.5), false, 1.0)
	var lfs := maxi(int(h * 0.05), 9)
	draw_rect(Rect2(foot.position + Vector2(6, 6), Vector2(lfs * 2.6, lfs * 1.3)), RED)
	_text(FONT, "LIVE", foot.position + Vector2(6 + lfs * 0.35, 6 + lfs * 1.05), lfs, Color.WHITE)

	# Headline block to the right.
	var hx := foot.end.x + w * 0.04
	var hw := r.end.x - hx - w * 0.03
	var hfs := _fit(headline, hw, int(h * 0.1))
	var words := headline.split(" ")
	var mid := words.size() / 2
	var l1 := " ".join(words.slice(0, mid))
	var l2 := " ".join(words.slice(mid))
	hfs = mini(_fit(l1, hw, int(h * 0.12)), _fit(l2, hw, int(h * 0.12)))
	_text(FONT, l1, Vector2(hx, foot.position.y + hfs), hfs, Color(1, 0.96, 0.92))
	_text(FONT, l2, Vector2(hx, foot.position.y + hfs * 2.1), hfs, Color(1, 0.96, 0.92))
	var sfs := _fit(subline, hw, int(h * 0.055))
	_text(FONT_MED, subline, Vector2(hx, foot.position.y + hfs * 2.1 + sfs * 1.8), sfs, Color(1.0, 0.55, 0.45))
	_text(FONT_MED, "21:52  ·  SENTINEL COMMAND", Vector2(hx, foot.end.y - 2), sfs, Color(1, 1, 1, 0.55))

	# Lower third + ticker.
	var lt := Rect2(Vector2(r.position.x, foot.end.y + h * 0.05), Vector2(w, h * 0.13))
	draw_rect(lt, Color(0.95, 0.92, 0.9))
	draw_rect(Rect2(lt.position, Vector2(w * 0.025, lt.size.y)), RED)
	var ltfs := _fit(lower_third, w * 0.92, int(lt.size.y * 0.55))
	_text(FONT, lower_third, lt.position + Vector2(w * 0.045, lt.size.y * 0.5 + ltfs * 0.36), ltfs, Color(0.1, 0.02, 0.02))
	var tk := Rect2(Vector2(r.position.x, lt.end.y), Vector2(w, r.end.y - lt.end.y))
	draw_rect(tk, Color(0.12, 0.02, 0.02))
	_tk_rect = tk
	if _mask == null:
		_mask = Node2D.new()
		_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		_mask.draw.connect(func() -> void: _mask.draw_rect(_tk_rect, Color.WHITE))
		var txt := Node2D.new()
		txt.draw.connect(func() -> void: _draw_ticker(txt))
		_mask.add_child(txt)
		add_child(_mask)
	_mask.queue_redraw()
	_mask.get_child(0).queue_redraw()


func _draw_ticker(n: Node2D) -> void:
	var tk := _tk_rect
	var tfs := int(tk.size.y * 0.5)
	var tlen := FONT_MED.get_string_size(ticker, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x
	var tx := tk.position.x - fposmod(_time * 90.0, tlen)
	while tx < tk.end.x:
		n.draw_string(FONT_MED, Vector2(tx, tk.position.y + tk.size.y * 0.5 + tfs * 0.36), ticker, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs, Color(1, 0.85, 0.8))
		tx += tlen


## Largest font size <= max_fs that fits `s` into width w.
func _fit(s: String, w: float, max_fs: int) -> int:
	var fs := max_fs
	while fs > 6 and FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		fs -= 1
	return fs
