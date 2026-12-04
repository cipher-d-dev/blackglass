class_name CommandMech
extends Mechatron
## Director Hale's command unit: the last mechatron, piloted by the man who
## planned the festival attack. Bigger, red-trimmed, twin missile pods and a
## command mast. It does not patrol: it hunts Kael along the command deck,
## keeping just behind him, slamming shockwaves after him and firing bolt
## volleys; if he gets too far ahead it leaps to close the gap.
##
## It cannot be hurt directly (the pulse only ripples its armour). The
## three relay gates on the deck can: each one Kael pulses open dumps its
## surge down the cable into the unit. Three, and it goes down.

signal hp_changed(hp: int)
signal defeated

const MissileScript := preload("res://scripts/combat/missile.gd")

@export var follow_distance: float = 400.0
@export var max_speed: float = 470.0
@export var leap_distance: float = 1150.0
@export var volley_every: float = 3.2
@export var max_hp: int = 3
## Dormant until Kael runs past this x (it powers up behind him).
@export var wake_x: float = -1e9
## It never walks or leaps left of this (the deck's start).
@export var min_x: float = -1e9

var hp: int = 3
## Line under the boss bar.
var bar_hint: String = "PULSE THE RELAYS"
var active: bool = false
var _ground_y: float
var _leap: float = -1.0
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _volley_t: float = 2.5
var _attack_flip := false
var _dying: float = -1.0
var _sparks: Array = []   ## [pos(local), vel, age, life]
var _bar: BossBar


func _ready() -> void:
	super()
	scale = Vector2.ONE * 1.22
	hp = max_hp
	_ground_y = position.y
	_dir = 1.0
	facing = 1
	rim_color = Color(1.0, 0.36, 0.3, 0.8)
	trigger_range = 640.0
	cooldown = 2.2
	windup_time = 0.65
	add_to_group(&"bosses")


func _physics_process(delta: float) -> void:
	if _dying >= 0.0:
		_dying += delta
		_die_step(delta)
		_update_sparks(delta)
		queue_redraw()
		return
	super(delta)
	_update_sparks(delta)
	# Mortars fire from the pods whatever the legs are doing (walking,
	# leaping, recovering): the salvo clock never stops while it hunts.
	if active and not passive and _player != null and _player.input_enabled:
		_volley_t -= delta
		if _volley_t <= 0.0:
			_volley_t = volley_every
			_volley()


func _walk(delta: float) -> void:
	_hip_y = lerpf(_hip_y, HIP, 1.0 - exp(-4.0 * delta))
	_lean = lerpf(_lean, 0.0, 1.0 - exp(-4.0 * delta))
	_glow = move_toward(_glow, 0.25, delta)
	if _player == null or passive:
		return
	var px := _player.global_position.x
	if not active:
		# Wakes when Kael comes into view.
		if px > wake_x and absf(px - global_position.x) < 900.0:
			_wake()
		return
	if _leap >= 0.0:
		_leap_step(delta)
		return
	var target := maxf(px - follow_distance, min_x)
	var diff := target - global_position.x
	if diff > leap_distance - follow_distance:
		_start_leap(Vector2(target + 120.0, _ground_y))
		return
	var spd := clampf(absf(diff) * 1.6, 0.0, max_speed)
	var dx := signf(diff) * spd * delta
	var planted := int(_swing[0] < 0.0) + int(_swing[1] < 0.0)
	var mv := dx * (1.0 if planted == 2 else 0.7)
	position.x += mv
	_shift_feet(-mv)
	facing = 1 if px > global_position.x else -1
	_dir = float(facing)
	_beam_target = to_local(_player.global_position)
	# Slam when he is in reach (the shockwave runs along the deck after him).
	if _cool <= 0.0 and _player.input_enabled and _sees_player():
		_enter(State.WINDUP)
		Audio.sfx(&"lock_on", global_position, -2.0)


func _wake() -> void:
	active = true
	Audio.sfx(&"lock_on", global_position, 2.0)
	_camera_shake(10.0, 0.4)
	if not _player.respawned.is_connected(_on_player_respawned):
		_player.respawned.connect(_on_player_respawned)
	_bar = BossBar.new()
	_bar.boss = self
	add_child(_bar)  # A CanvasLayer: ignores the hull transform.


## Kael fell and came back at a checkpoint: drop back behind him so the
## fight resumes fairly instead of landing on top of him.
func _on_player_respawned() -> void:
	if _dying >= 0.0 or _player == null:
		return
	_leap = -1.0
	position = Vector2(maxf(_player.global_position.x - follow_distance - 380.0, min_x), _ground_y)
	_volley_t = 3.0
	_enter(State.WALK)


func _start_leap(to: Vector2) -> void:
	_leap = 0.0
	_leap_from = position
	_leap_to = to
	_hip_y = HIP - 30.0
	Audio.sfx(&"whoosh", global_position, 2.0)


