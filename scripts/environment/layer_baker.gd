class_name LayerBaker
extends RefCounted
## Bakes a static procedural layer into one texture at load time.
##
## A backdrop layer drawn with thousands of rects, polygons, circles and
## lines is cached by Godot as a command list, but the GPU still gets it as
## hundreds of small draw calls every frame: the main cost on budget phones.
## Rendered once into an offscreen SubViewport and drawn as a texture, the
## same layer costs one or two draw calls and looks identical.
##
## `paint` is a Callable taking the CanvasItem to draw on (the same code the
## layer uses live). Returns [texture, offset, size] (offset = where the
## texture's top-left sits in the layer's own coordinates; size = its size
## there, in layer units), or [] if baking isn't
## possible (headless runs): the caller then keeps drawing live.

## Premultiplied blending: what a transparent viewport produces.
static var _material: CanvasItemMaterial


static func material() -> CanvasItemMaterial:
	if _material == null:
		_material = CanvasItemMaterial.new()
		_material.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return _material


## `res` < 1 bakes at reduced resolution (soft far layers): draw the
## result with draw_texture_rect at the returned size, not the texture's.
static func bake(host: Node, region: Rect2, paint: Callable, res: float = 1.0) -> Array:
	if DisplayServer.get_name() == "headless" or not host.is_inside_tree():
		return []
	var vp := SubViewport.new()
	vp.size = Vector2i(ceili(region.size.x * res), ceili(region.size.y * res))
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.msaa_2d = Viewport.MSAA_DISABLED
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c := Node2D.new()
	c.position = -region.position * res
	c.scale = Vector2.ONE * res
	c.draw.connect(func() -> void: paint.call(c))
	vp.add_child(c)
	host.add_child(vp)
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image() if is_instance_valid(vp) else null
	if is_instance_valid(vp):
		vp.queue_free()
	if img == null or img.is_empty():
		return []
	var used := img.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return []
	img = img.get_region(used)
	return [ImageTexture.create_from_image(img), region.position + Vector2(used.position) / res, Vector2(used.size) / res]
