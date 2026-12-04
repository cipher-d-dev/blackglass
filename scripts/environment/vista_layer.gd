@tool
class_name VistaLayer
extends Node2D
## Painted-style city layer (the "illustrated backdrop" look):
## - buildings with a lit front face, a shaded side face and a bright top edge
## - varied shapes: slabs, cylinders, wedges, stepped towers
## - glowing window bands with soft halos
## - rooftop clutter: dishes, AC units, tanks on legs, huts, antennas
## - haze by depth: further layers fade toward the haze colour, and fog
##   rises from the base.
## Static, so at runtime it is baked into one texture (one draw call).

@export var width: float = 1800.0
@export var base_y: float = 600.0
@export var seed_value: int = 1
## 0 = near, 1 = far. Mixes every colour toward `haze_color`.
@export_range(0.0, 1.0) var depth: float = 0.5
@export var height_range: Vector2 = Vector2(200, 420)
@export var width_range: Vector2 = Vector2(120, 260)
@export var gap_range: Vector2 = Vector2(10, 60)
@export var face_color: Color = Color("2c6da4")
@export var shade_color: Color = Color("1b4c7e")
@export var edge_color: Color = Color("a8e6ff")
@export var haze_color: Color = Color("7fd0ec")
@export var window_dark: Color = Color("1a4673")
@export var window_lit: Color = Color("e6f9ff")
@export var glow_color: Color = Color("7fdcff")
@export var accent_red: Color = Color("ff4636")
@export_range(0.0, 1.0) var lit_ratio: float = 0.3
## Storey height in px; smaller for far layers.
@export var floor_h: float = 24.0
## Amount of rooftop clutter, 0..1.
@export_range(0.0, 1.0) var detail: float = 1.0
@export var fog_height: float = 160.0
@export_range(0.0, 1.0) var fog_alpha: float = 0.8
## Chance a tower is a cylinder / wedge / stepped (rest are slabs).
@export var shape_mix: Vector3 = Vector3(0.18, 0.18, 0.14)
## Billboards on poles (texts cycle through `billboard_texts`).
@export var billboards: int = 0
@export var billboard_texts: PackedStringArray = PackedStringArray(["BLACKOUT PROTOCOL", "UNITY FESTIVAL"])
@export var bake: bool = true
## The Undercity: trees on the roofs, vines down the towers.
@export var overgrown: bool = false
@export var foliage_color: Color = Color("1f4a3c")

var _static_only: bool = false
var _baked: Texture2D
var _baked_offset: Vector2
const BAKE_MARGIN := 120.0


func _ready() -> void:
	if bake and not _static_only and not Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		_bake.call_deferred()


func _bake() -> void:
	var top := base_y - height_range.y - 220.0
	var vp_size := Vector2i(int(width + BAKE_MARGIN * 2.0), int(base_y + 8.0 - top))
	if vp_size.x > 8192 or vp_size.y > 8192 or vp_size.y <= 0:
		return
	var vp := SubViewport.new()
	vp.size = vp_size
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var copy := VistaLayer.new()
	copy._static_only = true
	copy.bake = false
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.usage & PROPERTY_USAGE_STORAGE:
			copy.set(p.name, get(p.name))
	copy.bake = false
	copy.position = Vector2(BAKE_MARGIN, -top)
	vp.add_child(copy)
	add_child(vp, false, Node.INTERNAL_MODE_BACK)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return
	_baked = ImageTexture.create_from_image(img)
	_baked_offset = Vector2(-BAKE_MARGIN, top)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = mat
	queue_redraw()


## Colour pushed into the haze by this layer's depth.
func _h(c: Color, extra: float = 0.0) -> Color:
	var k := clampf(depth * 0.78 + extra, 0.0, 1.0)
	var out := c.lerp(haze_color, k)
	out.a = c.a
	return out


