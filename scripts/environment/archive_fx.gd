class_name ArchiveFX
extends Node2D
## The Archive is still being scanned in around Kael: ahead of him, blocks
## fly in from nowhere and lock into the roof edge just before he gets there;
## behind him, the roof sheds fragments that fall into the void.
## Purely visual: the collision is always there.

const WORLD_MASK := 1
const MAX_BITS := 260

@export var ink: Color = Color(0.12, 0.12, 0.14)
@export var ahead: Vector2 = Vector2(260.0, 620.0)   ## Where roofs assemble (x range ahead).
@export var behind: Vector2 = Vector2(300.0, 700.0)  ## Where they crumble (x range behind).
@export var rate: float = 40.0                        ## Bits per second each way.

## [pos, vel, target, age, life, size, kind] kind 0 = assembling, 1 = falling
var _bits: Array = []
var _acc_in := 0.0
var _acc_out := 0.0
var _player: Node2D


func _ready() -> void:
	z_index = 1


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
		if _player == null:
			return
	var p := _player.global_position
	_acc_in += rate * delta
	_acc_out += rate * delta
	while _acc_in >= 1.0:
		_acc_in -= 1.0
		var hit := _roof_at(p.x + randf_range(ahead.x, ahead.y), p.y)
		if not hit.is_empty() and _bits.size() < MAX_BITS:
			var t: Vector2 = hit.position + Vector2(0, -randf_range(0.0, 4.0))
			var from := t + Vector2(randf_range(-160, 160), -randf_range(140, 420))
			_bits.append([from, Vector2.ZERO, t, 0.0, randf_range(0.45, 0.8), randf_range(5, 12), 0])
	while _acc_out >= 1.0:
		_acc_out -= 1.0
		var hit := _roof_at(p.x - randf_range(behind.x, behind.y), p.y)
		if not hit.is_empty() and _bits.size() < MAX_BITS:
			var at: Vector2 = hit.position + Vector2(0, randf_range(-2.0, 30.0))
			_bits.append([at, Vector2(randf_range(-30, 30), randf_range(-40, 20)), at, 0.0, randf_range(1.0, 1.8), randf_range(4, 11), 1])
	for b in _bits:
		b[3] += delta
		if b[6] == 1:
			b[1].y += 600.0 * delta
			b[0] += b[1] * delta
	_bits = _bits.filter(func(b: Array) -> bool: return b[3] < b[4] + (0.35 if b[6] == 0 else 0.0))
	queue_redraw()


func _roof_at(x: float, near_y: float) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, near_y - 500.0), Vector2(x, near_y + 700.0), WORLD_MASK)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit.normal as Vector2).y > -0.7:
		return {}
	return hit


func _draw() -> void:
	for b in _bits:
		var age: float = b[3]
		var life: float = b[4]
		var sz: float = b[5]
		var pos: Vector2
		var a := 1.0
		var spin := 0.0
		if b[6] == 0:
			# Ease into place, spinning down to square, then flash and vanish
			# (the slab is "written").
			var k := clampf(age / life, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - k, 3.0)
			pos = (b[0] as Vector2).lerp(b[2], e)
			spin = (1.0 - e) * 2.4
			a = clampf(age / 0.12, 0.0, 1.0)
			if age > life:
				var f := (age - life) / 0.35
				a = 1.0 - f
				draw_line(pos + Vector2(-sz, 0), pos + Vector2(sz, 0), Color(1, 1, 1, 0.8 * (1.0 - f)), 2.0)
		else:
			pos = b[0]
			spin = age * 2.0
			a = 1.0 - age / life
		var half := sz * 0.5
		var pts := PackedVector2Array()
		for c in [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]:
			pts.append(pos + c.rotated(spin))
		draw_colored_polygon(pts, Color(ink, 0.85 * a))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.45, 0.45, 0.48, 0.6 * a), 1.0)
