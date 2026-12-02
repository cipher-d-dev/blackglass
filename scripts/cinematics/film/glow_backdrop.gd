class_name GlowBackdrop
extends Node2D
## Full-frame lit backdrop for silhouette shots: vertical gradient, a soft
## glow (sun / fire / screen light) and optional light shafts. Silhouettes in
## front of it read as pure shapes.

@export var size: Vector2 = Vector2(1400, 800)
@export var top_color: Color = Color(0.05, 0.08, 0.14)
@export var bottom_color: Color = Color(0.5, 0.35, 0.2)
@export var glow_color: Color = Color(1.0, 0.8, 0.5, 0.6)
@export var glow_center: Vector2 = Vector2(0.5, 0.75)
@export var glow_radius: float = 520.0
@export var shafts: int = 0
@export var shaft_color: Color = Color(1, 1, 1, 0.05)


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([top_color, top_color, bottom_color, bottom_color]))
	var c := Vector2(w * glow_center.x, h * glow_center.y)
	for i in 7:
		var t := float(i) / 6.0
		draw_circle(c, glow_radius * lerpf(1.0, 0.12, t), Color(glow_color, glow_color.a * 0.14 * (0.3 + t)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in shafts:
		var x := rng.randf_range(0.1, 0.9) * w
		var wd := rng.randf_range(30.0, 90.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - wd * 0.2, 0), Vector2(x + wd * 0.2, 0), Vector2(x + wd + 120, h), Vector2(x - wd + 120, h)]), shaft_color)
