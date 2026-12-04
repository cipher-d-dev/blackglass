class_name TowersBackdrop
extends Node2D
## District 07, The Towers: the business district by day. A bright, detailed
## background so the black play layer (roofs, Kael, drones) reads as pure
## silhouette in front of it.
##
## Layers (screen space, on a background CanvasLayer, scrolled by hand):
##   sky: pale blue-grey to warm white haze, a soft sun, slow clouds
##   far skyline: pale towers dissolving into the haze
##   mid towers: glass curtain walls with office floors showing through;
##     one tower under construction (bare slabs, columns, a tower crane)
##   near facades: big glass floors, desks, partitions, plants, a window
##     cleaner's gondola on its cables
## All static layers are drawn once (cached) and only moved; only the
## clouds redraw.

@export var size: Vector2 = Vector2(1280, 720)
@export var seed_value: int = 7
@export var sky_top: Color = Color(0.72, 0.8, 0.88)
@export var sky_low: Color = Color(0.97, 0.95, 0.9)
@export var sun: Color = Color(1.0, 0.97, 0.88)

const SPAN := 2600.0

var _time: float = 0.0
var _cam := Vector2.ZERO
var _layers: Array = []  ## [node, depth, vertical factor]
var _clouds: Array = []  ## [x, y, w, speed, depth]
var _fx: Node2D
var _specs: Array = []   ## [node, paint, tiled, bake resolution]
var _baked: Dictionary = {}   ## node -> [texture, offset]
## Bake region above and below the screen (layers scroll vertically a little).
const BAKE_UP := 150.0
const BAKE_DOWN := 700.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_add_layer(_draw_sky, false, 0.5)
	_fx = Node2D.new()
	_fx.draw.connect(_draw_clouds)
	add_child(_fx)
	_layers.append([_add_layer(_draw_far, true, 0.5), 0.03, 0.2])
	_layers.append([_add_layer(_draw_mid, true), 0.08, 0.3])
	_layers.append([_add_layer(_draw_near, true), 0.2, 0.4])
	for i in 9:
		_clouds.append([rng.randf_range(0, size.x + 600), rng.randf_range(0.05, 0.35) * size.y,
			rng.randf_range(160, 420), rng.randf_range(4, 12), rng.randf_range(0.01, 0.03)])
	_bake_all.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		_cam = cam.get_screen_center_position()
	for l in _layers:
		var n: Node2D = l[0]
		n.position = Vector2(-fposmod(_cam.x * (l[1] as float), SPAN), -_cam.y * (l[1] as float) * (l[2] as float) * 4.0)
	_fx.queue_redraw()


## Baking isn't possible here. Drawn live, the full-detail layers cost
## hundreds of draw calls a frame, which slows a phone to single figures:
## outside headless runs, keep the soft far layers and drop the detailed
## ones instead.
func _bake_failed() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for sp in _specs:
		if not _baked.has(sp[0]) and (sp[3] as float) >= 1.0:
			(sp[0] as Node2D).visible = false


## A static layer: drawn live until it is baked, then as one texture.
func _add_layer(paint: Callable, tiled: bool, res: float = 1.0) -> Node2D:
	var n := Node2D.new()
	n.draw.connect(_paint_layer.bind(n, paint, tiled))
	add_child(n)
	_specs.append([n, paint, tiled, res])
	return n


func _paint_layer(n: Node2D, paint: Callable, tiled: bool) -> void:
	if _baked.has(n):
		var b: Array = _baked[n]
		n.draw_texture_rect(b[0], Rect2(b[1], b[2]), false)
		if tiled:
			n.draw_texture_rect(b[0], Rect2(b[1] + Vector2(SPAN, 0), b[2]), false)
		return
	# Live: one SPAN-wide tile twice so the wrap is seamless.
	for off: float in ([0.0, SPAN] if tiled else [0.0]):
		n.draw_set_transform(Vector2(off, 0))
		paint.call(n)
	n.draw_set_transform(Vector2.ZERO)