func _draw() -> void:
	if _baked != null:
		draw_texture(_baked, _baked_offset)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := rng.randf_range(-40.0, 20.0)
	var boards_left := billboards
	var board_every := width / float(maxi(billboards, 1))
	var next_board := board_every * 0.45
	while x < width:
		var w := rng.randf_range(width_range.x, width_range.y)
		var h := rng.randf_range(height_range.x, height_range.y)
		var r := rng.randf()
		if r < shape_mix.x:
			_cylinder(rng, x, w * 0.8, h)
		elif r < shape_mix.x + shape_mix.y:
			_slab(rng, x, w, h, true)
		elif r < shape_mix.x + shape_mix.y + shape_mix.z:
			var lower := h * rng.randf_range(0.5, 0.7)
			_slab(rng, x, w, lower, false)
			var uw := w * rng.randf_range(0.45, 0.7)
			_slab(rng, x + (w - uw) * rng.randf_range(0.2, 0.8), uw, h, false, base_y - lower)
		else:
			_slab(rng, x, w, h, false)
		if boards_left > 0 and x > next_board:
			_billboard(rng, x + w * 0.5, base_y - h, billboards - boards_left)
			boards_left -= 1
			next_board += board_every
		x += w + rng.randf_range(gap_range.x, gap_range.y)
	# Fog rising from the base.
	var fog_top := base_y - fog_height
	var hz := Color(haze_color, 0.0)
	var hz2 := Color(haze_color, fog_alpha)
	draw_polygon(PackedVector2Array([Vector2(-BAKE_MARGIN, fog_top), Vector2(width + BAKE_MARGIN, fog_top),
		Vector2(width + BAKE_MARGIN, base_y + 4), Vector2(-BAKE_MARGIN, base_y + 4)]),
		PackedColorArray([hz, hz, hz2, hz2]))


# --- Building shapes -------------------------------------------------------

func _slab(rng: RandomNumberGenerator, x: float, w: float, h: float, wedge: bool, bottom: float = -1.0) -> void:
	var base := base_y if bottom < 0.0 else bottom
	var top := base_y - h
	var sw := w * rng.randf_range(0.12, 0.3)
	var slope := w * rng.randf_range(0.25, 0.6) if wedge else 0.0
	var face_top := _h(face_color.lightened(0.1))
	var face_bot := _h(face_color)
	# Shaded side face (light comes from the left).
	var side := PackedVector2Array([Vector2(x + w, top), Vector2(x + w + sw, top + sw * 0.18 + (slope * 0.2 if wedge else 0.0)),
		Vector2(x + w + sw, base), Vector2(x + w, base)])
	draw_polygon(side, PackedColorArray([_h(shade_color.lightened(0.05)), _h(shade_color.lightened(0.05)), _h(shade_color), _h(shade_color)]))
	# Lit front face; a wedge slopes down toward the left.
	var front := PackedVector2Array([Vector2(x, top + slope), Vector2(x + w, top), Vector2(x + w, base), Vector2(x, base)])
	draw_polygon(front, PackedColorArray([face_top, face_top, face_bot, face_bot]))
	# Window bands.
	var inset := clampf(w * 0.06, 4.0, 12.0)
	var y := top + slope + floor_h * 0.9
	var seg := clampf(floor_h * 1.8, 16.0, 70.0)
	var band_h := floor_h * 0.42
	var strip := rng.randf() < 0.3 and w > 90.0
	var strip_x := x + w * rng.randf_range(0.35, 0.6)
	while y < base - floor_h * 0.6:
		draw_rect(Rect2(x + inset, y, w - inset * 2.0, band_h), _h(window_dark))
		draw_rect(Rect2(x + w + 2.0, y + 2.0, sw - 4.0, band_h), _h(window_dark.darkened(0.25)))
		var sx := x + inset
		while sx < x + w - inset - 4.0:
			var sw2 := minf(seg, x + w - inset - sx)
			if rng.randf() < lit_ratio:
				_lit(Rect2(sx + 1.0, y + 1.0, sw2 - 2.0, band_h - 2.0))
			elif sw2 > 6.0:
				draw_rect(Rect2(sx + sw2 - 1.0, y, 1.0, band_h), _h(face_color.lightened(0.05)))
			sx += sw2
		y += floor_h
	if strip:
		# A vertical light strip down a recess (stair core).
		draw_rect(Rect2(strip_x - 5.0, top + slope + 6.0, 10.0, h - slope - 6.0), _h(shade_color))
		var dy := top + slope + floor_h
		while dy < base - floor_h:
			if rng.randf() < 0.8:
				_lit(Rect2(strip_x - 2.0, dy, 4.0, floor_h * 0.55))
			dy += floor_h
	# Bright top edge and left edge (sky light), a ledge line.
	draw_line(Vector2(x, top + slope), Vector2(x + w, top), _h(edge_color), 2.0)
	draw_line(Vector2(x + 1, top + slope), Vector2(x + 1, base), _h(Color(edge_color, 0.35)), 1.5)
	draw_line(Vector2(x + w, top), Vector2(x + w + sw, top + sw * 0.18 + (slope * 0.2 if wedge else 0.0)), _h(edge_color.darkened(0.2)), 1.5)
	if overgrown:
		_overgrowth(rng, x, w, h, top + slope * 0.5, base)
	elif not wedge and rng.randf() < detail:
		_roof_clutter(rng, x, w, top)


