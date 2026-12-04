class_name Explosion
extends Node2D
## A building-scale blast for the film: white-hot flash, a churning
## noise-shaded fireball that cools into smoke, secondary fire bursts, a
## shockwave ring, tumbling glowing debris with trails, rising embers and a
## smoke column that keeps billowing. Call detonate().

const SHADER := preload("res://assets/effects/shaders/fire_cloud.gdshader")

@export var scale_factor: float = 1.0

var _age: float = -1.0
var _puffs: Array[Dictionary] = []
var _debris: Array[Dictionary] = []
var _embers: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _fx: Node2D


func _ready() -> void:
	_rng.seed = 77
	_fx = Node2D.new()
	_fx.draw.connect(_draw_fx)
	_fx.z_index = 1
	add_child(_fx)
	# Compile the fire shader now (an invisible quad), not at detonation.
	var warm := ColorRect.new()
	warm.size = Vector2(2, 2)
	var wm := ShaderMaterial.new()
	wm.shader = SHADER
	wm.set_shader_parameter("alpha", 0.0)
	warm.material = wm
	add_child(warm)
	get_tree().create_timer(1.0).timeout.connect(warm.queue_free)


func _puff(pos: Vector2, size: float, vel: Vector2, grow: float, heat: float, cool: float, delay: float, life: float) -> void:
	var rect := ColorRect.new()
	rect.size = Vector2.ONE * 256.0
	rect.pivot_offset = rect.size * 0.5
	rect.position = -rect.size * 0.5
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("seed", _rng.randf() * 50.0)
	m.set_shader_parameter("heat", heat)
	m.set_shader_parameter("alpha", 0.0)
	rect.material = m
	var holder := Node2D.new()
	holder.position = pos
	holder.add_child(rect)
	add_child(holder)
	move_child(holder, 0)
	holder.visible = false
	_puffs.append({"node": holder, "mat": m, "pos": pos, "vel": vel, "size": size, "grow": grow,
		"heat": heat, "cool": cool, "delay": delay, "life": life, "t": 0.0})


func detonate() -> void:
	_age = 0.0
	var s := scale_factor
	# Main fireball + secondary bursts, then a rising, spreading smoke column.
	_puff(Vector2.ZERO, 340.0 * s, Vector2(0, -18) * s, 0.35, 1.0, 0.75, 0.0, 99.0)
	for i in 5:
		var a := _rng.randf_range(-PI, 0.0)
		_puff(Vector2.from_angle(a) * 90.0 * s, _rng.randf_range(150, 220) * s, Vector2.from_angle(a) * 60.0 * s,
			0.4, 0.95, 1.1, _rng.randf_range(0.04, 0.25), 99.0)
	for i in 12:
		_puff(Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-80, 0)) * s, _rng.randf_range(160, 260) * s,
			Vector2(_rng.randf_range(-22, 22), _rng.randf_range(-70, -38)) * s, 0.28, 0.35, 0.8, 0.35 + float(i) * 0.14, 99.0)
	for i in 34:
		var a := _rng.randf_range(-PI * 0.95, -PI * 0.05)
		_debris.append({"p": Vector2.ZERO, "v": Vector2.from_angle(a) * _rng.randf_range(260, 720) * s,
			"r": _rng.randf_range(0, TAU), "w": _rng.randf_range(-12, 12), "size": _rng.randf_range(3, 9) * s, "trail": []})
	for i in 60:
		_embers.append({"p": Vector2(_rng.randf_range(-120, 120), _rng.randf_range(-60, 40)) * s,
			"v": Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-140, -40)) * s, "ph": _rng.randf() * TAU})


