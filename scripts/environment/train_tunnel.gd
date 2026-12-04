class_name TrainTunnel
extends Node2D
## A tunnel on the Maglev Line (District 12). From this node's x for
## `length` px: a concrete portal at each end, a low ceiling (solid: a jump
## inside hits it), and a dim interior where wall lamps stream past at the
## train's speed. The interior is lit just enough that black silhouettes
## still read against it.

@export var length: float = 2400.0
@export var ceiling_y: float = -400.0
@export var floor_y: float = 140.0
@export var speed: float = 1500.0
@export var lamp_step: float = 300.0

const WALL := Color(0.16, 0.14, 0.2)
const WALL_DARK := Color(0.09, 0.08, 0.12)
const CONCRETE := Color(0.05, 0.05, 0.07)
const EDGE := Color(1.0, 0.78, 0.62, 0.45)
const LAMP := Color(1.0, 0.82, 0.55)

var _offset: float = 0.0


func _ready() -> void:
	z_index = -1
	var body := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(length + 80.0, 60.0)
	cs.shape = r
	cs.position = Vector2(length * 0.5, ceiling_y - 30.0)
	body.add_child(cs)
	add_child(body)


func _process(delta: float) -> void:
	_offset = fmod(_offset + speed * delta, lamp_step)
	if OnScreen.check(self, length + 1400.0):
		queue_redraw()


func _draw() -> void:
	var h := floor_y - ceiling_y
	# Interior: back wall with a darker band low down, light pools under lamps.
	draw_rect(Rect2(0, ceiling_y, length, h), WALL)
	draw_rect(Rect2(0, ceiling_y + h * 0.62, length, h * 0.38), WALL_DARK)
	var x := -_offset
	while x < length:
		if x > 0.0:
			var at := Vector2(x, ceiling_y + 46.0)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-10, 4), at + Vector2(10, 4), at + Vector2(90, h - 50), at + Vector2(-90, h - 50)]),
				Color(LAMP, 0.07))
			draw_rect(Rect2(at + Vector2(-12, -3), Vector2(24, 7)), Color(LAMP, 0.95))
			draw_circle(at, 22.0, Color(LAMP, 0.12))
		x += lamp_step
	# Cable trays and a running strip, sliding back.
	for k in 2:
		var y := ceiling_y + 90.0 + k * 26.0
		draw_line(Vector2(0, y), Vector2(length, y), Color(0, 0, 0, 0.35), 3.0)
	var sx := -fmod(_offset * 1.0, 120.0)
	while sx < length:
		if sx > 0.0:
			draw_line(Vector2(sx, ceiling_y + h * 0.62), Vector2(sx + 40, ceiling_y + h * 0.62), Color(1, 0.5, 0.3, 0.35), 2.0)
		sx += 120.0
	# The ceiling slab (and the ground mass above it), the portals.
	draw_rect(Rect2(-60, ceiling_y - 1600, length + 120, 1600), CONCRETE)
	draw_line(Vector2(-60, ceiling_y), Vector2(length + 60, ceiling_y), EDGE, 2.0)
	for px: float in [0.0, length]:
		var side := -1.0 if px == 0.0 else 1.0
		var face := Rect2(px + (side * 60.0 if side < 0 else 0.0), ceiling_y - 1600, 60, 1600 + 70)
		draw_rect(face, CONCRETE)
		draw_line(Vector2(px + side * 60.0, ceiling_y - 1600), Vector2(px + side * 60.0, ceiling_y + 70), EDGE, 2.0)
		# Hazard chevrons over the mouth.
		for i in 6:
			var cx := px + side * 30.0
			var cy := ceiling_y - 30.0 - i * 22.0
			draw_line(Vector2(cx - 22, cy), Vector2(cx, cy - 10), Color(1, 0.7, 0.2, 0.5), 3.0)
			draw_line(Vector2(cx, cy - 10), Vector2(cx + 22, cy), Color(1, 0.7, 0.2, 0.5), 3.0)
	# A name plate over the entrance.
	var f := ThemeDB.fallback_font
	draw_rect(Rect2(-40, ceiling_y - 150, 360, 50), Color(0.02, 0.02, 0.03))
	draw_rect(Rect2(-40, ceiling_y - 150, 360, 50), EDGE, false, 1.5)
	draw_string(f, Vector2(-30, ceiling_y - 116), "SPIRE CUT · TUNNEL 3", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.85, 0.7, 0.9))
