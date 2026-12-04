class_name PlayerFX
extends Node2D
## Movement effects drawn in world space: landing dust, slide dust trails,
## wall-run scuffs, trick sparkles, head-bump debris and a respawn shimmer.
## Cheap custom particles (no textures). Listens to the player's signals.

@export var player: PlayerController

const DUST := Color(0.62, 0.66, 0.72)
const CYAN := Color(0.45, 0.92, 1.0)

var _parts: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _trail_clock: float = 0.0


func _ready() -> void:
	top_level = true
	z_index = 4
	if player == null:
		player = get_parent() as PlayerController
	if player == null:
		return
	player.landed.connect(func(impact: float) -> void:
		if impact > 320.0:
			_dust(player.global_position, clampf(impact / 1200.0, 0.3, 1.0), 10 + int(impact / 90.0)))
	player.jumped.connect(func(kind: StringName) -> void:
		if kind != &"wall":
			_dust(player.global_position, 0.35, 6)
		else:
			_scuff(player.global_position + Vector2(-float(player.facing) * 12.0, -30), 8))
	player.head_bumped.connect(func() -> void:
		_debris(player.global_position + Vector2(0, -PlayerController.STAND_SIZE.y), 8))
	player.trick_performed.connect(func(_n: String) -> void:
		_rings.append({"pos": player.global_position + Vector2(0, -40), "age": 0.0, "size": 70.0, "color": CYAN}))
	player.respawned.connect(func() -> void:
		_rings.append({"pos": player.global_position + Vector2(0, -40), "age": 0.0, "size": 50.0, "color": CYAN}))


func _physics_process(delta: float) -> void:
	if player != null:
		_trail_clock += delta
		var st := player.state
		if _trail_clock > 0.035:
			_trail_clock = 0.0
			if st == PlayerController.State.SLIDE:
				_dust(player.global_position + Vector2(-float(player.facing) * 14.0, 0), 0.25, 2)
			elif st == PlayerController.State.WALL_RUN:
				_scuff(player.global_position + Vector2(float(player.wall_dir) * 14.0, -10), 2)
			elif st == PlayerController.State.TRICK:
				_sparkle(player.global_position + Vector2(randf_range(-10, 10), randf_range(-70, -10)), 2)
	for p in _parts:
		p.vel = (p.vel as Vector2) + Vector2(0, float(p.grav)) * delta
		p.vel = (p.vel as Vector2) * (1.0 - float(p.drag) * delta)
		p.pos = (p.pos as Vector2) + (p.vel as Vector2) * delta
		p.age = float(p.age) + delta
	_parts = _parts.filter(func(p: Dictionary) -> bool: return float(p.age) < float(p.life))
	for r in _rings:
		r.age = float(r.age) + delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return float(r.age) < 0.45)
	queue_redraw()


func _dust(at: Vector2, strength: float, count: int) -> void:
	for i in count:
		var dir := -1.0 if i % 2 == 0 else 1.0
		_parts.append({"kind": "dust", "pos": at + Vector2(randf_range(-8, 8), -2),
			"vel": Vector2(dir * randf_range(40, 170) * strength, randf_range(-60, -10) * strength),
			"grav": 60.0, "drag": 3.5, "age": 0.0, "life": randf_range(0.35, 0.7), "size": randf_range(4, 9) * (0.6 + strength)})


func _scuff(at: Vector2, count: int) -> void:
	for i in count:
		_parts.append({"kind": "spark", "pos": at, "vel": Vector2(randf_range(-90, 90), randf_range(20, 120)),
			"grav": 400.0, "drag": 1.0, "age": 0.0, "life": randf_range(0.15, 0.35), "size": 2.0})


func _debris(at: Vector2, count: int) -> void:
	for i in count:
		_parts.append({"kind": "chip", "pos": at + Vector2(randf_range(-10, 10), 0), "vel": Vector2(randf_range(-80, 80), randf_range(0, 80)),
			"grav": 900.0, "drag": 0.5, "age": 0.0, "life": 0.6, "size": randf_range(2, 4)})


func _sparkle(at: Vector2, count: int) -> void:
	for i in count:
		_parts.append({"kind": "sparkle", "pos": at, "vel": Vector2(randf_range(-30, 30), randf_range(-40, 10)),
			"grav": 0.0, "drag": 2.0, "age": 0.0, "life": 0.4, "size": randf_range(1.5, 3.0)})


func _draw() -> void:
	for p in _parts:
		var t := float(p.age) / float(p.life)
		var a := 1.0 - t
		var pos: Vector2 = p.pos
		match String(p.kind):
			"dust":
				Draw2D.circle(self, pos, float(p.size) * (0.6 + t), Color(DUST, 0.22 * a))
			"spark":
				Draw2D.line(self, pos, pos - (p.vel as Vector2) * 0.03, Color(1.0, 0.85, 0.6, a), 1.5)
			"chip":
				Draw2D.rect(self, Rect2(pos, Vector2.ONE * float(p.size)), Color(0.5, 0.55, 0.6, a))
			"sparkle":
				var s := float(p.size)
				Draw2D.line(self, pos + Vector2(-s, 0), pos + Vector2(s, 0), Color(CYAN, a), 1.0)
				Draw2D.line(self, pos + Vector2(0, -s), pos + Vector2(0, s), Color(CYAN, a), 1.0)
	for r in _rings:
		var t := float(r.age) / 0.45
		Draw2D.arc(self, r.pos, float(r.size) * (0.4 + t), 0, TAU, 40, Color(r.color as Color, 0.6 * (1.0 - t)), 2.0, true)
