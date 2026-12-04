@tool
class_name YardCrane
extends Node2D
## Background dressing for the transit yards: a lattice tower crane, its
## jib, counterweight, cab, a hook cable and (optionally) a hanging
## container, with a blinking red light on top. Origin = foot of the mast.

@export var height: float = 900.0:
	set(v): height = v; queue_redraw()
@export var jib_right: float = 700.0:
	set(v): jib_right = v; queue_redraw()
@export var jib_left: float = 240.0:
	set(v): jib_left = v; queue_redraw()
@export var hook_x: float = 420.0:
	set(v): hook_x = v; queue_redraw()
@export var hook_len: float = 380.0:
	set(v): hook_len = v; queue_redraw()
@export var load_container: bool = true:
	set(v): load_container = v; queue_redraw()
@export var color: Color = Color(0.05, 0.05, 0.08):
	set(v): color = v; queue_redraw()
@export var light_color: Color = Color(1.0, 0.25, 0.18)

var _time: float = 0.0
var _blink: Node2D


func _ready() -> void:
	_blink = Node2D.new()
	_blink.draw.connect(_draw_blink)
	add_child(_blink, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	_time += delta
	if _blink != null and (Engine.is_editor_hint() or OnScreen.check(self, 400.0, Vector2(jib_right, height))):
		_blink.queue_redraw()


func _truss(a: Vector2, b: Vector2, depth: float, bay: float, w: float) -> void:
	# A straight lattice member from a to b, `depth` wide.
	var d := b - a
	var n := d.orthogonal().normalized() * depth
	Draw2D.line(self, a, b, color, w)
	Draw2D.line(self, a + n, b + n, color, w)
	var steps := maxi(int(d.length() / bay), 1)
	for i in steps:
		var p0 := a + d * float(i) / steps
		var p1 := a + d * float(i + 1) / steps
		Draw2D.line(self, p0, p1 + n, color, w * 0.6)
		Draw2D.line(self, p0 + n, p0, color, w * 0.6)


func _draw() -> void:
	var top := -height
	# Mast.
	_truss(Vector2(-14, 0), Vector2(-14, top), -28.0, 28.0, 3.0)
	Draw2D.rect(self, Rect2(-40, -14, 80, 14), color)  # Footing.
	# Jib (to the right) and counter-jib (left).
	_truss(Vector2(-jib_left, top), Vector2(jib_right, top), 20.0, 30.0, 2.5)
	Draw2D.rect(self, Rect2(-jib_left, top + 2, 70, 44), color)  # Counterweight.
	# Apex and tie cables.
	var apex := Vector2(0, top - 110)
	Draw2D.line(self, Vector2(-12, top), apex, color, 4.0)
	Draw2D.line(self, Vector2(12, top), apex, color, 4.0)
	Draw2D.line(self, apex, Vector2(jib_right * 0.7, top), color, 1.5)
	Draw2D.line(self, apex, Vector2(-jib_left + 20, top), color, 1.5)
	# Operator cab.
	Draw2D.rect(self, Rect2(14, top + 20, 46, 40), color)
	Draw2D.rect(self, Rect2(20, top + 27, 34, 14), Color(0.35, 0.3, 0.25, 0.35))
	# Trolley, cable, hook and load.
	Draw2D.rect(self, Rect2(hook_x - 14, top + 18, 28, 10), color)
	var hy := top + 28 + hook_len
	Draw2D.line(self, Vector2(hook_x - 4, top + 28), Vector2(hook_x - 4, hy), color, 1.5)
	Draw2D.line(self, Vector2(hook_x + 4, top + 28), Vector2(hook_x + 4, hy), color, 1.5)
	Draw2D.rect(self, Rect2(hook_x - 10, hy, 20, 16), color)
	if load_container:
		Draw2D.line(self, Vector2(hook_x, hy + 16), Vector2(hook_x - 90, hy + 60), color, 1.5)
		Draw2D.line(self, Vector2(hook_x, hy + 16), Vector2(hook_x + 90, hy + 60), color, 1.5)
		Draw2D.rect(self, Rect2(hook_x - 100, hy + 60, 200, 80), color)
		var x := hook_x - 92.0
		while x < hook_x + 96.0:
			Draw2D.line(self, Vector2(x, hy + 66), Vector2(x, hy + 134), color.lightened(0.04), 2.0)
			x += 9.0


func _draw_blink() -> void:
	var on := fmod(_time, 1.6) < 0.5
	for p in [Vector2(0, -height - 110), Vector2(jib_right - 6, -height - 4)]:
		if on:
			Draw2D.circle(_blink, p, 16.0, Color(light_color, 0.15))
		Draw2D.circle(_blink, p, 3.5, light_color if on else light_color.darkened(0.6))