func _leap_step(delta: float) -> void:
	_leap += delta / 0.95
	var k := clampf(_leap, 0.0, 1.0)
	var p := _leap_from.lerp(_leap_to, k)
	p.y -= sin(k * PI) * 420.0
	position = p
	_lean = lerpf(0.15, -0.1, k)
	if k >= 1.0:
		_leap = -1.0
		position.y = _ground_y
		_impact()
		_enter(State.RECOVER)


func _volley() -> void:
	# Mortar salvo from the pods: two shots that come down where Kael will
	# be, then just past it. Jump them (or check your pace) as they land.
	if _player == null:
		return
	Audio.sfx(&"bolt_fire", global_position, 2.0)
	var lead := 0.4 + 0.9 + 0.18
	for i in 2:
		var m := MissileScript.new() as Missile
		var vx := _player.velocity.x
		m.target = Vector2(_player.global_position.x + vx * lead + i * 320.0 * signf(vx if absf(vx) > 1.0 else 1.0),
			global_position.y)
		get_parent().add_child(m)
		m.global_position = to_global(_hull_point(Vector2(-30 + i * 40, -170)))
		m.add_to_group(&"bolts")
		await get_tree().create_timer(0.35).timeout
		if _dying >= 0.0 or not is_inside_tree():
			return


## A relay gate dumped its surge into the unit.
func relay_hit() -> void:
	if _dying >= 0.0:
		return
	hp -= 1
	hp_changed.emit(hp)
	_deflect = 1.0
	_glow = 1.0
	_camera_shake(16.0, 0.5)
	Audio.sfx(&"explosion", global_position, 0.0)
	Audio.sfx(&"drone_down", global_position, -2.0)
	for i in 28:
		_sparks.append([_hull_point(Vector2(randf_range(-80, 90), randf_range(-100, -10))),
			Vector2(randf_range(-260, 260), -randf_range(80, 380)), 0.0, randf_range(0.4, 0.9)])
	if hp <= 0:
		_dying = 0.0
		defeated.emit()
		passive = true
		remove_from_group(PulseAbility.TARGET_GROUP)
	else:
		# Staggered: it drops to one knee and has to recover.
		_leap = -1.0
		position.y = _ground_y
		_enter(State.RECOVER)
		_hip_y = HIP - 50.0
		recover_time = 1.8


func stand_down() -> void:
	super()
	if _bar != null:
		_bar.queue_free()


func _die_step(delta: float) -> void:
	# Knees buckle, the hull pitches forward, explosions roll along it, the
	# lamp dies. It stays there, smoking.
	var k := clampf(_dying / 2.2, 0.0, 1.0)
	_hip_y = lerpf(_hip_y, 46.0, 1.0 - exp(-2.5 * delta))
	_lean = lerpf(_lean, 0.32, 1.0 - exp(-2.0 * delta))
	_glow = maxf(0.0, 1.0 - k * 1.5)
	if randf() < 0.12 and _dying < 2.4:
		Audio.sfx(&"explosion", global_position, -6.0)
		_camera_shake(8.0, 0.2)
		for i in 10:
			_sparks.append([_hull_point(Vector2(randf_range(-80, 90), randf_range(-100, -10))),
				Vector2(randf_range(-200, 200), -randf_range(60, 300)), 0.0, randf_range(0.3, 0.7)])
	if randf() < 0.5:
		_smoke.append([_hull_point(Vector2(randf_range(-60, 60), -90)), Vector2(randf_range(-10, 10), -randf_range(30, 70)), 0.0, randf_range(1.6, 2.6), randf_range(14, 30)])
	for s in _smoke:
		s[2] += delta
		s[0] += s[1] * delta
		s[4] += delta * 10.0
	_smoke = _smoke.filter(func(s: Array) -> bool: return s[2] < s[3])
	if k >= 1.0 and _bar != null:
		_bar.queue_free()
		_bar = null


func _update_sparks(delta: float) -> void:
	for s in _sparks:
		s[2] += delta
		s[1].y += 800.0 * delta
		s[0] += s[1] * delta
	_sparks = _sparks.filter(func(s: Array) -> bool: return s[2] < s[3])


