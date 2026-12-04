class_name BossArena
extends Node2D
## The command deck as an arena. When Kael crosses start_x the deck seals
## (laser walls both ends), the camera pulls back to frame Kael and Hale's
## unit together, and the fight is on: auto-run holds him at striking range
## and the pulse button kicks. A loss offers RETRY FIGHT (from the arena,
## full health) as well as a level restart. Win: the walls drop, the run
## goes on.

signal fight_started
signal fight_won

@export var level: Level
@export var boss: HaleDuel
@export var camera: FollowCamera
@export var start_x: float = 0.0
@export var min_x: float = 0.0
@export var max_x: float = 2000.0
@export var floor_y: float = 0.0

var fighting: bool = false
var won: bool = false
var _walls: Array[StaticBody2D] = []
var _tip: CanvasLayer
var _tip_t: float = -1.0
var _wall_a: float = 0.0
var _zoom: float = 1.0


func _ready() -> void:
	add_to_group(&"boss_arena")
	z_index = 3
	if boss != null:
		boss.min_x = min_x
		boss.max_x = max_x
		boss.fight_won.connect(_on_won)


func _physics_process(delta: float) -> void:
	var p := level.player if level != null else null
	if p == null:
		return
	if not fighting and not won and p.global_position.x > start_x and absf(p.global_position.y - floor_y) < 200.0:
		_begin()
	_wall_a = move_toward(_wall_a, 1.0 if fighting else 0.0, delta * 2.0)
	if fighting and camera != null and boss != null:
		# Frame both fighters, a little above the deck.
		var mid := (p.global_position.x + boss.global_position.x) * 0.5
		var want := Vector2(clampf(mid, min_x + 560.0, max_x - 560.0), floor_y - 240.0)
		camera.global_position = camera.global_position.lerp(want, 1.0 - exp(-4.0 * delta))
	if _tip_t >= 0.0:
		_tip_t += delta
		if _tip != null:
			_tip.get_child(0).modulate.a = clampf(minf(_tip_t / 0.4, (7.0 - _tip_t) / 0.6), 0.0, 1.0)
		if _tip_t > 7.0:
			_tip_t = -1.0
	queue_redraw()


func _begin() -> void:
	fighting = true
	fight_started.emit()
	for x in [min_x, max_x]:
		var w := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(40, 1400)
		cs.shape = r
		w.add_child(cs)
		w.global_position = Vector2(x, floor_y - 700.0)
		add_child(w)
		_walls.append(w)
	var p := level.player
	p.engage = boss
	# The fight starts fair: full health, whatever the run cost.
	if p.health != null:
		p.health.restore()
	level._respawn_at = Vector2(min_x + 260.0, floor_y)
	if camera != null:
		camera.target = null
		_zoom = camera.zoom.x
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(camera, "zoom", Vector2.ONE * minf(_zoom, 0.9), 1.0)
	var blimp := level.get_node_or_null(^"HintSky") as CanvasItem
	if blimp != null:
		blimp.visible = false
	Audio.set_intensity(1.0)
	boss.begin()
	_show_tip()


## RETRY FIGHT from the game over screen.
func retry() -> void:
	var p := level.player
	p.respawn(Vector2(min_x + 260.0, floor_y), true)
	p.input_enabled = true
	p.engage = boss
	level.running = true
	boss.reset_fight(max_x - 420.0)
	for b in get_tree().get_nodes_in_group(&"shockwaves"):
		b.queue_free()
	_show_tip()


func _on_won() -> void:
	fighting = false
	won = true
	var p := level.player
	p.engage = null
	for w in _walls:
		w.queue_free()
	_walls.clear()
	if camera != null:
		camera.target = p
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(camera, "zoom", Vector2.ONE * _zoom, 1.2)
	Audio.set_intensity(0.0)
	fight_won.emit()


func _show_tip() -> void:
	if _tip == null:
		_tip = CanvasLayer.new()
		_tip.layer = 9
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_CENTER_TOP)
		v.grow_horizontal = Control.GROW_DIRECTION_BOTH
		v.position.y = 118.0
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tip.add_child(v)
		var keys := "TAP / PULSE: KICK" if PlayerController.auto_run else "PULSE: KICK"
		v.add_child(UIKit.title("FIGHT HALE'S COMMAND UNIT", 26, Color(1, 0.86, 0.82)))
		v.add_child(UIKit.caption("%s  ·  JUMP THE SHOCKWAVES AND LOW LASERS  ·  SLIDE UNDER HIGH LASERS" % keys, 15))
		v.add_child(UIKit.caption("Kicks only hurt it while its vents glow. Kick in the air for double damage.", 15))
		if not (Store.equipped("gear_jacket") and Store.equipped("gear_pulse_gauntlet")):
			var gear := UIKit.caption("TIP · Store gear makes this easier: Armoured Jacket +1 life, Pulse Gauntlet doubles kick damage.", 15)
			gear.add_theme_color_override(&"font_color", Color(1.0, 0.82, 0.35))
			v.add_child(gear)
		for c in v.get_children():
			var l := c as Label
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
			l.add_theme_constant_override(&"outline_size", 6)
		level.add_child(_tip)
	_tip_t = 0.0


func _draw() -> void:
	if _wall_a <= 0.01:
		return
	for x in [min_x, max_x]:
		var lx := to_local(Vector2(x, floor_y))
		var flick := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.02 + x)
		for i in 7:
			var y := lx.y - 30.0 - i * 70.0
			draw_line(Vector2(lx.x - 14, y), Vector2(lx.x + 14, y), Color(1, 0.25, 0.2, 0.85 * _wall_a * flick), 3.0)
		draw_line(Vector2(lx.x, lx.y), Vector2(lx.x, lx.y - 520.0), Color(1, 0.3, 0.25, 0.18 * _wall_a), 30.0)
		draw_line(Vector2(lx.x, lx.y), Vector2(lx.x, lx.y - 520.0), Color(1, 0.5, 0.4, 0.7 * _wall_a), 3.0)
