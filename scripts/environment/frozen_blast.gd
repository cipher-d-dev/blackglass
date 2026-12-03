class_name FrozenBlast
extends Node2D
## A memory SENTINEL keeps: the festival blast at the spire, frozen at the
## instant it went off and rendered as scan geometry. A white-hot faceted
## core, petals of fire as flat grey shards, debris and glass hanging in
## mid-air, the shock ring as a fine line, a broken piece of the spire
## crown. It glitches: every few seconds the whole memory slips a frame.
## Origin = the centre of the blast.

@export var radius: float = 420.0
@export var seed_value: int = 5
@export var ink: Color = Color(0.12, 0.12, 0.14)
@export var red: Color = Color(0.86, 0.12, 0.1)

var _time: float = 0.0
var _slip := Vector2.ZERO
var _next_slip: float = 2.0
var _slip_end: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _time > _next_slip:
		_slip = Vector2(randf_range(-10, 10), randf_range(-4, 4))
		_next_slip = _time + randf_range(2.0, 4.0)
		_slip_end = _time + 0.12
		queue_redraw()
	elif _slip != Vector2.ZERO and _time > _slip_end:
		_slip = Vector2.ZERO
		queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var o := _slip
	# Shock ring and its echoes.
	for i in 3:
		draw_arc(o, radius * (1.0 + i * 0.18), 0, TAU, 96, Color(ink, 0.18 - i * 0.05), 1.5, true)
	# Fire petals: long faceted shards fanning out, pale grey with an ink edge
	# and a red-hot inner edge.
	for i in 22:
		var a := TAU * i / 22.0 + rng.randf_range(-0.12, 0.12)
		var len := radius * rng.randf_range(0.45, 0.85)
		var wid := rng.randf_range(0.12, 0.22)
		var tip := o + Vector2.from_angle(a) * len
		var l := o + Vector2.from_angle(a - wid) * len * 0.45
		var r := o + Vector2.from_angle(a + wid) * len * 0.5
		var shade := rng.randf_range(0.55, 0.82)
		draw_colored_polygon(PackedVector2Array([o, l, tip, r]), Color(shade, shade * 0.99, shade * 0.97, 0.9))
		draw_polyline(PackedVector2Array([l, tip, r]), Color(ink, 0.5), 1.0)
		draw_line(o, o.lerp(tip, 0.4), Color(red, 0.45), 1.5)
	# White-hot core: nested facets.
	for k in 3:
		var pts := PackedVector2Array()
		var rr := radius * (0.26 - k * 0.07)
		for i in 9:
			pts.append(o + Vector2.from_angle(TAU * i / 9.0 + k * 0.3) * rr * rng.randf_range(0.8, 1.15))
		draw_colored_polygon(pts, Color(1, 1, 1, 1) if k > 0 else Color(1, 0.93, 0.9))
		pts.append(pts[0])
		draw_polyline(pts, Color(ink if k == 0 else red, 0.35), 1.0)
	# Hanging debris: concrete chunks, glass shards, a festival lantern.
	for i in 46:
		var a := rng.randf() * TAU
		var d := radius * sqrt(rng.randf_range(0.2, 1.4))
		var p := o + Vector2.from_angle(a) * d
		var s := rng.randf_range(4, 22)
		var rot := rng.randf() * TAU
		var pts := PackedVector2Array()
		var n := rng.randi_range(3, 5)
		for j in n:
			pts.append(p + Vector2.from_angle(rot + TAU * j / n) * s * rng.randf_range(0.6, 1.0))
		var glass := rng.randf() < 0.35
		draw_colored_polygon(pts, Color(1, 1, 1, 0.7) if glass else Color(ink, 0.85))
		if glass:
			pts.append(pts[0])
			draw_polyline(pts, Color(ink, 0.4), 1.0)
		# Motion streak toward the blast centre: frozen mid-flight.
		draw_line(p, p - Vector2.from_angle(a) * s * 2.5, Color(ink, 0.15), 1.0)
	# A piece of the spire crown, tumbling.
	var cp := o + Vector2(radius * 0.55, -radius * 0.6)
	var crown := PackedVector2Array([cp + Vector2(-50, 30), cp + Vector2(-10, -90), cp + Vector2(10, -90), cp + Vector2(56, 34), cp + Vector2(18, 20), cp + Vector2(-20, 24)])
	var xf := Transform2D(0.5, Vector2.ZERO)
	var rot_c := PackedVector2Array()
	for v in crown:
		rot_c.append(cp + xf.basis_xform(v - cp))
	draw_colored_polygon(rot_c, ink)
	draw_circle(cp + xf.basis_xform(Vector2(0, -60)), 4.0, Color(red, 0.9))
	# Timestamp tag: the memory's index.
	var f := CinematicUI.FONT_TYPE
	draw_string(f, o + Vector2(-radius * 0.9, radius * 0.95), "MEMORY 00:00:00.004  ·  UNITY FESTIVAL  ·  SPIRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(ink, 0.6))
