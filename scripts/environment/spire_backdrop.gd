@tool
class_name SpireBackdrop
extends Node2D
## The central spire, looming over Level 3: a tapering tower of light bands
## with a crown, an antenna and pulsing red beacons, and slow search beams.
## Origin = foot of the tower (put it in a slow Parallax2D layer).

@export var height: float = 1500.0:
	set(v): height = v; queue_redraw()
@export var base_width: float = 360.0:
	set(v): base_width = v; queue_redraw()
@export var top_width: float = 120.0:
	set(v): top_width = v; queue_redraw()
@export var body_color: Color = Color(0.09, 0.05, 0.1):
	set(v): body_color = v; queue_redraw()
@export var band_color: Color = Color(1.0, 0.55, 0.5, 0.35):
	set(v): band_color = v; queue_redraw()
@export var beacon_color: Color = Color(1.0, 0.25, 0.2)

var _time: float = 0.0
var _fx: Node2D


func _ready() -> void:
	_fx = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fx.material = mat
	_fx.draw.connect(_draw_fx)
	add_child(_fx, false, Node.INTERNAL_MODE_BACK)


func _process(delta: float) -> void:
	_time += delta
	if _fx != null:
		_fx.queue_redraw()


func _half(y: float) -> float:
	# Half width at height y (0 = base, -height = crown): a gentle taper.
	var k := clampf(-y / height, 0.0, 1.0)
	return lerpf(base_width, top_width, pow(k, 0.8)) * 0.5


func _draw() -> void:
	var pts := PackedVector2Array()
	var n := 16
	for i in n + 1:
		var y := -height * float(i) / n
		pts.append(Vector2(-_half(y), y))
	for i in range(n, -1, -1):
		var y := -height * float(i) / n
		pts.append(Vector2(_half(y), y))
	pts.append(Vector2(base_width * 0.5, 400))
	pts.append(Vector2(-base_width * 0.5, 400))
	Draw2D.colored_polygon(self, pts, body_color)
	# Rim light down both edges, so the silhouette reads against the city.
	var rim := PackedVector2Array()
	for i in n + 1:
		var y := -height * float(i) / n
		rim.append(Vector2(-_half(y), y))
	Draw2D.polyline(self, rim, Color(band_color, 0.9), 2.5)
	for i in rim.size():
		rim[i].x = -rim[i].x
	Draw2D.polyline(self, rim, Color(band_color, 0.9), 2.5)
	# Light bands: thin horizontal lines that get denser near the crown.
	var y := -60.0
	var step := 70.0
	while y > -height + 40.0:
		var hw := _half(y)
		Draw2D.line(self, Vector2(-hw + 6, y), Vector2(hw - 6, y), band_color, 2.0)
		y -= step
		step = maxf(step * 0.93, 26.0)
	# Vertical fins.
	for fx in [-0.55, 0.0, 0.55]:
		Draw2D.line(self, Vector2(fx * base_width * 0.5, 0), Vector2(fx * top_width * 0.5, -height), Color(band_color, 0.25), 2.0)
	# Crown and antenna.
	var cy := -height
	Draw2D.rect(self, Rect2(-top_width * 0.8, cy - 30, top_width * 1.6, 30), body_color)
	Draw2D.line(self, Vector2(-top_width * 0.8, cy - 30), Vector2(top_width * 0.8, cy - 30), band_color, 2.0)
	Draw2D.colored_polygon(self, PackedVector2Array([Vector2(-top_width * 0.4, cy - 30), Vector2(top_width * 0.4, cy - 30),
		Vector2(8, cy - 160), Vector2(-8, cy - 160)]), body_color)
	Draw2D.line(self, Vector2(0, cy - 160), Vector2(0, cy - 420), body_color, 5.0)


func _draw_fx() -> void:
	var cy := -height
	# Search beams sweeping from the crown.
	for i in 2:
		var a := -PI * 0.5 + sin(_time * 0.35 + float(i) * 2.1) * 0.9
		var o := Vector2(0, cy - 40)
		var d := Vector2.from_angle(a)
		var nrm := d.orthogonal()
		var far := o + d * 2200.0
		Draw2D.colored_polygon(_fx, PackedVector2Array([o, far + nrm * 160.0, far - nrm * 160.0]),
			Color(band_color.r, band_color.g, band_color.b, 0.05))
	# Pulsing beacons up the antenna and on the crown corners.
	var pulse := 0.5 + 0.5 * sin(_time * 3.0)
	for p in [Vector2(0, cy - 420), Vector2(0, cy - 300), Vector2(-top_width * 0.8, cy - 30), Vector2(top_width * 0.8, cy - 30)]:
		Draw2D.circle(_fx, p, 26.0 * (0.6 + pulse * 0.6), Color(beacon_color, 0.12))
		Draw2D.circle(_fx, p, 4.0, Color(beacon_color, 0.6 + 0.4 * pulse))