func _cylinder(rng: RandomNumberGenerator, x: float, w: float, h: float) -> void:
	var top := base_y - h
	var n := 12
	var cap := w * 0.12
	var lit_c := face_color.lightened(0.16)
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var c0 := _cyl_col(t0, lit_c)
		var c1 := _cyl_col(t1, lit_c)
		draw_polygon(PackedVector2Array([Vector2(x + w * t0, top), Vector2(x + w * t1, top), Vector2(x + w * t1, base_y), Vector2(x + w * t0, base_y)]),
			PackedColorArray([c0, c1, c1, c0]))
	# Window rings follow the curvature (bands, lit only on the visible middle).
	var y := top + floor_h
	while y < base_y - floor_h * 0.6:
		for i in n:
			var t0 := float(i) / n
			var t1 := float(i + 1) / n
			var shade_k := absf((t0 + t1) * 0.5 - 0.4) * 1.2
			draw_rect(Rect2(x + w * t0, y, w * (t1 - t0) + 0.5, floor_h * 0.4), _h(window_dark.darkened(shade_k * 0.4)))
			if t0 > 0.15 and t1 < 0.85 and rng.randf() < lit_ratio * 0.8:
				_lit(Rect2(x + w * t0 + 1.0, y + 1.0, w * (t1 - t0) - 2.0, floor_h * 0.4 - 2.0))
		y += floor_h
	# Domed cap with a bright rim and an antenna mast.
	var pts := PackedVector2Array()
	for k in 13:
		var a := PI + PI * float(k) / 12.0
		pts.append(Vector2(x + w * 0.5 + cos(a) * w * 0.5, top + sin(a) * cap))
	draw_colored_polygon(pts, _h(face_color.lightened(0.22)))
	draw_polyline(pts, _h(edge_color), 2.0)
	if rng.randf() < 0.6 * detail:
		var mx := x + w * 0.5
		draw_line(Vector2(mx, top - cap), Vector2(mx, top - cap - rng.randf_range(20, 60)), _h(shade_color), 2.0)
		draw_circle(Vector2(mx, top - cap - 60.0), 2.0, _h(accent_red, -0.3))


func _cyl_col(t: float, lit_c: Color) -> Color:
	# Lit from the left: brightest around 35%, falling into shade on the right.
	var k := clampf(1.0 - absf(t - 0.35) * 1.9, 0.0, 1.0)
	return _h(shade_color.lerp(lit_c, k))


