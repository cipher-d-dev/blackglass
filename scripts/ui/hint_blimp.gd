class_name HintBlimp
extends Node2D
## Tutorial hints, shown on the side screen of one blimp in the sky instead
## of text floating over the world. There is only ever one blimp: when the
## next hint is due, the current one drifts back and up into the haze and
## fades, and only then the next one sails in from the distance.
##
## Hints are the HintLabel nodes in the level (group "hints"): their x is
## where the hint becomes due, their text is already worded for the input
## scheme. The labels themselves are hidden.
##
## Lives in the world behind the play layer (z -3), so buildings pass in
## front of it rather than text pasted over them.

const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-SemiBold.ttf")
const LEAD := 380.0      ## Hint becomes due this far before its x.
const LINGER := 1300.0   ## And is dropped this far past it.
const MIN_HOLD := 1.4    ## Seconds a hint stays up before it may leave.
## Where the blimp floats, relative to the camera centre (world px).
@export var anchor_offset: Vector2 = Vector2(130, -232)
@export var body_color: Color = Color(0.03, 0.04, 0.06)
@export var rim_color: Color = Color(0.6, 0.9, 1.0, 0.55)
@export var haze_color: Color = Color(0.55, 0.75, 0.9)

enum Phase { NONE, ENTER, HOLD, LEAVE }

var _hints: Array = []      # [x, HintLabel]
var _player: PlayerController
var _cur: int = -1
var _phase: Phase = Phase.NONE
var _t: float = 0.0         # Phase progress 0..1 (ENTER / LEAVE) or hold time.
var _time: float = 0.0
var _text: String = ""
var _pos: Vector2 = Vector2.ZERO
var _placed: bool = false


func _ready() -> void:
	z_index = -3
	_collect.call_deferred()


func _collect() -> void:
	_hints.clear()
	for n in get_tree().get_nodes_in_group(&"hints"):
		var l := n as HintLabel
		if l == null or not is_ancestor_of_level(l):
			continue
		l.visible = false
		_hints.append([l.global_position.x, l])
	_hints.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


func is_ancestor_of_level(n: Node) -> bool:
	return get_parent() != null and get_parent().is_ancestor_of(n)


func _want() -> int:
	if _player == null or not _player.input_enabled:
		return -1
	var px := _player.global_position.x
	var w := -1
	for i in _hints.size():
		# Labels re-word themselves when the control scheme changes; some
		# hints are empty for a scheme (e.g. RUN in Simple mode).
		if px >= float(_hints[i][0]) - LEAD and (_hints[i][1] as HintLabel).text.strip_edges() != "":
			w = i
	if w >= 0 and px > float(_hints[w][0]) + LINGER:
		w = -1
	return w


func _process(delta: float) -> void:
	_time += delta
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as PlayerController
		return
	var want := _want()
	match _phase:
		Phase.NONE:
			if want >= 0:
				_begin(want)
		Phase.ENTER:
			_t = minf(_t + delta / 1.2, 1.0)
			if _t >= 1.0:
				_phase = Phase.HOLD
				_t = 0.0
		Phase.HOLD:
			_t += delta
			if want != _cur and _t >= MIN_HOLD:
				_phase = Phase.LEAVE
				_t = 0.0
		Phase.LEAVE:
			_t = minf(_t + delta / 0.9, 1.0)
			if _t >= 1.0:
				_phase = Phase.NONE
				_cur = -1
	# Follow the camera lazily so it drifts like something in the sky.
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		var a := cam.get_screen_center_position() + anchor_offset / cam.zoom.x * 1.1
		if not _placed:
			_pos = a
			_placed = true
		_pos = _pos.lerp(a, 1.0 - exp(-2.6 * delta))
	queue_redraw()


func _begin(i: int) -> void:
	_cur = i
	_text = (_hints[i][1] as HintLabel).text
	_phase = Phase.ENTER
	_t = 0.0
	Audio.sfx(&"device_beep", null, -14.0)


func _draw() -> void:
	if _phase == Phase.NONE or _cur < 0:
		return
	# Arrival from far right and above (small, hazy); departure back and up.
	var k := 1.0
	var off := Vector2.ZERO
	var haze := 0.0
	if _phase == Phase.ENTER:
		var e := ease(_t, 0.35)
		k = lerpf(0.45, 1.0, e)
		off = Vector2(520, -120) * (1.0 - e)
		haze = 1.0 - e
	elif _phase == Phase.LEAVE:
		var e := ease(_t, 2.2)
		k = lerpf(1.0, 0.5, e)
		off = Vector2(-140, -170) * e
		haze = e
	var alpha := 1.0 - haze * haze
	var bob := Vector2(0, sin(_time * 0.9) * 6.0)
	draw_set_transform(_pos - global_position + off + bob, sin(_time * 0.6) * 0.015, Vector2.ONE * k)
	_draw_blimp(haze, alpha)
	draw_set_transform(Vector2.ZERO)


