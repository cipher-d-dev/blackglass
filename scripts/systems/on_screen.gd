class_name OnScreen
extends RefCounted
## Cheap "is this roughly on screen?" test for decorative redraws: skip
## animating things the camera can't see. `size` = the node's local extent
## (default: treat it as a point), `margin` in screen pixels.

static func check(node: CanvasItem, margin: float = 300.0, size: Vector2 = Vector2.ZERO) -> bool:
	if not node.is_inside_tree():
		return false
	var vp := node.get_viewport()
	var xf := node.get_global_transform_with_canvas()
	var r := Rect2(xf.origin, Vector2.ZERO).expand(xf * size) if size != Vector2.ZERO else Rect2(xf.origin, Vector2.ZERO)
	return vp.get_visible_rect().grow(margin).intersects(r.grow(1.0))