func _lit(r: Rect2) -> void:
	var g := _h(glow_color, -0.25)
	draw_rect(r.grow(4.0), Color(g, 0.12))
	draw_rect(r.grow(1.5), Color(g, 0.25))
	draw_rect(r, _h(window_lit, -0.3))


# --- Rooftop clutter -------------------------------------------------------

func _overgrowth(rng: RandomNumberGenerator, x: float, w: float, h: float, top: float, base: float) -> void:
	var s := clampf(floor_h / 24.0, 0.45, 1.4)
	var leaf := _h(foliage_color)
	var leaf_hi := _h(foliage_color.lightened(0.18))
	# Vines hanging down the front face.
	var vx := x + rng.randf_range(4.0, 20.0)
	while vx < x + w - 4.0:
		var vl := h * rng.randf_range(0.15, 0.6)
		var pts := PackedVector2Array()
		var ph := rng.randf() * TAU
		var y := top
		while y < minf(top + vl, base):
			pts.append(Vector2(vx + sin((y - top) * 0.05 + ph) * 3.0 * s, y))
			y += 8.0
		if pts.size() > 1:
			draw_polyline(pts, Color(leaf, 0.85), rng.randf_range(1.5, 3.5) * s)
		vx += rng.randf_range(8.0, 28.0) * s
	# Trees and shrubs on the roof.
	var px := x + rng.randf_range(4.0, 16.0)
	while px < x + w - 6.0:
		var r := rng.randf_range(6.0, 14.0) * s
		var trunk := rng.randf_range(0.0, 16.0) * s
		if trunk > 2.0:
			draw_line(Vector2(px, top), Vector2(px, top - trunk), _h(shade_color.darkened(0.2)), 1.5 * s)
		var c := Vector2(px, top - trunk - r * 0.4)
		draw_circle(c, r, leaf)
		draw_circle(c + Vector2(r * 0.7, r * 0.25), r * 0.7, leaf)
		draw_circle(c - Vector2(r * 0.6, -r * 0.3), r * 0.6, leaf)
		draw_arc(c, r, PI * 1.1, PI * 1.6, 6, leaf_hi, 1.2)
		px += r * rng.randf_range(1.6, 3.2)


