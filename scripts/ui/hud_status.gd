class_name HudStatus
extends Control
## Health pips + pulse readiness ring, drawn under the run timer.
## Reads the player each frame; no gameplay logic here.

@export var player: PlayerController

const CYAN := Color(0.45, 0.9, 1.0)
const RED := Color(1.0, 0.33, 0.22)
const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const LABEL := Color(0.85, 0.92, 1.0, 0.85)
## Where the life pips start, after the LIVES caption.
const PIPS_X := 62.0

var _flash: float = 0.0
var _last_hp: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(300, 40)


func _process(delta: float) -> void:
	if player == null:
		return
	var hp := player.health.hp if player.health != null else 0
	if _last_hp >= 0 and hp < _last_hp:
		_flash = 0.5
	_last_hp = hp
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if player == null or player.health == null:
		return
	# Lives: a caption, then one angled pip per life.
	var hp := player.health.hp
	draw_string(FONT, Vector2(0, 21), "LIVES", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, RED.lerp(LABEL, 1.0 - _flash * 2.0) if _flash > 0.0 else LABEL)
	for i in player.health.max_hp:
		var x := PIPS_X + float(i) * 26.0
		var pts := PackedVector2Array([Vector2(x + 6, 6), Vector2(x + 22, 6), Vector2(x + 16, 22), Vector2(x, 22)])
		var full := i < hp
		var c := CYAN if full else Color(0.25, 0.3, 0.36, 0.7)
		if _flash > 0.0 and i == hp:
			c = RED.lerp(c, 1.0 - _flash * 2.0)
		Draw2D.colored_polygon(self, pts, Color(c, 0.9 if full else 0.5))
	# Pulse: ring fills as the cooldown recovers.
	var pulse := player.get_node_or_null(^"Pulse") as PulseAbility
	if pulse == null:
		return
	var center := Vector2(PIPS_X + float(player.health.max_hp) * 26.0 + 26.0, 14)
	var ready := pulse.is_ready()
	var frac := 1.0 - pulse.cooldown_ratio()
	Draw2D.arc(self, center, 10.0, 0, TAU, 32, Color(0.25, 0.3, 0.36, 0.7), 2.0, true)
	Draw2D.arc(self, center, 10.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 32, Color(CYAN, 1.0 if ready else 0.6), 3.0, true)
	if ready:
		Draw2D.circle(self, center, 4.0, CYAN)
	draw_string(FONT, center + Vector2(16, 7), "PULSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, LABEL if ready else Color(LABEL, 0.45))
