@tool
class_name Smokestack
extends Node2D
## Foundry chimney behind the play layer: a tapered stack with banding, a
## glowing mouth, and a slow plume of lit smoke drifting off with the wind.
## Origin = foot of the stack.

@export var height: float = 900.0:
	set(v): height = v; queue_redraw()
@export var width: float = 90.0:
	set(v): width = v; queue_redraw()
@export var color: Color = Color(0.06, 0.03, 0.03):
	set(v): color = v; queue_redraw()
@export var glow: Color = Color(1.0, 0.5, 0.2)
@export var smoke: Color = Color(0.35, 0.18, 0.14, 0.35)
@export var seed_value: int = 1

var _time: float = 0.0
var _fx: Node2D


func _ready() -> void:
	_fx = Node2D.new()
	_fx.draw.connect(_draw_fx)
	add_child(_fx, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	_time += delta
	if _fx != null and (Engine.is_editor_hint() or OnScreen.check(self, 600.0, Vector2(width, height))):
		_fx.queue_redraw()


func _draw() -> void:
	var tw := width * 0.72
	Draw2D.colored_polygon(self, PackedVector2Array([Vector2(-width * 0.5, 0), Vector2(width * 0.5, 0),
		Vector2(tw * 0.5, -height), Vector2(-tw * 0.5, -height)]), color)
	var y := -80.0
	while y > -height + 40.0:
		var k := -y / height
		var hw := lerpf(width, tw, k) * 0.5
		Draw2D.rect(self, Rect2(-hw - 2, y, hw * 2 + 4, 6), color.lightened(0.04))
		y -= 120.0
	Draw2D.rect(self, Rect2(-tw * 0.5 - 6, -height - 14, tw + 12, 14), color)
	# Service ladder.
	Draw2D.line(self, Vector2(tw * 0.18, -40), Vector2(tw * 0.18, -height + 20), color.lightened(0.06), 2.0)


func _draw_fx() -> void:
	var top := Vector2(0, -height - 14)
	var flick := 0.8 + 0.2 * sin(_time * 7.0 + float(seed_value))
	Draw2D.circle(_fx, top, width * 0.6, Color(glow, 0.12 * flick))
	Draw2D.rect(_fx, Rect2(-width * 0.36, -height - 16, width * 0.72, 4), Color(glow, 0.8 * flick))
	# Plume: puffs born at the mouth, growing and drifting right.
	for i in 12:
		var t := fposmod(_time * 0.12 + float(i) / 12.0 + float(seed_value) * 0.07, 1.0)
		var p := top + Vector2(t * 520.0 + sin(t * 6.0 + float(i)) * 20.0, -t * 260.0)
		var r := lerpf(width * 0.35, width * 1.6, t)
		var lit := Color(glow, 0.1 * (1.0 - t))
		Draw2D.circle(_fx, p, r, Color(smoke, smoke.a * sin(t * PI)))
		Draw2D.circle(_fx, p + Vector2(0, r * 0.3), r * 0.7, lit)