func _hull() -> void:
	# Behind the hull: twin missile pods and the command mast.
	var b := body_color
	for i in 2:
		var ox := -30.0 + i * 34.0
		draw_colored_polygon(_hull_poly([Vector2(ox, -96), Vector2(ox + 30, -98), Vector2(ox + 30, -134), Vector2(ox, -132)]), b)
		for j in 2:
			var tip := _hull_point(Vector2(ox + 8 + j * 14, -136))
			draw_circle(tip, 4.0, Color(1.0, 0.25, 0.18, 0.8))
	var m0 := _hull_point(Vector2(-70, -90))
	var m1 := _hull_point(Vector2(-92, -190)) + Vector2(sin(_time * 2.0) * 3.0, 0)
	draw_line(m0, m1, b, 4.0, true)
	draw_line(_hull_point(Vector2(-84, -150)), _hull_point(Vector2(-104, -150)), b, 3.0)
	draw_line(_hull_point(Vector2(-88, -170)), _hull_point(Vector2(-100, -170)), b, 3.0)
	if fmod(_time, 0.8) < 0.3:
		draw_circle(m1, 10.0, Color(1, 0.25, 0.2, 0.3))
		draw_circle(m1, 3.5, Color(1, 0.5, 0.4))
	super()
	# Command trim: red band across the hull and a chevron on the flank.
	draw_polyline(_hull_poly([Vector2(-86, -40), Vector2(90, -36)]), Color(0.9, 0.12, 0.1, 0.85), 4.0, true)
	draw_colored_polygon(_hull_poly([Vector2(-30, -66), Vector2(-14, -54), Vector2(-30, -42), Vector2(-24, -54)]), Color(0.9, 0.12, 0.1, 0.9))
	# Damage: plates torn off per lost relay, glowing wounds.
	var wounds := max_hp - hp
	if max_hp > 6:
		wounds = ceili(float(max_hp - hp) / float(max_hp) * 4.0)
	for i in mini(wounds, 4):
		var wx := -50.0 + i * 34.0
		draw_colored_polygon(_hull_poly([Vector2(wx, -88), Vector2(wx + 22, -84), Vector2(wx + 16, -66), Vector2(wx - 4, -70)]), Color(1.0, 0.5, 0.15, 0.85))
		draw_polyline(_hull_poly([Vector2(wx, -88), Vector2(wx + 22, -84), Vector2(wx + 16, -66), Vector2(wx - 4, -70), Vector2(wx, -88)]), Color(0, 0, 0, 0.9), 2.0)


func _draw() -> void:
	super()
	for s in _sparks:
		var a: float = 1.0 - s[2] / s[3]
		var p: Vector2 = s[0]
		draw_line(p, p - (s[1] as Vector2).normalized() * 8.0, Color(1.0, 0.8, 0.4, a), 2.0)


## Top-of-screen bar: who this is and how many relays are left.
class BossBar extends CanvasLayer:
	var boss: CommandMech
	var _c: Control
	var _t: float = 0.0

	func _ready() -> void:
		layer = 9
		_c = Control.new()
		_c.set_anchors_preset(Control.PRESET_FULL_RECT)
		_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_c.draw.connect(_draw_bar)
		add_child(_c)

	func _process(delta: float) -> void:
		_t += delta
		_c.queue_redraw()

	func _draw_bar() -> void:
		if boss == null or not is_instance_valid(boss):
			return
		var w := _c.size.x
		var a := clampf(_t / 0.6, 0.0, 1.0)
		var f := CinematicUI.FONT_SEMI
		var title := "DIRECTOR HALE  ·  COMMAND UNIT"
		var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		# Bottom centre, between the touch pads: the top belongs to hint blimps.
		var y := _c.size.y - 58.0
		_c.draw_string(f, Vector2((w - tw) * 0.5, y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.86, 0.82, a))
		if boss.max_hp > 6:
			# Long fight: one bar.
			var bw := minf(w * 0.5, 520.0)
			var br := Rect2((w - bw) * 0.5, y + 12.0, bw, 10.0)
			_c.draw_rect(br, Color(0, 0, 0, 0.5 * a))
			_c.draw_rect(Rect2(br.position, Vector2(bw * float(boss.hp) / float(boss.max_hp), br.size.y)), Color(1.0, 0.25, 0.18, 0.9 * a))
			for k in [1, 2]:
				var tx := br.position.x + bw * float(k) / 3.0
				_c.draw_line(Vector2(tx, br.position.y), Vector2(tx, br.end.y), Color(0, 0, 0, 0.7 * a), 2.0)
			_c.draw_rect(br, Color(1, 0.4, 0.3, 0.6 * a), false, 1.0)
		else:
			var pw := 120.0
			var gap := 10.0
			var x0 := (w - (pw * boss.max_hp + gap * (boss.max_hp - 1))) * 0.5
			for i in boss.max_hp:
				var r := Rect2(x0 + i * (pw + gap), y + 12.0, pw, 8.0)
				_c.draw_rect(r, Color(0, 0, 0, 0.5 * a))
				if i < boss.hp:
					_c.draw_rect(r, Color(1.0, 0.25, 0.18, 0.9 * a))
				_c.draw_rect(r, Color(1, 0.4, 0.3, 0.6 * a), false, 1.0)
		var sub := boss.bar_hint
		var sw := f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		_c.draw_string(f, Vector2((w - sw) * 0.5, y - 24.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.6, 0.9, 1.0, 0.8 * a))
