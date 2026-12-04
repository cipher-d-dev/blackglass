class_name TrussBridge
extends Node2D
## The Maglev Line crossing the river (District 12): a steel through-truss
## over the train for `length` px. Top chord, verticals and diagonals in
## silhouette, behind the cars; nav lights on top. Visual only.

@export var length: float = 3200.0
@export var deck_y: float = 140.0
@export var top_y: float = -470.0
@export var panel: float = 320.0

const STEEL := Color(0.03, 0.03, 0.05)
const RIM := Color(1.0, 0.75, 0.6, 0.35)

var _t: float = 0.0


func _ready() -> void:
	z_index = -1


func _process(delta: float) -> void:
	_t += delta
	if OnScreen.check(self, length + 1200.0):
		queue_redraw()


func _draw() -> void:
	# The truss rises from the deck at each end.
	var n := int(length / panel)
	var pts_top := PackedVector2Array()
	for i in n + 1:
		var x := i * panel
		var k := minf(i, n - i)
		var y := top_y if k >= 1 else lerpf(deck_y, top_y, 0.35)
		pts_top.append(Vector2(x, y))
	for i in n:
		var a := pts_top[i]
		var b := pts_top[i + 1]
		draw_line(a, b, STEEL, 16.0)
		draw_line(a + Vector2(0, -7), b + Vector2(0, -7), RIM, 1.5)
		# Vertical and diagonal.
		draw_line(Vector2(a.x, deck_y), a, STEEL, 9.0)
		var d0 := Vector2(a.x, deck_y) if i % 2 == 0 else a
		var d1 := b if i % 2 == 0 else Vector2(b.x, deck_y)
		draw_line(d0, d1, STEEL, 8.0)
		draw_line(d0 + Vector2(-3, 0), d1 + Vector2(-3, 0), Color(RIM, 0.18), 1.0)
		# Cross bracing overhead.
		draw_line(a + Vector2(0, 30), b + Vector2(-panel * 0.5, 60), Color(STEEL, 0.8), 4.0)
	draw_line(Vector2(n * panel, deck_y), pts_top[n], STEEL, 9.0)
	draw_rect(Rect2(-20, deck_y - 6, length + 40, 18), STEEL)
	# Nav lights blinking along the top chord.
	for i in range(1, n, 3):
		var p := pts_top[i] + Vector2(0, -14)
		var on := fmod(_t + i * 0.37, 1.6) < 0.25
		draw_circle(p, 4.0, Color(1, 0.25, 0.2, 0.95 if on else 0.3))
		if on:
			draw_circle(p, 14.0, Color(1, 0.25, 0.2, 0.18))
	# A plate at the portal.
	var f := ThemeDB.fallback_font
	draw_rect(Rect2(panel * 0.5, top_y + 30, 300, 44), Color(0.02, 0.02, 0.03))
	draw_rect(Rect2(panel * 0.5, top_y + 30, 300, 44), RIM, false, 1.5)
	draw_string(f, Vector2(panel * 0.5 + 12, top_y + 60), "HALCYON RIVER CROSSING", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.85, 0.7, 0.9))
