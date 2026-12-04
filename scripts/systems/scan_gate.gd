class_name ScanGate
extends Area2D
## A SENTINEL scan gate: two emitters and a vertical beam between them.
## Crossing it while ON costs a bar. Kael never stops running, so gates read
## like obstacles: a LOW beam (gap 0, short) is jumped, a HIGH beam (gap
## above the floor) is slid under. Optionally it cycles OFF -> WARN -> ON.
## Origin = on the floor; the beam spans from -gap up to -height.

const PLAYER_MASK := 2

@export var height: float = 260.0
## Clear space under the beam (slide under it when > 0).
@export var gap: float = 0.0
@export var on_time: float = 1.0
## 0 = always on.
@export var off_time: float = 0.0
@export var warn_time: float = 0.0
@export var phase: float = 0.0
@export var color: Color = Color(1.0, 0.3, 0.25)

var _t: float = 0.0
var _was_on := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_MASK
	monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, height - gap)
	cs.shape = r
	cs.position = Vector2(0, -(height + gap) * 0.5)
	add_child(cs)
	# Medium / hard: the safe window is shorter, the beam stays on longer.
	if off_time > 0.0:
		off_time *= GameSettings.diff(1.0, 0.8, 0.65)
		warn_time *= GameSettings.diff(1.0, 0.8, 0.65)
		on_time *= GameSettings.diff(1.0, 1.15, 1.3)
	_t = phase
	add_to_group(&"scan_gates")


func cycle() -> float:
	return off_time + warn_time + on_time


func is_on() -> bool:
	if off_time <= 0.0 and warn_time <= 0.0:
		return true
	return fposmod(_t, cycle()) >= off_time + warn_time


func is_warning() -> bool:
	var k := fposmod(_t, cycle())
	return k >= off_time and k < off_time + warn_time


## Seconds until the beam next switches on (0 while on).
func time_to_on() -> float:
	var k := fposmod(_t, cycle())
	return 0.0 if is_on() else off_time + warn_time - k


func _physics_process(delta: float) -> void:
	_t += delta
	var on := is_on()
	if on and not _was_on and OnScreen.check(self, 200.0, Vector2(20, height)):
		Audio.sfx(&"lock_on", global_position + Vector2(0, -height * 0.5), -12.0)
	_was_on = on
	if on:
		for b in get_overlapping_bodies():
			if b is PlayerController:
				(b as PlayerController).take_hit(global_position + Vector2(-40, -height * 0.5))
	queue_redraw()


func _draw() -> void:
	var top := Vector2(0, -height)
	var bot := Vector2(0, -gap)
	var span := height - gap
	# Emitters (a high gate hangs from a mast; a low one sits on the floor).
	if gap > 0.0:
		draw_line(Vector2(16, 0), Vector2(16, -height - 6), Color(0.05, 0.05, 0.1), 4.0)
		draw_line(Vector2(16, 0), Vector2(16, -height - 6), Color(color, 0.25), 1.0)
	for y in [-gap, -height]:
		draw_rect(Rect2(-14, y - 5, 28, 10), Color(0.03, 0.03, 0.06))
		draw_rect(Rect2(-14, y - 5, 28, 10), Color(color, 0.9), false, 2.0)
		draw_circle(Vector2(0, y), 12.0, Color(color, 0.25 if is_on() else 0.05))
		draw_circle(Vector2(0, y), 4.0, color if is_on() or is_warning() else color.darkened(0.6))
	if is_on():
		var flick := 0.85 + 0.15 * sin(_t * 40.0)
		draw_rect(Rect2(-22, -height, 44, span), Color(color, 0.07 * flick))
		draw_rect(Rect2(-12, -height, 24, span), Color(color, 0.16 * flick))
		draw_line(bot, top, Color(color, 0.95), 6.0)
		draw_line(bot, top, Color(1, 0.9, 0.88, 0.95), 2.0)
		# Floor marker: where the danger is, even out of the corner of an eye.
		draw_rect(Rect2(-30, -3, 60, 3), Color(color, 0.8))
		draw_rect(Rect2(-40, -8, 80, 8), Color(color, 0.12))
		# Scan ticks running up the beam.
		for i in 4:
			var y := -gap - fposmod(_t * 300.0 + i * span / 4.0, span)
			draw_line(Vector2(-10, y), Vector2(10, y), Color(1, 0.8, 0.75, 0.7), 1.5)
	elif is_warning():
		if fmod(_t, 0.12) < 0.06:
			draw_line(bot, top, Color(color, 0.35), 1.0)
	else:
		# Dotted guide so the gate always reads.
		var y := -gap
		while y > -height:
			draw_line(Vector2(0, y), Vector2(0, y - 6), Color(color, 0.15), 1.0)
			y -= 16.0
