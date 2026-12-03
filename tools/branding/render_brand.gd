extends SceneTree
## Renders BLACKGLASS branding from in-game art: Castro (the real mocap
## model) smashing through a pane of black glass, a red SENTINEL eye behind.
## Run (needs a display):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/branding/render_brand.gd
## Outputs into assets/branding/.

const OUT := "res://assets/branding/"
const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const CYAN := Color(0.45, 0.92, 1.0)
const RED := Color(1.0, 0.22, 0.14)
const INK := Color(0.012, 0.014, 0.022)


## Background: near-black navy with a red glow and the SENTINEL eye.
class Bg extends Node2D:
	var s: float = 1024.0
	var eye := Vector2(0.8, 0.19)
	## Bright: the festival sky from the opening film (amber to coral to
	## violet) with a black skyline, so the black runner reads at icon size.
	var bright: bool = false
	func _draw() -> void:
		if bright:
			_draw_bright()
			return
		draw_rect(Rect2(0, 0, s, s), Color(0.02, 0.025, 0.04))
		var c := eye * s
		for i in 48:
			var k := 1.0 - float(i) / 48.0
			draw_circle(c.lerp(Vector2(s * 0.6, s * 0.45), 0.5), s * 0.7 * k, Color(0.55, 0.06, 0.05, 0.016))
		for i in 36:
			var k := 1.0 - float(i) / 36.0
			draw_circle(Vector2(s * 0.2, s * 1.05), s * 0.7 * k, Color(0.1, 0.35, 0.5, 0.011))
		# The eye: housing ring, red iris, hot core.
		draw_circle(c, s * 0.075, Color(0.05, 0.02, 0.03))
		draw_arc(c, s * 0.075, 0, TAU, 64, Color(RED, 0.5), s * 0.006)
		draw_circle(c, s * 0.045, Color(0.7, 0.08, 0.05))
		draw_circle(c, s * 0.025, RED)
		draw_circle(c, s * 0.011, Color(1, 0.85, 0.8))
		for i in 6:
			draw_circle(c, s * (0.05 + 0.03 * float(i)), Color(RED, 0.07))
		draw_line(c - Vector2(s * 0.22, 0), c + Vector2(s * 0.22, 0), Color(RED, 0.35), s * 0.004)


	func _draw_bright() -> void:
		var stops := [[0.0, Color(1.0, 0.78, 0.42)], [0.45, Color(0.98, 0.45, 0.4)], [0.8, Color(0.55, 0.2, 0.45)], [1.0, Color(0.25, 0.1, 0.3)]]
		for i in stops.size() - 1:
			var a: Array = stops[i]
			var b: Array = stops[i + 1]
			draw_polygon(PackedVector2Array([Vector2(0, s * a[0]), Vector2(s, s * a[0]), Vector2(s, s * b[0]), Vector2(0, s * b[0])]),
				PackedColorArray([a[1], a[1], b[1], b[1]]))
		# Sun-glow behind the eye.
		var c := eye * s
		for i in 30:
			var k := 1.0 - float(i) / 30.0
			draw_circle(c, s * 0.42 * k, Color(1.0, 0.92, 0.7, 0.02))
		# Skyline: two depths of black-violet towers along the bottom.
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		for layer in 2:
			var col := Color(0.32, 0.12, 0.3, 0.55) if layer == 0 else Color(0.06, 0.03, 0.08)
			var x := -s * 0.02
			while x < s:
				var w := s * rng.randf_range(0.05, 0.11)
				var h := s * (rng.randf_range(0.16, 0.34) if layer == 0 else rng.randf_range(0.07, 0.17))
				draw_rect(Rect2(x, s - h, w, h), col)
				x += w + s * rng.randf_range(0.0, 0.015)
		# The eye: dark housing, red iris, hot core, scan line.
		draw_circle(c, s * 0.08, Color(0.08, 0.03, 0.05))
		draw_arc(c, s * 0.08, 0, TAU, 64, Color(0.08, 0.03, 0.05), s * 0.012)
		draw_circle(c, s * 0.05, Color(0.75, 0.06, 0.05))
		draw_circle(c, s * 0.028, RED)
		draw_circle(c, s * 0.012, Color(1, 0.9, 0.85))
		draw_line(c - Vector2(s * 0.24, 0), c + Vector2(s * 0.24, 0), Color(0.6, 0.04, 0.04, 0.6), s * 0.005)


