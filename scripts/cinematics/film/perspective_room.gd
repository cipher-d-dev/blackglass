class_name PerspectiveRoom
extends Node2D
## A one-point-perspective interior: a bright back window (city fire or sky),
## side walls with server racks and light strips converging on a vanishing
## point, a glossy floor that reflects the window. Graphic and backlit, so
## characters in front read as silhouettes.

@export var size: Vector2 = Vector2(1280, 720)
## Back wall rectangle (the window), in local pixels.
@export var back: Rect2 = Rect2(420, 170, 440, 300)
@export var wall_color: Color = Color(0.03, 0.04, 0.06)
@export var window_top: Color = Color(0.55, 0.25, 0.18)
@export var window_bottom: Color = Color(1.0, 0.55, 0.3)
@export var strip_color: Color = Color(0.45, 0.9, 1.0, 0.8)
@export var mullions: int = 4
## 0..1 red searchlight sweeping across the window (animated by the film).
var alarm: float = 0.0:
	set(v): alarm = v; queue_redraw()
var sweep: float = 0.0:
	set(v): sweep = v; queue_redraw()
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var b := back
	# Ceiling, floor and side walls as quads converging on the back window.
	var tl := Vector2.ZERO; var tr := Vector2(w, 0); var bl := Vector2(0, h); var br := Vector2(w, h)
	draw_colored_polygon(PackedVector2Array([tl, tr, Vector2(b.end.x, b.position.y), b.position]), wall_color.lightened(0.03))
	draw_colored_polygon(PackedVector2Array([tl, b.position, Vector2(b.position.x, b.end.y), bl]), wall_color)
	draw_colored_polygon(PackedVector2Array([tr, br, b.end, Vector2(b.end.x, b.position.y)]), wall_color)
	# Window: bright gradient city glow with a skyline cut-out.
	draw_polygon(PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]),
		PackedColorArray([window_top, window_top, window_bottom, window_bottom]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var x := b.position.x
	while x < b.end.x:
		var bw := rng.randf_range(14.0, 40.0)
		var bh := rng.randf_range(0.2, 0.75) * b.size.y
		draw_rect(Rect2(x, b.end.y - bh, minf(bw, b.end.x - x), bh), Color(0.12, 0.06, 0.06, 0.85))
		x += bw + rng.randf_range(0.0, 6.0)
	for i in range(1, mullions):
		var mx := b.position.x + b.size.x * float(i) / float(mullions)
		draw_rect(Rect2(mx - 2, b.position.y, 4, b.size.y), Color(0.02, 0.02, 0.03))
	draw_rect(Rect2(b.position.x, b.position.y + b.size.y * 0.5 - 2, b.size.x, 3), Color(0.02, 0.02, 0.03))
	# Red searchlight sweeping through the window.
	if alarm > 0.0:
		var sx := lerpf(b.position.x - 200.0, b.end.x + 200.0, sweep)
		draw_colored_polygon(PackedVector2Array([Vector2(sx - 40, b.position.y), Vector2(sx + 40, b.position.y), Vector2(sx * 0.4 + w * 0.6 + 260, h), Vector2(sx * 0.4 + w * 0.6 - 260, h)]), Color(1.0, 0.2, 0.12, 0.28 * alarm))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.05, 0.03, 0.18 * alarm))
	# Server racks along both walls (tall dark slabs in perspective) with lights.
	for side in [-1.0, 1.0]:
		for k in 5:
			var t0 := float(k) / 5.0
			var t1 := t0 + 0.12
			var x0 := lerpf(0.0 if side < 0 else w, b.position.x if side < 0 else b.end.x, t0)
			var x1 := lerpf(0.0 if side < 0 else w, b.position.x if side < 0 else b.end.x, t1)
			var top0 := lerpf(0.0, b.position.y, t0) + 40.0 * (1.0 - t0)
			var top1 := lerpf(0.0, b.position.y, t1) + 40.0 * (1.0 - t1)
			var bot0 := lerpf(h, b.end.y, t0)
			var bot1 := lerpf(h, b.end.y, t1)
			draw_colored_polygon(PackedVector2Array([Vector2(x0, top0), Vector2(x1, top1), Vector2(x1, bot1), Vector2(x0, bot0)]), Color(0.015, 0.02, 0.03))
			for l in 6:
				var ly := lerpf(top0, bot0, 0.15 + 0.12 * float(l))
				if sin(_time * (3.0 + float(l)) + float(k * 7 + l)) > -0.2:
					draw_rect(Rect2(lerpf(x0, x1, 0.3), ly, maxf(2.0, absf(x1 - x0) * 0.25), 2.0 + 3.0 * (1.0 - t0)), Color(strip_color, 0.7))
	# Ceiling light strips converging.
	for k in 3:
		var t := 0.2 + 0.25 * float(k)
		draw_line(Vector2(lerpf(0, b.position.x, t), lerpf(0, b.position.y, t)), Vector2(lerpf(w, b.end.x, t), lerpf(0, b.position.y, t)), Color(strip_color, 0.35), 2.0)
	# Glossy floor: reflection of the window.
	var refl := Rect2(b.position.x, b.end.y, b.size.x, (h - b.end.y) * 0.9)
	draw_polygon(PackedVector2Array([refl.position, Vector2(refl.end.x, refl.position.y), Vector2(refl.end.x + 200, refl.end.y), Vector2(refl.position.x - 200, refl.end.y)]),
		PackedColorArray([Color(window_bottom, 0.35), Color(window_bottom, 0.35), Color(window_bottom, 0.0), Color(window_bottom, 0.0)]))
