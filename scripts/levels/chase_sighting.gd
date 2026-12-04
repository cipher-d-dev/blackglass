class_name ChaseSighting
extends Node2D
## District 12: Kael catches sight of Hale, running along the train roofs
## ahead with Iris over his shoulder. When Kael passes this node's x they
## appear `ahead` px in front of him; Hale runs, Iris cries out, and the gap
## closes, until Hale reaches `vanish_x` and is gone: down a roof hatch
## ("hatch") or into the dark of a tunnel mouth ("tunnel"). Then Kael runs on.

@export var level: Level
@export var ahead: float = 680.0
@export var vanish_x: float = 0.0
@export_enum("hatch", "tunnel") var vanish: String = "hatch"
@export var lines: PackedStringArray = ["KAEL!"]
## Hale looks back over his shoulder before he goes.
@export var glance: bool = false

const HALE_RIM := Color(1.0, 0.32, 0.25, 0.55)
const IRIS_RIM := Color(0.85, 0.9, 1.0, 0.7)
const IRIS_COL := Color(0.85, 0.92, 1.0)
## Iris over his shoulder: her hips on his shoulder, lying across it.
const SHOULDER := Vector2(4, -58)

var _hale: SilhouetteModel
var _iris: SilhouetteModel
var _state: int = 0   ## 0 waiting, 1 running, 2 gone
var _x: float = 0.0
var _y: float = 0.0
var _vy: float = 0.0
var _t: float = 0.0
var _line_t: float = -1.0
var _line: String = ""
var _line_i: int = 0
var _hatch_open: float = 0.0
var _hatch_y: float = 0.0
var _glanced: bool = false
## Current jump: [x0, x1, y0, y1, height], or empty while running.
var _arc: Array = []


func _ready() -> void:
	z_index = 2
	if vanish == "hatch":
		_hatch_y = _roof_at(vanish_x, -200.0)


func _physics_process(delta: float) -> void:
	var p := level.player if level != null else null
	if p == null:
		return
	match _state:
		0:
			if p.global_position.x > global_position.x and level.running:
				_start(p)
		1:
			_run(p, delta)
	if _line_t >= 0.0:
		_line_t += delta
		if _line_t > 1.8:
			_line_t = -1.0
	if vanish == "hatch" and _state == 2:
		_hatch_open = move_toward(_hatch_open, 0.0, delta * 6.0)
	queue_redraw()


func _start(p: PlayerController) -> void:
	_state = 1
	_x = p.global_position.x + ahead
	_y = _roof_at(_x, p.global_position.y)
	var g := _ground_at(_x, p.global_position.y)
	if is_nan(g):
		# Spawned over a gap: start him on the next roof.
		var x := _x
		while is_nan(g) and x < _x + 600.0:
			x += 20.0
			g = _ground_at(x, p.global_position.y)
		_x = x
	_y = g if not is_nan(g) else p.global_position.y
	_hale = _model("hale", HALE_RIM)
	_hale.play("sprint", 0.0, 1.1)
	_iris = _model("iris", IRIS_RIM)
	_iris.play("fall", 0.0, 0.7)
	_iris.rotation = -PI * 0.5
	_iris.z_index = 1
	_place()
	_say(0)
	Audio.sfx(&"lock_on", null, -6.0)


## Hale keeps a shrinking lead on Kael: he's always about to be caught.
func _run(p: PlayerController, delta: float) -> void:
	_t += delta
	var total := maxf(vanish_x - (global_position.x + ahead), 1.0)
	var k := clampf((_x - (global_position.x + ahead)) / total, 0.0, 1.0)
	var gap := lerpf(ahead, 260.0, k)
	var want := p.global_position.x + gap
	var speed := clampf((want - _x) * 3.0, 300.0, 720.0)
	_x = minf(_x + speed * delta, vanish_x)
	# He only ever stands on a roof: every gap and step is a jump arc.
	if not _arc.is_empty():
		var k2 := clampf((_x - _arc[0]) / maxf(_arc[1] - _arc[0], 1.0), 0.0, 1.0)
		_y = lerpf(_arc[2], _arc[3], k2) - _arc[4] * 4.0 * k2 * (1.0 - k2)
		if k2 >= 1.0:
			_y = _arc[3]
			_arc = []
			_hale.play("sprint", 0.12, 1.1)
	else:
		var here := _ground_at(_x, _y)
		if not is_nan(here):
			_y = here
		var next := _ground_at(_x + 40.0, _y)
		if is_nan(next):
			# A gap: find the far side and leap it.
			var x := _x + 60.0
			while x < _x + 900.0:
				var g := _ground_at(x, _y)
				if not is_nan(g):
					_leap(x + 40.0, g, 70.0)
					break
				x += 20.0
		elif next < _y - 20.0:
			_leap(_x + 110.0, next, 60.0)   # up onto a taller car
		elif next > _y + 20.0:
			_leap(_x + 110.0, next, 30.0)   # down a level
	_place()
	if _line_i == 0 and k > 0.45 and lines.size() > 1:
		_say(1)
	if glance and k > 0.8 and not _glanced:
		_glanced = true
		_hale.facing = -1
		_hale.segment("threaten", 0.3, 0.32, 1.0, 0.15)
		get_tree().create_timer(0.45).timeout.connect(func() -> void:
			if is_instance_valid(_hale) and _state == 1:
				_hale.facing = 1
				_hale.play("sprint", 0.15, 1.1))
	if _x >= vanish_x:
		_gone()


