@tool
class_name SkylineLayer
extends Node2D
## One depth layer of procedurally generated city architecture.
## Stack several (far = small, hazy, low contrast; near = big, dark, detailed)
## and put each inside a Parallax2D for depth. The same seed always produces
## the same skyline, so layouts are stable between runs.

@export var seed_value: int = 1:
	set(v): seed_value = v; _regenerate()
@export var width: float = 1600.0:
	set(v): width = v; _regenerate()
## Y of the layer's ground line (building bases).
@export var base_y: float = 720.0:
	set(v): base_y = v; _regenerate()
@export var height_range: Vector2 = Vector2(120, 320):
	set(v): height_range = v; _regenerate()
@export var width_range: Vector2 = Vector2(50, 140):
	set(v): width_range = v; _regenerate()
@export var gap_range: Vector2 = Vector2(0, 18):
	set(v): gap_range = v; _regenerate()

@export_group("Colors")
@export var body_color: Color = Color(0.06, 0.08, 0.11):
	set(v): body_color = v; queue_redraw()
## Thin highlight on roof edges so silhouettes separate from the layer behind.
@export var rim_color: Color = Color(0.3, 0.55, 0.7, 0.35):
	set(v): rim_color = v; queue_redraw()
@export var window_cool: Color = Color(0.55, 0.85, 1.0, 0.8):
	set(v): window_cool = v; queue_redraw()
@export var window_warm: Color = Color(1.0, 0.72, 0.4, 0.75):
	set(v): window_warm = v; queue_redraw()
@export var fog_color: Color = Color(0.1, 0.12, 0.16, 0.0):
	set(v): fog_color = v; queue_redraw()
@export var fog_height: float = 120.0:
	set(v): fog_height = v; queue_redraw()

@export_group("Detail")
@export var window_size: Vector2 = Vector2(4, 3):
	set(v): window_size = v; _regenerate()
@export var window_spacing: Vector2 = Vector2(9, 11):
	set(v): window_spacing = v; _regenerate()
## Fraction of windows lit. Low under BLACKOUT PROTOCOL.
@export_range(0.0, 1.0) var lit_ratio: float = 0.12:
	set(v): lit_ratio = v; _regenerate()
@export_range(0.0, 1.0) var warm_ratio: float = 0.2:
	set(v): warm_ratio = v; _regenerate()
@export_range(0.0, 1.0) var crown_chance: float = 0.6:
	set(v): crown_chance = v; _regenerate()
@export_range(0.0, 1.0) var sign_chance: float = 0.12:
	set(v): sign_chance = v; _regenerate()
@export var sign_color: Color = Color(0.35, 0.85, 1.0, 0.9):
	set(v): sign_color = v; _regenerate()
@export var beacon_color: Color = Color(1.0, 0.22, 0.15, 1.0):
	set(v): beacon_color = v; queue_redraw()
@export var animate: bool = true
## At runtime, render the static buildings once into a texture and draw
## that instead (thousands of shapes -> one quad). Big win on phones.
@export var bake: bool = true

var _buildings: Array[Dictionary] = []
var _time: float = 0.0
var _static_only: bool = false   # used by the bake copy
var _baked: Texture2D
var _baked_offset: Vector2
var _light_clock: float = 0.0
const BAKE_MARGIN := 200.0
const LIGHT_FPS := 12.0
## Signs and beacons animate; everything else is static. They are drawn by
## this child so the (expensive) static layer is only drawn once and cached.
var _lights: Node2D


func _ready() -> void:
	if not _static_only:
		_lights = Node2D.new()
		_lights.name = "Lights"
		_lights.draw.connect(_draw_lights)
		add_child(_lights, false, Node.INTERNAL_MODE_FRONT)
	_regenerate()
	if bake and not _static_only and not Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		_bake.call_deferred()


func _bake() -> void:
	var top := base_y - height_range.y - 260.0
	var vp_size := Vector2i(int(width + BAKE_MARGIN * 2.0), int(base_y + 4.0 - top))
	if vp_size.x > 8192 or vp_size.y > 8192 or vp_size.y <= 0:
		return
	var vp := SubViewport.new()
	vp.size = vp_size
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var copy := SkylineLayer.new()
	copy._static_only = true
	copy.bake = false
	copy.animate = false
	for prop in ["seed_value", "width", "base_y", "height_range", "width_range", "gap_range", "body_color", "rim_color",
			"window_cool", "window_warm", "fog_color", "fog_height", "window_size", "window_spacing", "lit_ratio",
			"warm_ratio", "crown_chance", "sign_chance", "sign_color", "beacon_color"]:
		copy.set(prop, get(prop))
	copy.position = Vector2(BAKE_MARGIN, -top)
	vp.add_child(copy)
	add_child(vp, false, Node.INTERNAL_MODE_BACK)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return  # Keep drawing live (e.g. no GPU).
	_baked = ImageTexture.create_from_image(img)
	_baked_offset = Vector2(-BAKE_MARGIN, top)
	# The bake holds alpha-premultiplied colour; draw it that way.
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = mat
	queue_redraw()