func _roof_clutter(rng: RandomNumberGenerator, x: float, w: float, top: float) -> void:
	var c := _h(shade_color.darkened(0.12))
	var hi := _h(edge_color.darkened(0.1))
	var s := clampf(floor_h / 24.0, 0.45, 1.4)
	var px := x + rng.randf_range(6.0, 20.0) * s
	while px < x + w - 20.0 * s:
		match rng.randi_range(0, 5):
			0: # Satellite dish on a stand.
				var r := 9.0 * s
				var cpos := Vector2(px + r, top - r * 1.3)
				draw_line(Vector2(px + r, top), cpos, c, 2.0 * s)
				var dish := PackedVector2Array()
				for k in 11:
					var a := -PI * 0.15 + PI * float(k) / 10.0
					dish.append(cpos + Vector2(cos(a), sin(a)) * r * Vector2(0.55, 1.0) - Vector2(r * 0.1, 0))
				draw_colored_polygon(dish, _h(face_color.lightened(0.15)))
				draw_polyline(dish, hi, 1.0)
				px += r * 3.0
			1: # AC unit with a fan.
				var uw := 22.0 * s
				var uh := 14.0 * s
				draw_rect(Rect2(px, top - uh, uw, uh), c)
				draw_line(Vector2(px, top - uh), Vector2(px + uw, top - uh), hi, 1.0)
				draw_arc(Vector2(px + uw * 0.5, top - uh * 0.5), uh * 0.33, 0, TAU, 12, _h(face_color), 1.0)
				px += uw + 10.0 * s
			2: # Water tank on legs.
				var tw := 18.0 * s
				var leg := 14.0 * s
				draw_rect(Rect2(px, top - leg - tw * 1.1, tw, tw * 1.1), c)
				draw_line(Vector2(px, top - leg - tw * 1.1), Vector2(px + tw, top - leg - tw * 1.1), hi, 1.0)
				draw_line(Vector2(px + 2, top - leg), Vector2(px + 2, top), c, 1.5)
				draw_line(Vector2(px + tw - 2, top - leg), Vector2(px + tw - 2, top), c, 1.5)
				draw_line(Vector2(px + 2, top - leg), Vector2(px + tw - 2, top), c, 1.0)
				draw_line(Vector2(px + tw - 2, top - leg), Vector2(px + 2, top), c, 1.0)
				px += tw + 12.0 * s
			3: # Stair hut with a door.
				var hw := 30.0 * s
				var hh := 22.0 * s
				draw_rect(Rect2(px, top - hh, hw, hh), _h(face_color.lightened(0.06)))
				draw_line(Vector2(px, top - hh), Vector2(px + hw, top - hh), hi, 1.5)
				draw_rect(Rect2(px + hw * 0.55, top - hh * 0.8, hw * 0.28, hh * 0.8), _h(shade_color))
				px += hw + 8.0 * s
			4: # Antenna with a red beacon.
				var ah := rng.randf_range(16.0, 34.0) * s
				draw_line(Vector2(px, top), Vector2(px, top - ah), c, 1.5)
				draw_circle(Vector2(px, top - ah), 1.6 * s, _h(accent_red, -0.4))
				px += 14.0 * s
			_: # Railing run.
				var rw := 36.0 * s
				draw_line(Vector2(px, top - 8.0 * s), Vector2(px + rw, top - 8.0 * s), c, 1.0)
				var rx := px
				while rx <= px + rw:
					draw_line(Vector2(rx, top), Vector2(rx, top - 8.0 * s), c, 1.0)
					rx += 6.0 * s
				px += rw + 8.0 * s


func _billboard(rng: RandomNumberGenerator, cx: float, roof_y: float, idx: int) -> void:
	var s := clampf(floor_h / 24.0, 0.6, 1.4)
	var bw := 190.0 * s
	var bh := 96.0 * s
	var pole := 50.0 * s
	var r := Rect2(cx - bw * 0.5, roof_y - pole - bh, bw, bh)
	var c := _h(shade_color.darkened(0.15))
	draw_rect(Rect2(cx - 6.0 * s, r.end.y, 12.0 * s, pole), c)
	draw_rect(Rect2(r.position.x - 6.0 * s, r.end.y, bw + 12.0 * s, 5.0 * s), c)
	draw_rect(r.grow(5.0 * s), c)
	var text := billboard_texts[idx % billboard_texts.size()] if billboard_texts.size() > 0 else ""
	var alarm := text.contains("BLACKOUT") or text.contains("SENTINEL")
	var screen := Color("1a0b10") if alarm else Color("0f2c48")
	draw_rect(r, _h(screen, -0.4))
	var g := Color(accent_red if alarm else Color("ffd27a"), 0.12)
	draw_rect(r.grow(14.0 * s), Color(_h(g.lightened(0.1), -0.5), 0.08))
	var font := ThemeDB.fallback_font
	var fs := int(18.0 * s)
	var lines := text.split(" ", false)
	var ty := r.position.y + bh * 0.5 - float(lines.size() - 1) * fs * 0.55 + fs * 0.35
	for line in lines:
		var tw := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(cx - tw * 0.5, ty), line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _h(accent_red if alarm else Color("ffe3a8"), -0.5))
		ty += fs * 1.1
	# Lamps on the top edge.
	for k in 3:
		var lx := r.position.x + bw * (0.2 + 0.3 * k)
		draw_rect(Rect2(lx - 5.0 * s, r.position.y - 9.0 * s, 10.0 * s, 4.0 * s), c)
		draw_circle(Vector2(lx, r.position.y - 4.0 * s), 2.5 * s, _h(Color("fff2c8"), -0.5))
