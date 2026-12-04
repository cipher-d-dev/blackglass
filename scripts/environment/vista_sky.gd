@tool
class_name VistaSky
extends Node2D
## Soft, luminous sky for the painted look: a multi-stop gradient, a glow
## at the horizon, long haze bands and diagonal light shafts (additive).

@export var size: Vector2 = Vector2(1280, 720)
@export var top_color: Color = Color("08234a")
@export var mid_color: Color = Color("1a5a92")
@export var horizon_color: Color = Color("74cfee")
@export_range(0.0, 1.0) var horizon_y: float = 0.78
@export var glow_color: Color = Color("bff0ff")
@export_range(0.0, 1.0) var glow_x: float = 0.55
## Distant SENTINEL / fire tint on one side of the horizon (alpha 0 = none).
@export var alarm_color: Color = Color(1.0, 0.3, 0.25, 0.0)
@export var shaft_color: Color = Color(0.75, 0.95, 1.0, 0.07)
@export var shafts: int = 4
@export var seed_value: int = 3

var _shafts: Node2D


func _ready() -> void:
	_shafts = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_shafts.material = mat
	_shafts.draw.connect(_draw_shafts)
	add_child(_shafts, false, Node.INTERNAL_MODE_BACK)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var hy := h * horizon_y
	var my := hy * 0.55
	_band(0.0, my, top_color, mid_color)
	_band(my, hy, mid_color, horizon_color)
	_band(hy, h, horizon_color, horizon_color.lightened(0.1))
	# Horizon glow: stacked soft ellipses.
	var c := Vector2(w * glow_x, hy)
	for i in 8:
		var k := 1.0 - float(i) / 8.0
		_ellipse(c, Vector2(w * 0.65 * k, h * 0.32 * k), Color(glow_color, 0.05))
	if alarm_color.a > 0.0:
		for i in 6:
			var k := 1.0 - float(i) / 6.0
			_ellipse(Vector2(w * 0.12, hy), Vector2(w * 0.35 * k, h * 0.2 * k), Color(alarm_color, alarm_color.a * 0.12))
	# Long thin haze bands.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 5:
		var y := rng.randf_range(hy * 0.35, hy * 0.95)
		var x := rng.randf_range(-w * 0.2, w * 0.6)
		_ellipse(Vector2(x + w * 0.3, y), Vector2(rng.randf_range(w * 0.25, w * 0.5), rng.randf_range(5, 14)), Color(glow_color, 0.05))


func _draw_shafts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 11
	var w := size.x
	var h := size.y
	for i in shafts:
		var x0 := rng.randf_range(-w * 0.1, w * 0.9)
		var wid := rng.randf_range(40.0, 140.0)
		var lean := rng.randf_range(0.35, 0.6) * h
		var c0 := shaft_color
		var c1 := Color(shaft_color, 0.0)
		Draw2D.polygon(_shafts, PackedVector2Array([Vector2(x0, -10), Vector2(x0 + wid, -10),
			Vector2(x0 + wid + lean, h), Vector2(x0 + lean, h)]), PackedColorArray([c0, c0, c1, c1]))


func _band(y0: float, y1: float, a: Color, b: Color) -> void:
	var w := size.x
	Draw2D.polygon(self, PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)]),
		PackedColorArray([a, a, b, b]))


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 32:
		var a := TAU * float(k) / 32.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	Draw2D.colored_polygon(self, pts, col)