func _process(delta: float) -> void:
	if animate and _lights != null:
		_time += delta
		_light_clock += delta
		if _light_clock >= 1.0 / LIGHT_FPS:  # Blinks don't need 60 fps.
			_light_clock = 0.0
			_lights.queue_redraw()


func _regenerate() -> void:
	_buildings.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := -rng.randf_range(0.0, width_range.x)
	while x < width:
		var bw := rng.randf_range(width_range.x, width_range.y)
		var bh := rng.randf_range(height_range.x, height_range.y)
		var b := {
			"rect": Rect2(x, base_y - bh, bw, bh),
			"parts": [] as Array[Rect2],   # extra solid shapes (setbacks, tanks, units)
			"lines": [] as Array[PackedVector2Array],  # antennas, masts, railings
			"windows": [] as Array[Rect2],
			"window_colors": [] as Array[Color],
			"beacons": [] as Array[Vector2],
			"sign": Rect2(),
			"slant": 0.0,
		}
		var top := base_y - bh
		# Setback: a narrower block stacked on the main one.
		if rng.randf() < 0.45 and bw > 60.0:
			var sw := bw * rng.randf_range(0.45, 0.75)
			var sh := bh * rng.randf_range(0.12, 0.3)
			var sx := x + rng.randf_range(0.0, bw - sw)
			b.parts.append(Rect2(sx, top - sh, sw, sh))
			top -= sh
		# Crown details.
		if rng.randf() < crown_chance:
			match rng.randi_range(0, 4):
				0: # Antenna mast with a red aviation beacon.
					var ax := x + bw * rng.randf_range(0.3, 0.7)
					var ah := rng.randf_range(20.0, 60.0) * (bh / height_range.y + 0.4)
					b.lines.append(PackedVector2Array([Vector2(ax, top), Vector2(ax, top - ah)]))
					b.beacons.append(Vector2(ax, top - ah))
				1: # Water tank on legs.
					var tw := rng.randf_range(10.0, 18.0)
					var tx := x + rng.randf_range(4.0, maxf(5.0, bw - tw - 4.0))
					b.parts.append(Rect2(tx, top - tw * 1.6, tw, tw))
					b.lines.append(PackedVector2Array([Vector2(tx + 2, top), Vector2(tx + 2, top - tw * 0.6)]))
					b.lines.append(PackedVector2Array([Vector2(tx + tw - 2, top), Vector2(tx + tw - 2, top - tw * 0.6)]))
				2: # HVAC units.
					var n := rng.randi_range(1, 3)
					for i in n:
						var uw := rng.randf_range(8.0, 16.0)
						var ux := x + rng.randf_range(2.0, maxf(3.0, bw - uw - 2.0))
						b.parts.append(Rect2(ux, top - uw * 0.6, uw, uw * 0.6))
				3: # Slanted roof.
					b.slant = rng.randf_range(10.0, 26.0) * (1.0 if rng.randf() < 0.5 else -1.0)
				4: # Spire.
					var px := x + bw * 0.5
					var ph := rng.randf_range(30.0, 90.0)
					b.lines.append(PackedVector2Array([Vector2(px - 3, top), Vector2(px, top - ph), Vector2(px + 3, top)]))
					b.beacons.append(Vector2(px, top - ph))
		# Windows in a grid; most are dark under the blackout.
		var r: Rect2 = b.rect
		var cols := int((r.size.x - 8.0) / window_spacing.x)
		var rows := int((r.size.y - 10.0) / window_spacing.y)
		var off_x := (r.size.x - float(cols) * window_spacing.x) * 0.5
		var floor_lit := rng.randf() < 0.3  # Some buildings have a whole lit floor band.
		var band_row := rng.randi_range(0, maxi(rows - 1, 0))
		for row in rows:
			for col in cols:
				var lit := rng.randf() < lit_ratio or (floor_lit and row == band_row and rng.randf() < 0.8)
				if not lit:
					continue
				b.windows.append(Rect2(
					r.position.x + off_x + float(col) * window_spacing.x,
					r.position.y + 8.0 + float(row) * window_spacing.y,
					window_size.x, window_size.y))
				var c := window_warm if rng.randf() < warm_ratio else window_cool
				c.a *= rng.randf_range(0.45, 1.0)
				b.window_colors.append(c)
		# Vertical sign strip on the building face.
		if rng.randf() < sign_chance and r.size.y > 80.0:
			var sh := rng.randf_range(40.0, minf(140.0, r.size.y * 0.6))
			b.sign = Rect2(r.position.x + rng.randf_range(4.0, r.size.x - 10.0),
				r.position.y + rng.randf_range(10.0, r.size.y - sh - 10.0), 5.0, sh)
		_buildings.append(b)
		x += bw + rng.randf_range(gap_range.x, gap_range.y)
	queue_redraw()
	if _lights != null:
		_lights.queue_redraw()