## Glass pane being smashed: tinted pane, a cyan edge, cracks from the
## impact point, shards flying forward with glints.
class Glass extends Node2D:
	var s: float = 1024.0
	var impact := Vector2(0.53, 0.47)
	func _draw() -> void:
		var x0 := s * 0.47
		var x1 := s * 0.6
		var pane := PackedVector2Array([Vector2(x0, s * 0.06), Vector2(x1, s * 0.02), Vector2(x1, s * 0.98), Vector2(x0, s * 0.94)])
		draw_colored_polygon(pane, Color(0.25, 0.55, 0.7, 0.13))
		draw_line(pane[0], pane[3], Color(CYAN, 0.7), s * 0.006)
		draw_line(pane[1], pane[2], Color(CYAN, 0.25), s * 0.003)
		draw_colored_polygon(PackedVector2Array([Vector2(x0 + s * 0.01, s * 0.06), Vector2(x0 + s * 0.04, s * 0.055),
			Vector2(x0 + s * 0.04, s * 0.94), Vector2(x0 + s * 0.01, s * 0.94)]), Color(1, 1, 1, 0.06))
		var c := impact * s
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 16:
			var a := float(i) / 16.0 * TAU + rng.randf_range(-0.15, 0.15)
			var p := c
			var pts := PackedVector2Array([p])
			for k in 4:
				p += Vector2.from_angle(a + rng.randf_range(-0.3, 0.3)) * s * rng.randf_range(0.04, 0.09)
				p.x = clampf(p.x, x0, x1)
				pts.append(p)
			draw_polyline(pts, Color(0.8, 0.97, 1.0, 0.55), s * 0.0025)
		for r in [0.06, 0.12]:
			draw_arc(c, s * r, 0, TAU, 24, Color(0.8, 0.97, 1.0, 0.3), s * 0.002)
		draw_circle(c, s * 0.09, Color(CYAN, 0.12))
		draw_circle(c, s * 0.04, Color(1, 1, 1, 0.25))
		# Shards flying forward (right), bigger near, with lit edges.
		for i in 18:
			var d := Vector2(rng.randf_range(0.04, 0.36), rng.randf_range(-0.3, 0.3)) * s
			var p := c + d
			var r := s * rng.randf_range(0.012, 0.035) * (1.0 - d.length() / s)
			var ang := rng.randf_range(0, TAU)
			var tri := PackedVector2Array([p + Vector2.from_angle(ang) * r * 1.6, p + Vector2.from_angle(ang + 2.3) * r, p + Vector2.from_angle(ang + 4.0) * r * 0.8])
			draw_colored_polygon(tri, Color(0.08, 0.16, 0.22, 0.9))
			draw_line(tri[0], tri[1], Color(0.85, 0.98, 1.0, 0.85), s * 0.0025)
		# Speed streaks behind him.
		for i in 9:
			var y := s * (0.28 + 0.06 * float(i) + rng.randf_range(-0.02, 0.02))
			var l := s * rng.randf_range(0.1, 0.28)
			var x1s := s * 0.45 - rng.randf_range(0.0, 0.08) * s
			draw_polygon(PackedVector2Array([Vector2(x1s - l, y - 1.0), Vector2(x1s, y - s * 0.002), Vector2(x1s, y + s * 0.002), Vector2(x1s - l, y + 1.0)]),
				PackedColorArray([Color(CYAN, 0.0), Color(CYAN, 0.35), Color(CYAN, 0.35), Color(CYAN, 0.0)]))


var _jobs: Array = []


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_run.call_deferred()


func _vp(size: Vector2i, transparent: bool) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = transparent
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_2d = Viewport.MSAA_4X
	root.add_child(vp)
	return vp


func _runner(parent: Node, pos: Vector2, ppu: float, rim: Color, body: Color) -> SilhouetteModel:
	var m := SilhouetteModel.new()
	m.character = "castro"
	m.px_per_unit = ppu
	m.res_scale = 1.0
	m.position = pos
	m.rim_color = rim
	m.body_color = body
	m.start_clip = ""
	parent.add_child(m)
	return m


