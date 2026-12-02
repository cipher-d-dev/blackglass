class_name HandCloseup
extends Node2D
## Extreme close-up: Iris's hand (from the right) presses the device into
## Castro's hand (from the left); `progress` 0..1 drives the pass, then the
## device locks onto his wrist with a cyan surge. Silhouettes on a lit back.

@export var device_color: Color = Color(0.45, 0.92, 1.0)
var progress: float = 0.0:
	set(v): progress = clampf(v, 0.0, 1.0); queue_redraw()
var surge: float = 0.0:
	set(v): surge = v; queue_redraw()


func _hand(base: Vector2, dir: float, open: float, col: Color) -> void:
	# Forearm + palm + fingers as chunky silhouette shapes (dir: +1 from left).
	var wrist := base + Vector2(dir * 260, -30)
	draw_colored_polygon(PackedVector2Array([base + Vector2(0, -60), wrist + Vector2(0, -46), wrist + Vector2(0, 38), base + Vector2(0, 80)]), col)
	var palm := wrist + Vector2(dir * 60, -6)
	draw_circle(palm, 52.0, col)
	for f in 4:
		var ang := deg_to_rad(-30.0 + float(f) * 20.0) * dir
		var len := 62.0 + 10.0 * float(f % 2)
		var curl := lerpf(0.0, 0.9, 1.0 - open)
		var d := Vector2(dir, 0).rotated(ang + curl * dir)
		var p0 := palm + Vector2(dir * 34, -24 + float(f) * 16)
		var mid := p0 + d * len * 0.55
		var tip := mid + d.rotated(curl * 0.6 * dir) * len * 0.5
		draw_line(p0, mid, col, 24.0)
		draw_line(mid, tip, col, 20.0)
		draw_circle(mid, 12.0, col)
		draw_circle(tip, 10.0, col)
	draw_line(palm + Vector2(dir * 10, 36), palm + Vector2(dir * 60, 70), col, 24.0)  # thumb


func _draw() -> void:
	var black := Color(0.01, 0.012, 0.018)
	var rim := Color(1.0, 0.55, 0.3, 0.85)
	var t := progress
	# Rim pass first (offset up), then the black silhouette on top.
	_hand(Vector2(-520, 116), 1.0, 0.4 + 0.6 * t, rim)
	_hand(Vector2(520, 56 + 30.0 * t), -1.0, 1.0 - 0.7 * t, rim)
	_hand(Vector2(-520, 120), 1.0, 0.4 + 0.6 * t, black)                 # Castro, receiving
	_hand(Vector2(520, 60 + 30.0 * t), -1.0, 1.0 - 0.7 * t, black)        # Iris, giving
	var from := Vector2(170, 40)
	var to := Vector2(-190, 70)
	var p := from.lerp(to, ease(t, -2.0))
	var glow := device_color
	for i in 4:
		draw_circle(p, 40.0 + 30.0 * float(i) + 120.0 * surge, Color(glow, (0.08 + 0.1 * surge) / float(i + 1)))
	var dev := Rect2(p - Vector2(46, 14), Vector2(92, 28))
	draw_rect(dev, Color(0.04, 0.05, 0.07))
	draw_rect(Rect2(dev.position + Vector2(8, 11), Vector2(76, 6)), Color(glow, 0.95))