func _draw() -> void:
	if _baked != null:
		draw_texture(_baked, _baked_offset)
		if fog_color.a > 0.0:
			Draw2D.rect(self, Rect2(-50, base_y + 3.0, width + 100, 2000), Color(fog_color.r * fog_color.a, fog_color.g * fog_color.a, fog_color.b * fog_color.a, fog_color.a))
		return
	for i in _buildings.size():
		var b: Dictionary = _buildings[i]
		var r: Rect2 = b.rect
		# Body (with optional slanted roof).
		var slant: float = b.slant
		if slant != 0.0:
			var left_y := r.position.y + maxf(slant, 0.0)
			var right_y := r.position.y + maxf(-slant, 0.0)
			Draw2D.colored_polygon(self, PackedVector2Array([
				Vector2(r.position.x, left_y), Vector2(r.end.x, right_y), r.end, Vector2(r.position.x, r.end.y)]), body_color)
			Draw2D.line(self, Vector2(r.position.x, left_y), Vector2(r.end.x, right_y), rim_color, 1.5)
		else:
			Draw2D.rect(self, r, body_color)
			Draw2D.line(self, r.position, Vector2(r.end.x, r.position.y), rim_color, 1.5)
		for p: Rect2 in b.parts:
			Draw2D.rect(self, p, body_color)
			Draw2D.line(self, p.position, Vector2(p.end.x, p.position.y), rim_color, 1.0)
		for l: PackedVector2Array in b.lines:
			Draw2D.polyline(self, l, body_color.lightened(0.05), 2.0)
		# Windows.
		var wins: Array = b.windows
		var cols: Array = b.window_colors
		for j in wins.size():
			Draw2D.rect(self, wins[j], cols[j])
	# Fog that pools at the base of the layer.
	if fog_color.a > 0.0:
		var clear := fog_color
		clear.a = 0.0
		var top := base_y - fog_height
		Draw2D.polygon(self, 
			PackedVector2Array([Vector2(-50, top), Vector2(width + 50, top), Vector2(width + 50, base_y), Vector2(-50, base_y)]),
			PackedColorArray([clear, clear, fog_color, fog_color]))
		Draw2D.rect(self, Rect2(-50, base_y, width + 100, 2000), fog_color)


func _draw_lights() -> void:
	for i in _buildings.size():
		var b: Dictionary = _buildings[i]
		# Sign strip with a slow flicker.
		var s: Rect2 = b.sign
		if s.size.y > 0.0:
			var flick := 0.75 + 0.25 * sin(_time * 3.0 + float(i) * 1.3)
			if fmod(_time + float(i) * 0.37, 7.0) < 0.08:
				flick = 0.2  # Occasional dropout.
			var sc := sign_color
			sc.a *= flick
			var halo := sc
			halo.a *= 0.18
			Draw2D.rect(_lights, s.grow(4.0), halo)
			Draw2D.rect(_lights, s, sc)
		# Aviation beacons blink in sync per layer.
		var blink := 1.0 if fmod(_time + float(seed_value) * 0.3, 1.6) < 0.5 else 0.25
		for bpos: Vector2 in b.beacons:
			var bc := beacon_color
			bc.a *= blink
			var halo := bc
			halo.a *= 0.25
			Draw2D.circle(_lights, bpos, 5.0, halo)
			Draw2D.circle(_lights, bpos, 1.8, bc)