func _leap(to_x: float, to_y: float, height: float) -> void:
	_arc = [_x, maxf(to_x, _x + 40.0), _y, to_y, height]
	_hale.play("jump", 0.08, 1.0)


## The roof right under x near height y (NAN: nothing there). Only looks
## near his own level, so a tunnel ceiling or a gantry overhead is ignored.
func _ground_at(x: float, y: float) -> float:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, y - 160.0), Vector2(x, y + 200.0))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return NAN
	return hit.position.y


func _place() -> void:
	_hale.global_position = Vector2(_x, _y)
	_iris.global_position = _hale.global_position + SHOULDER + Vector2(40, 0)


func _gone() -> void:
	_state = 2
	var tw := create_tween().set_parallel(true)
	if vanish == "hatch":
		_hatch_open = 1.0
		Audio.sfx(&"land_hard", null, -4.0)
		_hale.play("fall", 0.1)
		tw.tween_property(_hale, "global_position:y", _y + 90.0, 0.35).set_ease(Tween.EASE_IN)
		tw.tween_property(_iris, "global_position:y", _iris.global_position.y + 90.0, 0.35).set_ease(Tween.EASE_IN)
		tw.tween_property(_hale, "modulate:a", 0.0, 0.25).set_delay(0.12)
		tw.tween_property(_iris, "modulate:a", 0.0, 0.25).set_delay(0.12)
		tw.chain().tween_callback(func() -> void:
			Audio.sfx(&"head_bump", null, 0.0))
	else:
		# Into the dark of the tunnel.
		tw.tween_property(_hale, "global_position:x", _x + 160.0, 0.35)
		tw.tween_property(_iris, "global_position:x", _iris.global_position.x + 160.0, 0.35)
		tw.tween_property(_hale, "modulate:a", 0.0, 0.3)
		tw.tween_property(_iris, "modulate:a", 0.0, 0.3)
		Audio.sfx(&"whoosh", null, -4.0)
	tw.chain().tween_callback(func() -> void:
		_hale.queue_free()
		_iris.queue_free())


func _say(i: int) -> void:
	if i >= lines.size():
		return
	_line_i = i
	_line = lines[i]
	_line_t = 0.0
	Audio.sfx(&"type_tick", null, -2.0)


func _model(character: String, rim: Color) -> SilhouetteModel:
	var m := SilhouetteModel.new()
	m.character = character
	m.rim_color = rim
	m.z_index = 1
	level.add_child(m)
	return m


## Top of whatever is under x (the highest surface), or `fallback`.
func _roof_at(x: float, fallback: float) -> float:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, -700.0), Vector2(x, 600.0))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit.is_empty() or hit.position.y > 300.0:
		return fallback
	return hit.position.y


func _draw() -> void:
	# The hatch on the roof: a lid that flips open as they drop through.
	if vanish == "hatch":
		var hx := vanish_x - global_position.x
		var hy := _hatch_y - global_position.y
		draw_rect(Rect2(hx - 34, hy - 4, 68, 6), Color(0.02, 0.02, 0.03))
		draw_rect(Rect2(hx - 34, hy - 4, 68, 6), Color(1, 0.7, 0.4, 0.5), false, 1.0)
		var lid := Vector2.from_angle(-PI * 0.5 * _hatch_open - 0.02) * 66.0
		draw_line(Vector2(hx - 34, hy - 4), Vector2(hx - 34, hy - 4) + lid * Vector2(1, 1), Color(0.02, 0.02, 0.03), 6.0)
		if _hatch_open > 0.1:
			draw_rect(Rect2(hx - 30, hy - 2, 60, 4), Color(1, 0.6, 0.3, 0.6 * _hatch_open))
	# Iris's cry, over her.
	if _line_t >= 0.0 and _iris != null and is_instance_valid(_iris):
		var a := clampf(minf(_line_t / 0.12, (1.8 - _line_t) / 0.4), 0.0, 1.0)
		var f := CinematicUI.FONT_SEMI
		var size := 30
		# Sized to the line, centred over her: never clipped.
		var w := f.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var at := _iris.global_position - global_position + Vector2(-w * 0.5, -70)
		draw_string_outline(f, at, _line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(0, 0, 0, 0.8 * a))
		draw_string(f, at, _line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(IRIS_COL, a))