func _process(delta: float) -> void:
	if _age < 0.0:
		return
	_age += delta
	for p in _puffs:
		if _age < float(p.delay):
			continue
		p.t = float(p.t) + delta
		var t: float = p.t
		var node: Node2D = p.node
		node.visible = true
		p.pos = (p.pos as Vector2) + (p.vel as Vector2) * delta
		p.vel = (p.vel as Vector2) * (1.0 - 0.6 * delta)
		node.position = p.pos
		# Fast blow-up, then slow billowing growth.
		var grow := 1.0 - exp(-t * 7.0) + float(p.grow) * t
		var px := float(p.size) * clampf(grow, 0.05, 3.0) / 256.0
		node.scale = Vector2(px, px)
		node.rotation = sin(t * 0.3 + float(p.delay) * 5.0) * 0.2
		var m: ShaderMaterial = p.mat
		m.set_shader_parameter("age", t + float(p.delay) * 3.0)
		m.set_shader_parameter("heat", maxf(float(p.heat) * exp(-t * float(p.cool)), 0.0))
		m.set_shader_parameter("alpha", clampf(t * 8.0, 0.0, 1.0) * clampf(1.0 - (t - 5.0) * 0.2, 0.55, 1.0))
	for d in _debris:
		d.v = (d.v as Vector2) + Vector2(0, 620.0 * scale_factor) * delta
		d.p = (d.p as Vector2) + (d.v as Vector2) * delta
		d.r = float(d.r) + float(d.w) * delta
		(d.trail as Array).push_front(d.p)
		if (d.trail as Array).size() > 7:
			(d.trail as Array).pop_back()
	for e in _embers:
		e.p = (e.p as Vector2) + ((e.v as Vector2) + Vector2(sin(_age * 2.0 + float(e.ph)) * 30.0, 0)) * delta
	_fx.queue_redraw()


func _draw_fx() -> void:
	if _age < 0.0:
		return
	var s := scale_factor
	var t := _age
	# Flash and shockwave.
	if t < 0.35:
		var k := 1.0 - t / 0.35
		Draw2D.circle(_fx, Vector2.ZERO, 260.0 * s * (0.4 + t * 2.0), Color(1, 0.95, 0.85, 0.35 * k))
		Draw2D.circle(_fx, Vector2.ZERO, 90.0 * s, Color(1, 1, 0.95, k))
	if t < 0.9:
		var rr := 40.0 + t * 1100.0 * s
		var a := (1.0 - t / 0.9)
		Draw2D.arc(_fx, Vector2.ZERO, rr, 0, TAU, 64, Color(1, 0.85, 0.7, 0.35 * a), 10.0 * a + 2.0)
		Draw2D.arc(_fx, Vector2.ZERO, rr * 0.92, 0, TAU, 64, Color(1, 1, 1, 0.12 * a), 24.0 * a)
	# Debris: dark tumbling chunks with glowing trails early on.
	var hot := clampf(1.0 - t / 1.6, 0.0, 1.0)
	for d in _debris:
		var tr: Array = d.trail
		for i in range(tr.size() - 1):
			var k2 := 1.0 - float(i) / float(tr.size())
			Draw2D.line(_fx, tr[i], tr[i + 1], Color(1.0, 0.6, 0.25, 0.7 * k2 * hot), float(d.size) * 0.5 * k2 + 1.0)
		var p: Vector2 = d.p
		var r: float = d.r
		var sz: float = d.size
		var poly := PackedVector2Array()
		for j in 5:
			poly.append(p + Vector2.from_angle(r + float(j) * 1.3).rotated(0.0) * sz * (0.7 + 0.3 * float(j % 2)))
		Draw2D.colored_polygon(_fx, poly, Color(0.06, 0.04, 0.04).lerp(Color(1.0, 0.55, 0.2), hot * 0.6))
	# Embers drifting up.
	if t > 0.4:
		for e in _embers:
			var f := 0.5 + 0.5 * sin(t * 11.0 + float(e.ph))
			Draw2D.circle(_fx, e.p, 1.6 * s, Color(1.0, 0.7 + 0.2 * f, 0.35, (0.4 + 0.6 * f) * clampf(1.0 - (t - 3.0) * 0.3, 0.0, 1.0)))
