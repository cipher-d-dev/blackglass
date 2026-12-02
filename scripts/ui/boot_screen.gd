extends Control
## Phase 1 boot screen: proves the project runs and exports.
## Draws a layered skyline procedurally so no external assets are needed.
## TEMPORARY: replaced by the real main menu in Phase 6.

const BG_TOP := Color(0.012, 0.016, 0.027)
const BG_BOTTOM := Color(0.035, 0.05, 0.075)
const FAR_LAYER := Color(0.055, 0.075, 0.105)
const NEAR_LAYER := Color(0.016, 0.02, 0.03)
const CYAN := Color(0.32, 0.86, 1.0)
const ALERT := Color(1.0, 0.27, 0.18)

@onready var _title: Label = %Title
@onready var _status: Label = %Status
@onready var _version: Label = %Version

var _far_towers: Array[Rect2] = []
var _near_towers: Array[Rect2] = []
var _windows: Array[Rect2] = []
var _time: float = 0.0


func _ready() -> void:
	_version.text = "v%s  ·  Godot %s" % [
		ProjectSettings.get_setting("application/config/version", "0.0.0"),
		Engine.get_version_info().get("string", "?"),
	]
	resized.connect(_build_skyline)
	_build_skyline()
	_title.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_title, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_time += delta
	# Security-alert line pulses slowly; the city lights flicker a little.
	_status.modulate.a = 0.55 + 0.45 * absf(sin(_time * 2.2))
	queue_redraw()


func _build_skyline() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026  # Fixed seed: the same skyline every launch.
	var w := size.x
	var h := size.y
	_far_towers.clear()
	_near_towers.clear()
	_windows.clear()

	var x := -20.0
	while x < w + 20.0:
		var tw := rng.randf_range(40.0, 110.0)
		var th := rng.randf_range(h * 0.25, h * 0.55)
		_far_towers.append(Rect2(x, h - th, tw, th))
		x += tw + rng.randf_range(2.0, 14.0)

	x = -30.0
	while x < w + 30.0:
		var tw := rng.randf_range(70.0, 170.0)
		var th := rng.randf_range(h * 0.12, h * 0.32)
		var tower := Rect2(x, h - th, tw, th)
		_near_towers.append(tower)
		# Sparse lit windows on the near layer only.
		for i in rng.randi_range(0, 4):
			_windows.append(Rect2(
				x + rng.randf_range(8.0, tw - 14.0),
				h - th + rng.randf_range(10.0, th - 10.0),
				6.0, 3.0))
		x += tw + rng.randf_range(0.0, 10.0)


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Vertical sky gradient.
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([BG_TOP, BG_TOP, BG_BOTTOM, BG_BOTTOM]))
	for r in _far_towers:
		draw_rect(r, FAR_LAYER)
	# Thin cyan horizon haze behind the near layer.
	draw_rect(Rect2(0, h * 0.78, w, 2.0), Color(CYAN, 0.12))
	for r in _near_towers:
		draw_rect(r, NEAR_LAYER)
	for i in _windows.size():
		var flicker := 0.35 + 0.25 * sin(_time * 1.3 + float(i) * 1.7)
		draw_rect(_windows[i], Color(CYAN, flicker))
	# Accent rule under the title.
	var cx := w * 0.5
	draw_line(Vector2(cx - 180, h * 0.5), Vector2(cx + 180, h * 0.5), Color(CYAN, 0.8), 2.0)
	draw_rect(Rect2(cx - 4, h * 0.5 - 3, 8, 6), ALERT)
