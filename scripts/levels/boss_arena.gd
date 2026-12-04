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
		if _tip_t > SPLASH:
			_tip_t = -1.0
			_gear_t = 0.0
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
	# A fighting-game splash, then everything else is icons in the world.
	if _tip == null:
		_tip = CanvasLayer.new()
		_tip.layer = 9
		var c := Control.new()
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.draw.connect(_draw_splash.bind(c))
		_tip.add_child(c)
		level.add_child(_tip)
		_prompts = Node2D.new()
		_prompts.z_index = 30
		_prompts.draw.connect(_draw_prompts)
		add_child(_prompts)
		boss.kick_result.connect(func(at: Vector2, dmg: int) -> void:
			_pops.append([at, dmg, 0.0]))
	_tip_t = 0.0
	Audio.sfx(&"lock_on", null, 0.0)


const SPLASH := 1.9
const CYAN := Color(0.45, 0.9, 1.0)
const HOT := Color(1.0, 0.55, 0.2)
const BOSS_RED := Color(1.0, 0.3, 0.22)

var _prompts: Node2D
var _pops: Array = []   ## [world pos, damage, age]
## Seconds since the splash ended: owned gear is shown for a moment.
var _gear_t: float = -1.0


func _process(delta: float) -> void:
	if _gear_t >= 0.0:
		_gear_t += delta
		if _gear_t > 4.5:
			_gear_t = -1.0
	for pp in _pops:
		pp[2] += delta
	_pops = _pops.filter(func(pp: Array) -> bool: return pp[2] < 0.9)
	if _tip != null:
		_tip.get_child(0).queue_redraw()
	if _prompts != null:
		_prompts.queue_redraw()


func _draw_splash(c: Control) -> void:
	if _tip_t < 0.0 or _tip_t > SPLASH:
		return
	var vs := c.size
	var t := _tip_t
	var f := CinematicUI.FONT_SEMI
	var a := clampf(minf(t / 0.15, (SPLASH - t) / 0.3), 0.0, 1.0)
	# Two slabs slam in from the sides.
	var k := ease(clampf(t / 0.35, 0.0, 1.0), 0.3)
	var cy := vs.y * 0.36
	c.draw_rect(Rect2(-vs.x * (1.0 - k), cy - 34, vs.x * 0.5, 68), Color(0, 0, 0, 0.7 * a))
	c.draw_rect(Rect2(vs.x * 0.5 + vs.x * (1.0 - k), cy - 34, vs.x * 0.5, 68), Color(0, 0, 0, 0.7 * a))
	c.draw_string(f, Vector2(vs.x * 0.5 - 360 - vs.x * (1.0 - k), cy + 14), "KAEL", HORIZONTAL_ALIGNMENT_RIGHT, 300, 44, Color(CYAN, a))
	c.draw_string(f, Vector2(vs.x * 0.5 + 60 + vs.x * (1.0 - k), cy + 14), "HALE", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(BOSS_RED, a))
	c.draw_string(f, Vector2(vs.x * 0.5 - 30, cy + 10), "VS", HORIZONTAL_ALIGNMENT_CENTER, 60, 26, Color(1, 1, 1, a * k))
	# FIGHT! stamps on.
	if t > 0.75:
		var s := clampf((t - 0.75) / 0.18, 0.0, 1.0)
		var size := int(lerpf(140.0, 72.0, ease(s, 0.4)))
		var w := f.get_string_size("FIGHT!", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		c.draw_string_outline(f, Vector2((vs.x - w) * 0.5, cy + 110), "FIGHT!", HORIZONTAL_ALIGNMENT_LEFT, -1, size, 10, Color(0, 0, 0, a))
		c.draw_string(f, Vector2((vs.x - w) * 0.5, cy + 110), "FIGHT!", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 0.9, 0.6, a))


