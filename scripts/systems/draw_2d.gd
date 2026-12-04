class_name Draw2D
extends RefCounted
## Drop-in replacements for CanvasItem's draw_* calls that draw only plain
## triangles, so a whole item merges into one or two GPU draw calls.
##
## In Godot's Compatibility renderer every draw_circle, draw_colored_polygon,
## draw_polygon, draw_polyline and draw_arc is its own draw call, and the
## renderer starts a new batch each time the command type changes (rect,
## line, triangle). A Sentinel mid-stomp drew ~150 calls a frame this way;
## budget phone GPUs choke on that long before they run out of pixels.
## Three-point draw_primitive calls with no texture all merge, whatever their
## colours, so everything here is built from those.
##
## Signatures follow the CanvasItem methods with the item first:
##   draw_circle(p, r, c)  ->  Draw2D.circle(self, p, r, c)
## Lines are not antialiased (the `aa` arguments are accepted and ignored),
## and a width <= 0 means 1 unit, as close to Godot's hairline as matters.

static var _NO_UV := PackedVector2Array()


static func tri(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	ci.draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([col, col, col]), _NO_UV)


static func tri_colors(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	ci.draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([ca, cb, cc]), _NO_UV)


static func quad(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	tri(ci, a, b, c, col)
	tri(ci, a, c, d, col)


static func rect(ci: CanvasItem, r: Rect2, col: Color, filled: bool = true, width: float = -1.0, _aa: bool = false) -> void:
	r = r.abs()
	if filled:
		quad(ci, r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), col)
		return
	var w := width if width > 0.0 else 1.0
	var h := w * 0.5
	var p := r.position
	var e := r.end
	rect(ci, Rect2(p.x - h, p.y - h, r.size.x + w, w), col)
	rect(ci, Rect2(p.x - h, e.y - h, r.size.x + w, w), col)
	rect(ci, Rect2(p.x - h, p.y + h, w, r.size.y - w), col)
	rect(ci, Rect2(e.x - h, p.y + h, w, r.size.y - w), col)


static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, width: float = -1.0, _aa: bool = false) -> void:
	var d := b - a
	if d.length_squared() < 0.0001:
		return
	var n := d.normalized().orthogonal() * ((width if width > 0.0 else 1.0) * 0.5)
	quad(ci, a + n, b + n, b - n, a - n, col)


static func multiline(ci: CanvasItem, pts: PackedVector2Array, col: Color, width: float = -1.0, _aa: bool = false) -> void:
	for i in range(0, pts.size() - 1, 2):
		line(ci, pts[i], pts[i + 1], col, width)


## Segments overlap by half a width at each joint, so corners stay closed.
static func polyline(ci: CanvasItem, pts: PackedVector2Array, col: Color, width: float = -1.0, _aa: bool = false) -> void:
	var w := width if width > 0.0 else 1.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := b - a
		if d.length_squared() < 0.0001:
			continue
		var t := d.normalized() * (w * 0.5 if w > 2.0 else 0.0)
		line(ci, a - (t if i > 0 else Vector2.ZERO), b + (t if i < pts.size() - 2 else Vector2.ZERO), col, w)


static func _segments(r: float) -> int:
	return clampi(int(r * 0.45) + 6, 8, 32)


static func circle(ci: CanvasItem, c: Vector2, r: float, col: Color, filled: bool = true, width: float = -1.0, _aa: bool = false) -> void:
	if r <= 0.0:
		return
	if not filled:
		arc(ci, c, r, 0.0, TAU, _segments(r) + 1, col, width)
		return
	var n := _segments(r)
	var prev := c + Vector2(r, 0)
	for i in range(1, n + 1):
		var p := c + Vector2.from_angle(TAU * float(i) / float(n)) * r
		tri(ci, c, prev, p, col)
		prev = p


static func arc(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, points: int, col: Color, width: float = -1.0, _aa: bool = false) -> void:
	points = maxi(points, 2)
	var pts := PackedVector2Array()
	pts.resize(points)
	for i in points:
		pts[i] = c + Vector2.from_angle(lerpf(a0, a1, float(i) / float(points - 1))) * r
	polyline(ci, pts, col, width)


static func colored_polygon(ci: CanvasItem, pts: PackedVector2Array, col: Color, uvs: PackedVector2Array = PackedVector2Array(), texture: Texture2D = null) -> void:
	if texture != null or pts.size() < 3:
		if pts.size() >= 3:
			ci.draw_colored_polygon(pts, col, uvs, texture)
		return
	if pts.size() == 3:
		tri(ci, pts[0], pts[1], pts[2], col)
		return
	var idx := Geometry2D.triangulate_polygon(pts)
	if idx.is_empty():
		ci.draw_colored_polygon(pts, col)
		return
	for i in range(0, idx.size(), 3):
		tri(ci, pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]], col)


static func polygon(ci: CanvasItem, pts: PackedVector2Array, cols: PackedColorArray, uvs: PackedVector2Array = PackedVector2Array(), texture: Texture2D = null) -> void:
	if texture != null or pts.size() < 3 or cols.is_empty():
		if pts.size() >= 3:
			ci.draw_polygon(pts, cols, uvs, texture)
		return
	if cols.size() < pts.size():
		colored_polygon(ci, pts, cols[0])
		return
	var idx := Geometry2D.triangulate_polygon(pts)
	if idx.is_empty():
		ci.draw_polygon(pts, cols)
		return
	for i in range(0, idx.size(), 3):
		tri_colors(ci, pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]], cols[idx[i]], cols[idx[i + 1]], cols[idx[i + 2]])