func _draw_blimp(haze: float, alpha: float) -> void:
	var fs := 20
	var tw := FONT.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var panel := Vector2(tw + 44.0, 42.0)
	var L := maxf(panel.x + 170.0, 340.0)
	var Hh := 96.0
	var body := body_color.lerp(haze_color, haze * 0.7)
	body.a = alpha
	# Searchlight from the gondola, faint.
	var g := Vector2(L * 0.05, Hh * 0.5 + 16.0)
	Draw2D.colored_polygon(self, PackedVector2Array([g + Vector2(-6, 8), g + Vector2(6, 8), g + Vector2(90, 420), g + Vector2(-60, 420)]),
		Color(0.8, 0.95, 1.0, 0.035 * alpha))
	# Envelope: blunt nose to the right, tapering tail.
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var n := 28
	for i in n + 1:
		var u := lerpf(-1.0, 1.0, float(i) / n)
		var r := Hh * 0.5 * sqrt(maxf(1.0 - u * u, 0.0))
		if u < 0.0:
			r *= 0.72 + 0.28 * (1.0 + u)
		top.append(Vector2(u * L * 0.5, -r))
		bot.append(Vector2(u * L * 0.5, r))
	var env := PackedVector2Array(top)
	for i in range(bot.size() - 1, -1, -1):
		env.append(bot[i])
	# Tail fins.
	var tx := -L * 0.5
	Draw2D.colored_polygon(self, PackedVector2Array([Vector2(tx + 10, -6), Vector2(tx + 70, -18), Vector2(tx + 40, -56), Vector2(tx - 4, -50)]), body)
	Draw2D.colored_polygon(self, PackedVector2Array([Vector2(tx + 10, 6), Vector2(tx + 70, 18), Vector2(tx + 40, 52), Vector2(tx - 4, 46)]), body)
	Draw2D.colored_polygon(self, env, body)
	# Shading: a lighter band along the top, rim light on the upper edge.
	var band := PackedVector2Array()
	for i in top.size():
		band.append(top[i])
	for i in range(top.size() - 1, -1, -1):
		band.append(top[i] * 0.55)
	Draw2D.colored_polygon(self, band, Color(1, 1, 1, 0.035 * alpha))
	Draw2D.polyline(self, top, Color(rim_color, rim_color.a * alpha), 2.0, true)
	# Seams.
	for i in range(1, 6):
		var x := lerpf(-L * 0.42, L * 0.42, float(i) / 6.0)
		Draw2D.line(self, Vector2(x, -Hh * 0.46), Vector2(x, Hh * 0.46), Color(1, 1, 1, 0.03 * alpha), 1.0)
	# Gondola with warm windows.
	var gr := Rect2(g + Vector2(-46, -18), Vector2(92, 22))
	Draw2D.line(self, Vector2(gr.position.x + 10, Hh * 0.45), gr.position + Vector2(14, 0), body, 2.0)
	Draw2D.line(self, Vector2(gr.end.x - 10, Hh * 0.45), Vector2(gr.end.x - 14, gr.position.y), body, 2.0)
	Draw2D.rect(self, gr, body)
	for i in 5:
		Draw2D.rect(self, Rect2(gr.position + Vector2(10 + i * 16, 6), Vector2(9, 6)), Color(1.0, 0.8, 0.55, 0.55 * alpha))
	# Tail propeller blur.
	var pc := Vector2(tx - 6, 0)
	var spin := absf(sin(_time * 30.0))
	Draw2D.line(self, pc + Vector2(0, -16 * spin), pc + Vector2(0, 16 * spin), Color(body, alpha * 0.8), 3.0)
	# Side screen with the hint.
	var pr := Rect2(Vector2(L * 0.04 - panel.x * 0.5, -panel.y * 0.5 - 4.0), panel)
	Draw2D.rect(self, pr.grow(3), Color(0.0, 0.0, 0.0, 0.6 * alpha))
	Draw2D.rect(self, pr, Color(0.02, 0.06, 0.09, 0.95 * alpha))
	for y in range(int(pr.position.y) + 2, int(pr.end.y), 3):
		Draw2D.line(self, Vector2(pr.position.x, y), Vector2(pr.end.x, y), Color(0.5, 0.9, 1.0, 0.03 * alpha), 1.0)
	Draw2D.rect(self, pr, Color(0.5, 0.92, 1.0, 0.55 * alpha), false, 1.5)
	var flick := 0.92 + 0.08 * sin(_time * 23.0)
	var base := Vector2(pr.position.x + 22.0, pr.get_center().y + fs * 0.36)
	draw_string(FONT, base, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.5, 0.92, 1.0, 0.25 * alpha))
	draw_string(FONT, base + Vector2(0, -0.5), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.88, 0.98, 1.0, flick * alpha))
	# Nav lights: red tail, green nose; a blinking white strobe underneath.
	var on := fmod(_time, 1.3) < 0.15
	Draw2D.circle(self, Vector2(L * 0.5 - 6, 0), 3.0, Color(0.4, 1.0, 0.5, 0.9 * alpha))
	Draw2D.circle(self, Vector2(tx + 40, -54), 3.0, Color(1.0, 0.3, 0.25, 0.9 * alpha))
	if on:
		Draw2D.circle(self, Vector2(0, Hh * 0.48), 10.0, Color(1, 1, 1, 0.25 * alpha))
		Draw2D.circle(self, Vector2(0, Hh * 0.48), 2.5, Color(1, 1, 1, alpha))