## In-world prompts: an arrow over Kael with a timing ring that closes on
## the moment to act, a target on the vents while they're open, and hit
## numbers.
func _draw_prompts() -> void:
	var f := CinematicUI.FONT_SEMI
	for pp in _pops:
		var age: float = pp[2]
		var dmg: int = pp[1]
		var at: Vector2 = pp[0] + Vector2(0, -age * 70.0)
		var al := 1.0 - age / 0.9
		var txt := ("-%d" % dmg) if dmg > 0 else "BLOCKED"
		var size := (34 if dmg >= 2 else 28) if dmg > 0 else 18
		var col := (HOT if dmg >= 2 else Color(1, 0.95, 0.8)) if dmg > 0 else Color(0.7, 0.75, 0.8)
		_prompts.draw_string_outline(f, at, txt, HORIZONTAL_ALIGNMENT_CENTER, 120, size, 6, Color(0, 0, 0, 0.8 * al))
		_prompts.draw_string(f, at, txt, HORIZONTAL_ALIGNMENT_CENTER, 120, size, Color(col, al))
	if not fighting or boss == null or boss.passive or _tip_t >= 0.0 and _tip_t < SPLASH:
		return
	var p := level.player
	var act := boss.prompt_action()
	var k := boss.prompt_progress()
	var tm := Time.get_ticks_msec() * 0.001
	if act == "kick":
		# Target on the vents, closing as the window runs out.
		var v := boss.vent_point()
		var pulse := 0.5 + 0.5 * sin(tm * 16.0)
		var r := lerpf(46.0, 30.0, pulse)
		_prompts.draw_arc(v, r, 0, TAU, 32, Color(HOT, 0.9), 3.0)
		_prompts.draw_arc(v, r + 12.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - k), 32, Color(1, 0.9, 0.6, 0.8), 3.0)
		for i in 4:
			var d := Vector2.from_angle(PI * 0.25 + i * PI * 0.5)
			_prompts.draw_line(v + d * (r + 4.0), v + d * (r + 18.0), Color(HOT, 0.9), 3.0)
		var kick := "KICK! ×2" if Store.equipped("gear_pulse_gauntlet") else "KICK!"
		_prompts.draw_string_outline(f, v + Vector2(-80, -r - 22), kick, HORIZONTAL_ALIGNMENT_CENTER, 160, 24, 6, Color(0, 0, 0, 0.85))
		_prompts.draw_string(f, v + Vector2(-80, -r - 22), kick, HORIZONTAL_ALIGNMENT_CENTER, 160, 24, Color(1, 0.9, 0.6, 0.6 + 0.4 * pulse))
		return
	if act == "" and _gear_t >= 0.0 and Store.equipped("gear_jet_pack"):
		_draw_jet_hint(p.global_position + Vector2(0, -175), _gear_t)
	if act == "" or k < 0.25:
		return
	var c := p.global_position + Vector2(0, -170)
	var now := k > 0.88
	var col := Color(1, 1, 1) if now else CYAN
	var appear := clampf((k - 0.25) / 0.15, 0.0, 1.0)
	_prompts.draw_circle(c, 26.0, Color(0, 0.05, 0.1, 0.65 * appear))
	_prompts.draw_arc(c, 26.0, 0, TAU, 28, Color(col, 0.9 * appear), 2.5)
	# Timing ring: closes onto the button at the moment.
	_prompts.draw_arc(c, lerpf(78.0, 27.0, clampf((k - 0.25) / 0.75, 0.0, 1.0)), 0, TAU, 32, Color(col, 0.55 * appear), 3.0)
	# Up arrow = jump (swipe up), down arrow = slide (swipe down).
	var d := -1.0 if act == "jump" else 1.0
	_prompts.draw_colored_polygon(PackedVector2Array([c + Vector2(0, 14 * d), c + Vector2(-12, 1 * d), c + Vector2(12, 1 * d)]), Color(col, appear))
	_prompts.draw_rect(Rect2(c.x - 4, c.y - 13 if d > 0 else c.y - 1, 8, 14), Color(col, appear))


## "Your jet pack works here": two up-swipes and HOLD over Kael, a few
## seconds after FIGHT!.
func _draw_jet_hint(c: Vector2, t: float) -> void:
	var f := CinematicUI.FONT_SEMI
	var a := clampf(minf(t / 0.3, (4.5 - t) / 0.5), 0.0, 1.0)
	var bob := sin(t * 6.0) * 3.0
	_prompts.draw_rect(Rect2(c + Vector2(-78, -26), Vector2(156, 52)), Color(0, 0.05, 0.1, 0.65 * a))
	_prompts.draw_rect(Rect2(c + Vector2(-78, -26), Vector2(156, 52)), Color(CYAN, 0.8 * a), false, 2.0)
	for i in 2:
		var x := c.x - 52 + i * 26
		var y := c.y + bob * (1 if i == 0 else -1)
		_prompts.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 14), Vector2(x - 9, y - 3), Vector2(x + 9, y - 3)]), Color(CYAN, a))
		_prompts.draw_rect(Rect2(x - 3, y - 4, 6, 14), Color(CYAN, a))
	_prompts.draw_string(f, c + Vector2(-6, -2), "HOLD", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, a))
	_prompts.draw_string(f, c + Vector2(-6, 18), "JET PACK", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(CYAN, 0.85 * a))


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