func _bake_all() -> void:
	for sp in _specs:
		var n: Node2D = sp[0]
		var tiled: bool = sp[2]
		var region := Rect2(-200, -BAKE_UP, SPAN + 400, size.y + BAKE_UP + BAKE_DOWN) if tiled else Rect2(Vector2.ZERO, size)
		var b := await LayerBaker.bake(self, region, sp[1], sp[3])
		if not is_inside_tree():
			return
		if b.is_empty():
			_bake_failed()
			return
		_baked[n] = b
		n.material = LayerBaker.material()
		n.queue_redraw()
		if OS.is_debug_build() and OS.has_environment("HALCYON_BAKE_LOG"):
			print("baked layer: %s at %s" % [(b[0] as Texture2D).get_size(), b[1]])


## A depth tone: 0 = far (almost sky), 1 = near (mid grey-blue).
func _tone(k: float) -> Color:
	return sky_low.lerp(Color(0.3, 0.35, 0.42), k)


# --------------------------------------------------------------------------

func _draw_sky(n: CanvasItem) -> void:
	var steps := 20
	for i in steps:
		var a := float(i) / steps
		var b := float(i + 1) / steps
		var ca := sky_top.lerp(sky_low, pow(a, 0.8))
		var cb := sky_top.lerp(sky_low, pow(b, 0.8))
		Draw2D.polygon(n, PackedVector2Array([Vector2(0, a * size.y), Vector2(size.x, a * size.y),
			Vector2(size.x, b * size.y), Vector2(0, b * size.y)]), PackedColorArray([ca, ca, cb, cb]))
	var c := Vector2(size.x * 0.78, size.y * 0.2)
	for i in 10:
		Draw2D.circle(n, c, 260.0 - i * 22.0, Color(sun, 0.05))
	Draw2D.circle(n, c, 34.0, Color(1, 1, 1, 0.9))


func _draw_clouds() -> void:
	for cl in _clouds:
		var x: float = fposmod(cl[0] - _time * cl[3] - _cam.x * cl[4], size.x + 600.0) - 300.0
		var y: float = cl[1]
		var w: float = cl[2]
		for k in 3:
			var hh := 10.0 - k * 3.0
			Draw2D.rect(_fx, Rect2(x + k * w * 0.12, y + k * 5.0, w * (1.0 - k * 0.25), hh), Color(1, 1, 1, 0.16 + k * 0.05))


