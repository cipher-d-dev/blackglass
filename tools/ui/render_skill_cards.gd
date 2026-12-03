extends SceneTree
## Renders the still previews for the glass skill cards from Castro's real
## mocap: a multi-exposure "chronophoto" of each move (earlier poses fainter),
## white on transparent, so the card can tint it. Writes
## assets/ui/skills/<skill>.png (360x200).
##
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##   --resolution 1280x720 --script res://tools/ui/render_skill_cards.gd

const OUT := "res://assets/ui/skills/"
const W := 720
const H := 400
const BASE := 340.0
const PPU := 88.0
const INK := Color(1, 1, 1)


class Props extends Node2D:
	var shapes: Array = []  # [kind, data...]
	var gear: Array = []    # [mode, model, alpha]
	var gear_scale: float = 1.0
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		for s in shapes:
			match s[0]:
				"rect": draw_rect(s[1], Color(1, 1, 1, s[2]))
				"line": draw_line(s[1], s[2], Color(1, 1, 1, s[3]), s[4], true)
				"dot": draw_circle(s[1], s[2], Color(1, 1, 1, s[3]))
		for g in gear:
			var m: SilhouetteModel = g[1]
			var hands: Array[Vector2] = [m.bone_2d("LeftHand") + m.position, m.bone_2d("RightHand") + m.position]
			if is_nan(hands[0].x):
				continue
			var grip: Vector2 = (hands[0] + hands[1]) * 0.5
			var c := Color(1, 1, 1, g[2])
			# The gear is drawn at game scale (46 px/m): match the model.
			draw_set_transform(grip * (1.0 - gear_scale), 0.0, Vector2.ONE * gear_scale)
			if g[0] == 0:
				FlightGear.draw_glider(self, 1.0, 0.3, 1.0, grip, hands, c, c)
			else:
				FlightGear.draw_parachute(self, 1.0, 0.0, grip, hands, c, c)
			draw_set_transform(Vector2.ZERO)


var _root: Node2D


func _init() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	_run.call_deferred()


func _model(pos: Vector2, clip: String, t: float, alpha: float, rot: float = 0.0, ppu: float = PPU) -> SilhouetteModel:
	var m := SilhouetteModel.new()
	m.px_per_unit = ppu
	m.view_units = 3.6
	m.res_scale = 1.0
	m.body_color = INK
	m.rim_color = Color(1, 1, 1, 0)
	m.position = pos
	m.rotation = rot
	m.modulate.a = alpha
	_root.add_child(m)
	m.segment(clip, t, t + 0.001, 0.01, 0.0)
	return m


func _shot(name: String, build: Callable) -> void:
	_root = Node2D.new()
	root.add_child(_root)
	var props := Props.new()
	_root.add_child(props)
	build.call(props)
	for i in 12:
		await process_frame
	var img := root.get_viewport().get_texture().get_image().get_region(Rect2i(0, 0, W, H))
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(1, 1, 1, maxf(c.r, maxf(c.g, c.b))))
	img.resize(W / 2, H / 2, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("wrote ", name)
	_root.queue_free()
	await process_frame


func _chrono(clip: String, times: Array, xs: Array, y: float = BASE) -> void:
	for i in times.size():
		var a := 0.3 + 0.7 * float(i) / float(times.size() - 1)
		_model(Vector2(xs[i], y), clip, times[i], a)


func _run() -> void:
	await _shot("speed_vault", func(p: Props) -> void:
		p.shapes.append(["rect", Rect2(320, BASE - 52, 70, 52), 0.55])
		p.shapes.append(["line", Vector2(40, BASE + 2), Vector2(680, BASE + 2), 0.5, 3.0])
		_chrono("vault_2", [0.3, 0.5, 0.68, 0.86], [150, 270, 400, 530]))
	await _shot("wall_flip", func(p: Props) -> void:
		p.shapes.append(["rect", Rect2(520, BASE - 120, 160, 120), 0.55])
		p.shapes.append(["line", Vector2(40, BASE + 2), Vector2(520, BASE + 2), 0.5, 3.0])
		_chrono("flip", [0.5, 0.8, 1.1, 1.4], [170, 280, 390, 520]))
	await _shot("dive_roll", func(p: Props) -> void:
		p.shapes.append(["rect", Rect2(330, 0, 34, BASE - 110), 0.55])
		p.shapes.append(["rect", Rect2(330, BASE - 34, 34, 34), 0.55])
		p.shapes.append(["line", Vector2(40, BASE + 2), Vector2(680, BASE + 2), 0.5, 3.0])
		_chrono("vault_3", [0.7, 1.0, 1.3, 1.7], [140, 270, 410, 560]))
	await _shot("bar_swing", func(p: Props) -> void:
		p.shapes.append(["line", Vector2(120, 40), Vector2(600, 40), 0.8, 5.0])
		var angles := [-0.95, -0.25, 0.5]
		for i in 3:
			var pivot := Node2D.new()
			pivot.position = Vector2(200 + i * 160, 40)
			pivot.rotation = angles[i]
			pivot.modulate.a = 0.35 + 0.32 * i
			_root.add_child(pivot)
			var m := _model(Vector2(0, 165), "hang", 0.4, 1.0, 0.0, 70.0)
			m.reparent(pivot, false))
	await _shot("rail_grind", func(p: Props) -> void:
		p.shapes.append(["line", Vector2(60, BASE - 6), Vector2(660, BASE - 6), 0.85, 5.0])
		for i in 7:
			p.shapes.append(["dot", Vector2(150 + i * 60, BASE - 4 + (i % 2) * 4), 3.0, 0.6])
		_chrono("slide", [0.6, 0.6, 0.6], [180, 340, 500], BASE - 8))
	await _shot("glider", func(p: Props) -> void:
		p.gear_scale = 60.0 / 46.0
		var a := _model(Vector2(230, 300), "hang", 0.4, 0.4, 0.0, 60.0)
		var b := _model(Vector2(480, 360), "hang", 0.4, 1.0, 0.0, 60.0)
		p.gear.append([0, a, 0.4])
		p.gear.append([0, b, 1.0]))
	await _shot("parachute", func(p: Props) -> void:
		p.gear_scale = 50.0 / 46.0
		var b := _model(Vector2(360, 390), "hang", 0.4, 1.0, 0.0, 50.0)
		for i in 3:
			p.shapes.append(["line", Vector2(150 + i * 30, 330 + i * 12), Vector2(250 + i * 30, 330 + i * 12), 0.25, 2.0])
		p.gear.append([1, b, 1.0]))
	quit()