## The hero composition, in a square of side s placed at `origin`, scaled.
func _hero(vp: Node, s: float, origin: Vector2, bg: bool, glass: bool, runner: bool, mono: bool = false, bright: bool = false) -> SilhouetteModel:
	var holder := Node2D.new()
	holder.position = origin
	vp.add_child(holder)
	if bg:
		var b := Bg.new()
		b.s = s
		b.bright = bright
		holder.add_child(b)
	if glass:
		var g := Glass.new()
		g.s = s
		holder.add_child(g)
	if runner:
		var col := Color.WHITE if mono else INK
		var rim := Color(1, 1, 1, 0.0) if mono else Color(CYAN, 1.0)
		return _runner(holder, Vector2(s * 0.5, s * 0.86), s * 0.33, rim, col)
	return null


func _pose(m: SilhouetteModel) -> void:
	if m == null:
		return
	m.facing = 1
	m.segment("jump", 0.34, 0.341, 0.01, 0.0)


func _save(vp: SubViewport, path: String) -> void:
	var img := vp.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + path))
	print("wrote ", OUT + path, " ", img.get_size())


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	# Full icon (1024): everything.
	var v1 := _vp(Vector2i(1024, 1024), false)
	var m1 := _hero(v1, 1024.0, Vector2.ZERO, true, true, true, false, true)
	# Adaptive background (432): bg only, art scaled to the layer.
	var v2 := _vp(Vector2i(432, 432), false)
	_hero(v2, 432.0, Vector2.ZERO, true, false, false, false, true)
	# Adaptive foreground (432): glass + runner inside the safe zone (~66%).
	var v3 := _vp(Vector2i(432, 432), true)
	var fs := 432.0 * 0.7
	var m3 := _hero(v3, fs, Vector2.ONE * (432.0 - fs) * 0.5, false, true, true)
	# Monochrome (432): white runner silhouette.
	var v4 := _vp(Vector2i(432, 432), true)
	var m4 := _hero(v4, fs, Vector2.ONE * (432.0 - fs) * 0.5, false, false, true, true)
	# Splash (1920x1080): hero on the left, wordmark on the right.
	var v5 := _vp(Vector2i(1920, 1080), false)
	var bgr := ColorRect.new()
	bgr.color = Color(0.02, 0.025, 0.04)
	bgr.size = Vector2(1920, 1080)
	v5.add_child(bgr)
	var m5 := _hero(v5, 1080.0, Vector2(140, 0), true, true, true)
	var word := Node2D.new()
	word.draw.connect(func() -> void:
		var t := "BLACKGLASS"
		var fsz := 132
		var w := FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var x := 1880.0 - w
		for i in 5:
			word.draw_string(FONT, Vector2(x, 560), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(CYAN, 0.05))
		word.draw_string(FONT, Vector2(x, 560), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.94, 0.98, 1.0))
		word.draw_rect(Rect2(x, 590, w, 4), Color(CYAN, 0.8))
		var sub := "ESCAPE THE DISTRICT"
		var sw := FONT_MED.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		word.draw_string(FONT_MED, Vector2(1880.0 - sw, 650), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(CYAN, 0.85))
		# Credits.
		var by := "A GAME BY CIPHER-D-DEV"
		var bw := FONT.get_string_size(by, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		word.draw_string(FONT, Vector2(1880.0 - bw, 760), by, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.94, 0.98, 1.0, 0.92))
		var foot := "MAVULY HACKATHON 2026  ·  MADE WITH GODOT ENGINE"
		var fw := FONT_MED.get_string_size(foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		word.draw_string(FONT_MED, Vector2(1880.0 - fw, 1030), foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.7, 0.8, 0.88, 0.7)))
	v5.add_child(word)

	await _frames(3)
	for m in [m1, m3, m4, m5]:
		_pose(m)
	await _frames(20)
	_save(v1, "icon_1024.png")
	_save(v2, "adaptive_background_432.png")
	_save(v3, "adaptive_foreground_432.png")
	_save(v4, "adaptive_monochrome_432.png")
	_save(v5, "splash_1920x1080.png")
	var small := v1.get_texture().get_image()
	small.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	small.save_png(ProjectSettings.globalize_path(OUT + "icon_192.png"))
	quit()
