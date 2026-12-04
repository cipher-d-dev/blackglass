class_name TrussBridge
extends Node2D
## The Maglev Line crossing the river (District 12): a steel through-truss
## over the train for `length` px. Top chord, verticals and diagonals in
## silhouette, behind the cars; nav lights on top. Visual only.

@export var length: float = 3200.0
@export var deck_y: float = 140.0
@export var top_y: float = -470.0
@export var panel: float = 320.0

const STEEL := Color(0.035, 0.03, 0.05)
const RIM := Color(1.0, 0.76, 0.6, 0.55)

var _t: float = 0.0


func _ready() -> void:
	z_index = -1


func _process(delta: float) -> void:
	_t += delta
	if OnScreen.check(self, length + 1200.0):
		queue_redraw()


func _draw() -> void:
	# A Pratt through-truss: sloped end posts, a flat top chord, verticals
	# at every panel point and diagonals leaning in toward the middle.
	var n := maxi(int(round(length / panel)), 4)
	var pw := length / n
	var bot := deck_y + 8.0
	var tops: Array[Vector2] = []
	var bots: Array[Vector2] = []
	for i in n + 1:
		bots.append(Vector2(i * pw, bot))
		tops.append(Vector2(i * pw, top_y))
	# Diagonals and verticals first, chords over them.
	for i in range(1, n):
		_member(bots[i], tops[i], 9.0)
	for i in range(1, n - 1):
		if i < n / 2:
			_member(tops[i], bots[i + 1], 7.0)
		else:
			_member(bots[i], tops[i + 1], 7.0)
		# Light counter-bracing in the middle panels.
		if absi(i - n / 2) <= 1:
			var a := tops[i] if i < n / 2 else bots[i]
			var b := bots[i + 1] if i < n / 2 else tops[i + 1]
			_member(Vector2(a.x, b.y), Vector2(b.x, a.y), 3.0)
	_member(bots[0], tops[1], 14.0)           # end posts
	_member(bots[n], tops[n - 1], 14.0)
	_member(tops[1], tops[n - 1], 16.0)       # top chord
	_member(bots[0] + Vector2(-20, 0), bots[n] + Vector2(20, 0), 14.0)   # bottom chord
	# Gusset plates with rivets at the top panel points.
	for i in range(1, n):
		var p := tops[i]
		draw_colored_polygon(PackedVector2Array([p + Vector2(-16, -9), p + Vector2(16, -9), p + Vector2(12, 22), p + Vector2(-12, 22)]), STEEL)
		for r in 3:
			draw_circle(p + Vector2(-8 + r * 8, 4), 1.6, Color(RIM, 0.5))
	# Portal strut across the entrance, carrying the name plate.
	var f := ThemeDB.fallback_font
	var plate := Rect2(pw * 0.55, top_y + 34, 320, 40)
	draw_rect(plate, STEEL)
	draw_rect(plate, RIM, false, 1.5)
	draw_string(f, plate.position + Vector2(14, 28), "HALCYON RIVER CROSSING", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.85, 0.7, 0.92))
	# Aircraft lights along the top chord.
	for i in range(2, n - 1, 3):
		var lp := tops[i] + Vector2(0, -16)
		var on := fmod(_t + i * 0.37, 1.6) < 0.25
		draw_line(tops[i] + Vector2(0, -9), lp, STEEL, 2.0)
		draw_circle(lp, 4.0, Color(1, 0.25, 0.2, 0.95 if on else 0.35))
		if on:
			draw_circle(lp, 14.0, Color(1, 0.25, 0.2, 0.18))


## One steel member: a solid bar with a lit upper edge and a dark lower one.
func _member(a: Vector2, b: Vector2, w: float) -> void:
	var d := (b - a).normalized()
	var nrm := Vector2(-d.y, d.x) * (w * 0.5)
	if nrm.y > 0.0:
		nrm = -nrm
	draw_colored_polygon(PackedVector2Array([a + nrm, b + nrm, b - nrm, a - nrm]), STEEL)
	draw_line(a + nrm, b + nrm, RIM, 1.5, true)
	draw_line(a - nrm, b - nrm, Color(0, 0, 0, 0.6), 1.0, true)