func _draw_far(n: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 1
	var col := _tone(0.12)
	var x := 0.0
	while x < SPAN:
		var w := rng.randf_range(50, 130)
		var h := size.y * rng.randf_range(0.25, 0.6)
		var top := size.y * 0.9 - h
		Draw2D.rect(n, Rect2(x, top, w, size.y), col)
		# Faint floor lines; some crowns and spires.
		var y := top + 8.0
		while y < size.y:
			Draw2D.line(n, Vector2(x, y), Vector2(x + w, y), Color(col.darkened(0.05), 0.6), 1.0)
			y += 9.0
		if rng.randf() < 0.3:
			Draw2D.line(n, Vector2(x + w * 0.5, top), Vector2(x + w * 0.5, top - rng.randf_range(30, 80)), col, 2.0)
		x += w + rng.randf_range(-10, 30)


func _draw_mid(n: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 2
	var x := 40.0
	var built := 0
	while x < SPAN:
		var w := rng.randf_range(160, 300)
		var h := size.y * rng.randf_range(0.45, 0.8)
		var top := size.y - h
		if built % 4 == 2:
			_construction(n, x, top, w, rng)
		else:
			_glass_tower(n, x, top, w, rng.randf_range(0.3, 0.5), rng)
		built += 1
		x += w + rng.randf_range(30, 120)


func _draw_near(n: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 3
	var x := rng.randf_range(0, 300)
	while x < SPAN:
		var w := rng.randf_range(320, 520)
		var top := size.y * rng.randf_range(0.22, 0.42)
		_glass_tower(n, x, top, w, rng.randf_range(0.72, 0.85), rng)
		if rng.randf() < 0.5:
			_gondola(n, x + w * rng.randf_range(0.2, 0.7), top, size.y * rng.randf_range(0.25, 0.45))
		x += w + rng.randf_range(220, 520)


## A glass office tower: frame, curtain-wall mullions, office floors with
## ceiling lights and furniture showing through, reflections.
func _glass_tower(n: Node2D, x: float, top: float, w: float, depth: float, rng: RandomNumberGenerator) -> void:
	var frame := _tone(depth)
	# Each tower gets its own glass: blue-grey, teal or a warm bronze.
	var tints := [Color(0.66, 0.78, 0.88), Color(0.62, 0.8, 0.8), Color(0.84, 0.78, 0.7), Color(0.74, 0.78, 0.84)]
	var glass := _tone(depth * 0.6).lerp(tints[rng.randi() % tints.size()], 0.45)
	var inner := _tone(depth * 0.8)
	var furn := _tone(minf(depth * 1.35, 1.0))
	Draw2D.rect(n, Rect2(x, top, w, size.y - top + 60), glass)
	var floor_h := 26.0 + depth * 26.0
	var y := top + floor_h * 0.6
	while y < size.y + 40:
		# Slab band, then the office behind the glass.
		Draw2D.rect(n, Rect2(x, y, w, 4.0 + depth * 4.0), frame)
		if rng.randf() < 0.75:
			var room_top := y + 4.0 + depth * 4.0
			var rh := floor_h - 4.0 - depth * 4.0
			Draw2D.rect(n, Rect2(x + 2, room_top, w - 4, rh), Color(inner, 0.35))
			# Ceiling light strips.
			var lx := x + 10.0
			while lx < x + w - 30.0:
				Draw2D.rect(n, Rect2(lx, room_top + 2, 22, 2), Color(1, 1, 1, 0.55))
				lx += rng.randf_range(34, 60)
			# Furniture: desks with monitors, partitions, plants, cabinets.
			var fx := x + rng.randf_range(6, 30)
			while fx < x + w - 24.0:
				var kind := rng.randi() % 5
				var base := room_top + rh
				match kind:
					0, 1:
						Draw2D.rect(n, Rect2(fx, base - rh * 0.32, 24, 2), furn)
						Draw2D.rect(n, Rect2(fx + 2, base - rh * 0.32, 2, rh * 0.32), furn)
						Draw2D.rect(n, Rect2(fx + 20, base - rh * 0.32, 2, rh * 0.32), furn)
						Draw2D.rect(n, Rect2(fx + 8, base - rh * 0.55, 9, rh * 0.22), furn)
					2:
						Draw2D.rect(n, Rect2(fx, base - rh * 0.5, 3, rh * 0.5), furn)
						Draw2D.rect(n, Rect2(fx, base - rh * 0.5, 18, 2), Color(furn, 0.7))
					3:
						Draw2D.rect(n, Rect2(fx + 3, base - rh * 0.2, 7, rh * 0.2), furn)
						Draw2D.circle(n, Vector2(fx + 6.5, base - rh * 0.32), rh * 0.16, furn)
					_:
						Draw2D.rect(n, Rect2(fx, base - rh * 0.45, 12, rh * 0.45), furn)
				fx += rng.randf_range(26, 54)
		y += floor_h
	# Mullions over the glass.
	var mx := x
	var bay := 18.0 + depth * 22.0
	while mx <= x + w:
		Draw2D.line(n, Vector2(mx, top), Vector2(mx, size.y + 60), Color(frame, 0.7), 1.0 + depth * 1.5)
		mx += bay
	# Reflections: two soft diagonal streaks.
	for k in 2:
		var sx := x + w * rng.randf_range(0.1, 0.7)
		Draw2D.colored_polygon(n, PackedVector2Array([Vector2(sx, top), Vector2(sx + 40, top),
			Vector2(sx - 120, size.y), Vector2(sx - 160, size.y)]), Color(1, 1, 1, 0.08))
	# Frame, roof plant and a lit edge.
	Draw2D.rect(n, Rect2(x - 4, top - 6, w + 8, 8), frame)
	Draw2D.rect(n, Rect2(x + w * 0.2, top - 26, w * 0.3, 20), frame)
	Draw2D.rect(n, Rect2(x + w * 0.6, top - 18, w * 0.12, 12), frame)
	Draw2D.line(n, Vector2(x - 4, top - 6), Vector2(x + w + 4, top - 6), Color(1, 1, 1, 0.35), 1.0)


## A tower going up: bare slabs on columns, the top floors open, netting,
## a hoist and a tower crane on top.
func _construction(n: Node2D, x: float, top: float, w: float, rng: RandomNumberGenerator) -> void:
	var c := _tone(0.4)
	var dark := _tone(0.5)
	var floor_h := 34.0
	var clad_from := top + floor_h * 5.0
	# Clad lower floors.
	_glass_tower(n, x, clad_from, w, 0.32, rng)
	# Bare upper floors: slabs and columns.
	var y := top
	while y < clad_from:
		Draw2D.rect(n, Rect2(x - 10, y, w + 20, 5), c)
		var cx := x
		while cx <= x + w:
			Draw2D.rect(n, Rect2(cx, y, 5, floor_h), c)
			cx += w / 5.0
		y += floor_h
	# Netting on one side, a hoist up the other.
	for k in 8:
		var nx := x - 10 + k * 6.0
		Draw2D.line(n, Vector2(nx, top + floor_h), Vector2(nx, clad_from), Color(dark, 0.25), 1.0)
	Draw2D.rect(n, Rect2(x + w + 6, top - 40, 12, size.y), Color(dark, 0.9))
	var hy := top + floor_h * 2.0
	Draw2D.rect(n, Rect2(x + w + 2, hy, 20, 16), dark)
	# Tower crane on the roof slab.
	var mast_x := x + w * 0.35
	var mast_top := top - 220.0
	Draw2D.line(n, Vector2(mast_x - 7, top), Vector2(mast_x - 7, mast_top), dark, 2.0)
	Draw2D.line(n, Vector2(mast_x + 7, top), Vector2(mast_x + 7, mast_top), dark, 2.0)
	var my := top
	while my > mast_top:
		Draw2D.line(n, Vector2(mast_x - 7, my), Vector2(mast_x + 7, my - 14), dark, 1.0)
		my -= 14.0
	var jib_l := mast_x - 120.0
	var jib_r := mast_x + 330.0
	Draw2D.line(n, Vector2(jib_l, mast_top), Vector2(jib_r, mast_top), dark, 3.0)
	Draw2D.line(n, Vector2(mast_x, mast_top - 40), Vector2(jib_r - 40, mast_top), dark, 1.0)
	Draw2D.line(n, Vector2(mast_x, mast_top - 40), Vector2(jib_l, mast_top), dark, 1.0)
	Draw2D.rect(n, Rect2(jib_l, mast_top, 40, 22), dark)
	var hook_x := mast_x + rng.randf_range(140, 300)
	var hook_y := mast_top + rng.randf_range(90, 180)
	Draw2D.line(n, Vector2(hook_x, mast_top), Vector2(hook_x, hook_y), dark, 1.0)
	Draw2D.rect(n, Rect2(hook_x - 26, hook_y, 52, 20), dark)  # A load of panels.


## A window cleaner's gondola hanging on two cables from the roof.
func _gondola(n: Node2D, x: float, top: float, drop: float) -> void:
	var c := _tone(0.7)
	Draw2D.line(n, Vector2(x, top - 8), Vector2(x, top + drop), c, 1.0)
	Draw2D.line(n, Vector2(x + 70, top - 8), Vector2(x + 70, top + drop), c, 1.0)
	Draw2D.rect(n, Rect2(x - 20, top - 14, 110, 8), c)
	Draw2D.rect(n, Rect2(x - 6, top + drop, 82, 18), c)
	Draw2D.line(n, Vector2(x - 6, top + drop - 12), Vector2(x + 76, top + drop - 12), c, 2.0)
