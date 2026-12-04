class_name ProgressMeter
extends Control
## How far through the district the courier is: a thin track along the top
## of the screen, a marker for Kael and the exit at the right-hand end.
## Measured along x from the spawn to the level's Finish zone; the marker
## never moves backwards, so a respawn doesn't make it jump around.

const CYAN := Color(0.45, 0.9, 1.0)
const DIM := Color(0.62, 0.72, 0.8, 0.55)
const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const W := 420.0

var level: Level
var _from: float = 0.0
var _to: float = 1.0
var _best: float = 0.0
var _ok: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -W * 0.5 - 40.0
	offset_right = W * 0.5 + 40.0
	offset_top = 22.0
	offset_bottom = 58.0
	_measure.call_deferred()


func _measure() -> void:
	if level == null or level.player == null:
		return
	var finish := level.get_node_or_null(^"Finish") as Node2D
	if finish == null:
		return
	_from = level.player.global_position.x
	_to = finish.global_position.x
	_ok = absf(_to - _from) > 200.0


## 0..1 of the way from the start to the exit.
func progress() -> float:
	return _best


func _process(_delta: float) -> void:
	if not _ok or level.player == null:
		return
	var f := clampf((level.player.global_position.x - _from) / (_to - _from), 0.0, 1.0)
	if f > _best + 0.001:
		_best = f
		queue_redraw()


func _draw() -> void:
	if not _ok:
		return
	var x0 := 40.0
	var y := 18.0
	# Track, then the part already run.
	Draw2D.line(self, Vector2(x0, y), Vector2(x0 + W, y), Color(0.25, 0.3, 0.36, 0.7), 4.0, true)
	Draw2D.line(self, Vector2(x0, y), Vector2(x0 + W * _best, y), Color(CYAN, 0.9), 4.0, true)
	# Quarter ticks.
	for i in range(1, 4):
		var tx := x0 + W * float(i) / 4.0
		Draw2D.line(self, Vector2(tx, y - 5), Vector2(tx, y + 5), DIM, 2.0)
	# The exit: a small gate at the end, with its name.
	var ex := x0 + W
	Draw2D.rect(self, Rect2(ex - 2, y - 10, 4, 20), CYAN if _best >= 0.999 else Color(0.85, 0.92, 1.0, 0.85))
	draw_string(FONT, Vector2(ex + 8, y + 6), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.92, 1.0, 0.85))
	# Kael: a chevron riding the track.
	var kx := x0 + W * _best
	Draw2D.colored_polygon(self, PackedVector2Array([Vector2(kx - 7, y - 12), Vector2(kx + 7, y - 12), Vector2(kx, y - 3)]), CYAN)
	Draw2D.circle(self, Vector2(kx, y), 5.0, Color(0.9, 1.0, 1.0))
	# Percentage on the left.
	draw_string(FONT, Vector2(0, y + 6), "%d%%" % int(round(_best * 100.0)), HORIZONTAL_ALIGNMENT_RIGHT, 34, 16, Color(0.85, 0.92, 1.0, 0.85))
