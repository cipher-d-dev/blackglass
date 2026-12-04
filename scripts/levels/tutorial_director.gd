class_name TutorialDirector
extends Node
## Level 1 as a guided training run.
##
## Watches the run the way the test bot does (a gap or wall ahead, a low
## ceiling, a trick window, a wall to kick off, a drone in Pulse range).
## The first times each move is due, time slows to a stop on that exact
## moment, a prompt shows the gesture for the player's controls, and the run
## waits until they do it; then it resumes, the move happens and they get a
## "NICE!". A move they pull off unprompted counts too. Once every move on
## the checklist is done: "TRAINING COMPLETE · YOU'RE ON YOUR OWN".
##
## Runs on the first play of Level 1 (Settings: FIRST PLAY / ALWAYS / OFF),
## never under test scripts unless `force` is set.

signal graduated

const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const CYAN := Color(0.45, 0.92, 1.0)
const GOLD := Color(1.0, 0.82, 0.4)
const SOFT_RED := Color(1.0, 0.5, 0.4)

## Lesson id -> [checklist label, times to coach]
const LESSONS := {
	"jump": ["JUMP", 2],
	"dive": ["DIVE ROLL", 1],
	"slide": ["SLIDE", 1],
	"vault": ["SPEED VAULT", 1],
	"walljump": ["WALL JUMP", 2],
	"pulse": ["PULSE", 2],
	"swing": ["BAR SWING", 1],
}
const ORDER := ["jump", "dive", "slide", "vault", "walljump", "pulse", "swing"]
const PRAISE := ["NICE!", "GREAT!", "PERFECT!", "SMOOTH!", "YOU'RE DOING GREAT", "CLEAN!"]
## Seconds (real time) for time to slow to a stop before the prompt.
const RAMP := 0.22
const SLOW_FLOOR := 0.12

## Tests: run even under a test script.
static var force: bool = false
## True while frozen on a prompt: the touch controls accept gestures even
## though the tree is paused.
static var wants_touch: bool = false

var level: Level
var player: PlayerController
var active: bool = false
## The action the run is waiting for (&"" when not frozen). Read by tests.
var waiting_for: StringName = &""

var _done: Dictionary = {}       ## lesson -> times done
var _lesson: String = ""
var _phase: int = 0              ## 0 idle, 1 slowing, 2 frozen, 3 releasing
var _phase_t: float = 0.0
var _prev: Dictionary = {}       ## action -> was pressed (rising edges)
var _ui: CanvasLayer
var _view: Control
var _skip: Button
var _time: float = 0.0
var _title: String = ""
var _sub: String = ""
var _gesture: String = ""        ## "up", "down", "tap", "" (keys)
var _keys: String = ""
var _nudge: float = -1.0         ## wrong input shake
var _praise: String = ""
var _praise_t: float = -1.0
var _toast: String = ""
var _toast_col: Color = CYAN
var _toast_t: float = -1.0
var _card_t: float = -1.0        ## welcome card
var _grad_t: float = -1.0        ## graduation card
var _pip_flash: Dictionary = {}  ## lesson -> seconds since checked
var _cool: float = 0.0
var _told_locked: Dictionary = {}
var _blimp: Node
var _touch: Node
var _touch_mode: int = Node.PROCESS_MODE_INHERIT
## The lesson just counted by _release: its own signal (jump, trick) must
## not count it twice.
var _echo: String = ""


static func wanted(lvl: Level) -> bool:
	if lvl.level_id() != "level_01":
		return false
	if (Engine.get_main_loop() as SceneTree).get_script() != null and not force:
		return false
	GameSettings.load_settings()
	match GameSettings.tutorial:
		"always":
			return true
		"off":
			return false
	return not Progress.completed("level_01")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = level.player
	Store.training = true
	for k in LESSONS:
		_done[k] = 0
	_build_ui()
	player.jumped.connect(_on_jumped)
	player.trick_performed.connect(_on_trick)
	player.state_changed.connect(func(_o: int, n: int) -> void:
		if n == PlayerController.State.SLIDE:
			if _echo == "slide":
				_echo = ""
			else:
				_count("slide", false))
	var pa := _pulse()
	if pa != null:
		pa.pulsed.connect(func(hits: int) -> void:
			if hits > 0:
				_count("pulse", _lesson == "pulse"))
	level.player_respawned.connect(func() -> void:
		if active:
			_cancel()
			_show_toast("TRY AGAIN", SOFT_RED))
	_blimp = level.get_node_or_null(^"HintSky")
	var tcs := level.find_children("*", "TouchControls", true, false)
	_touch = tcs[0] if tcs.size() > 0 else null
	_begin.call_deferred()


func _begin() -> void:
	# Wait for the level's entrance to hand over control.
	while not player.input_enabled:
		await get_tree().process_frame
	active = true
	if _blimp != null:
		_blimp.set(&"visible", false)
	_view.visible = true
	# The welcome card waits for the level's "ESCAPE THE DISTRICT" title to
	# clear (unless a first prompt comes up before that).
	await get_tree().create_timer(1.9).timeout
	if active and _phase == 0 and _praise_t < 0.0:
		_card_t = 0.0
		Audio.sfx(&"device_beep")


## Time is slowing toward a prompt, or a prompt is about to start.
func slowing() -> bool:
	return active and (_phase == 1 or (_phase == 0 and not _sense().is_empty()))


func _pulse() -> PulseAbility:
	var found := player.find_children("*", "PulseAbility", true, false)
	return found[0] as PulseAbility if found.size() > 0 else null


func _exit_tree() -> void:
	wants_touch = false
	Store.training = false
	Engine.time_scale = GameSettings.pace()
	if waiting_for != &"" and is_inside_tree():
		get_tree().paused = false


# ---------------------------------------------------------------- sensing

func _ray(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	return not player.get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _need(lesson: String) -> bool:
	return int(_done.get(lesson, 0)) < int(LESSONS[lesson][1])


## What move is due right now (with a little lookahead for the slow-down),
## as [lesson, action, title-suffix], or [].
func _sense() -> Array:
	var p := player
	var S := PlayerController.State
	# Trick windows.
	var z := p.active_trick_zone
	if z != null and is_instance_valid(z) and z.can_trigger(p) and p.state != S.TRICK:
		var lesson: String = {TrickZone.Trick.DIVE_ROLL: "dive", TrickZone.Trick.SPEED_VAULT: "vault",
			TrickZone.Trick.BAR_SWING: "swing"}.get(z.trick, "")
		var sid := Store.skill_for_trick(z.trick)
		if sid != "" and not Store.owns(sid) and not z.mandatory and not Store.can_afford(sid):
			if not _told_locked.has(sid):
				_told_locked[sid] = true
				_show_toast("%s IS LOCKED · COLLECT DATA AND BUY IT IN THE STORE" % Store.ITEMS[sid].name, GOLD, 3.2)
			return []
		if lesson != "" and _need(lesson):
			var act := &"jump" if z.gesture() == TrickZone.Gesture.UP else &"slide"
			return [lesson, act, TrickZone.NAMES[z.trick]]
		return []
	var o := p.global_position
	var f := float(p.facing)
	var grounded := p.state == S.GROUND
	# Kick off a wall.
	if (p.state == S.WALL_SLIDE or p.state == S.WALL_RUN) and p.state_time > 0.1 and _need("walljump"):
		return ["walljump", &"jump", "KICK OFF THE WALL"]
	# Pulse: a drone close enough to hit.
	var pa := _pulse()
	if _need("pulse") and pa != null and pa.is_ready():
		for n in get_tree().get_nodes_in_group(PulseAbility.TARGET_GROUP):
			var d := n as SentinelDrone
			if d != null and d.global_position.distance_to(pa.global_position) < pa.radius * 0.9:
				return ["pulse", &"pulse", "HIT THE DRONE AGAIN" if d.state == SentinelDrone.State.STUNNED else "STUN THE DRONE"]
	if not grounded:
		return []
	var lead := clampf(absf(p.velocity.x) * 0.1, 0.0, 60.0)
	var low := _ray(o + Vector2(f * (60 + lead), -10), o + Vector2(f * (60 + lead), -70)) \
		and not _ray(o + Vector2(f * (60 + lead), -5), o + Vector2(f * (60 + lead), 0))
	if low and _need("slide"):
		return ["slide", &"slide", "SLIDE UNDER"]
	if low:
		return []
	var wall := _ray(o + Vector2(0, -40), o + Vector2(f * (70 + lead), -40))
	var gap := not _ray(o + Vector2(f * (55 + lead), -5), o + Vector2(f * (55 + lead), 120))
	if (wall or gap) and _need("jump"):
		return ["jump", &"jump", "JUMP THE GAP" if gap else "JUMP UP"]
	return []


# ---------------------------------------------------------------- flow

func _process(delta: float) -> void:
	# Unscaled time: the slow-motion must not slow the tutorial itself.
	var dt := minf(delta / maxf(Engine.time_scale, 0.01), 0.1)
	_time += dt
	_tick_cards(dt)
	if not active:
		_view.queue_redraw()
		return
	_cool = maxf(_cool - dt, 0.0)
	match _phase:
		0:
			if _cool <= 0.0 and not get_tree().paused:
				var due := _sense()
				if not due.is_empty():
					_start(due)
		1:
			_phase_t += dt
			Engine.time_scale = lerpf(GameSettings.pace(), SLOW_FLOOR, clampf(_phase_t / RAMP, 0.0, 1.0))
			if _phase_t >= RAMP:
				_freeze()
		2:
			_watch_input()
			if _phase != 2:
				_view.queue_redraw()
				return
			# Keep the freeze if something else unpaused the tree (pause menu
			# closing), unless the pause menu is still open.
			if not get_tree().paused and not _pause_menu_open():
				get_tree().paused = true
		3:
			_phase_t += dt
			Engine.time_scale = lerpf(0.35, GameSettings.pace(), clampf(_phase_t / 0.3, 0.0, 1.0))
			if _phase_t >= 0.3:
				Engine.time_scale = GameSettings.pace()
				_phase = 0
	_view.queue_redraw()


func _pause_menu_open() -> bool:
	var pm := get_tree().get_first_node_in_group(&"pause_menu")
	return pm != null and bool(pm.get(&"_open"))


func _start(due: Array) -> void:
	_lesson = due[0]
	waiting_for = due[1]
	_card_t = -1.0
	_phase = 1
	_phase_t = 0.0
	_prompt_text(due[1], due[2])
	Audio.sfx(&"whoosh", null, -4.0)


func _prompt_text(action: StringName, what: String) -> void:
	GameSettings.load_settings()
	var touch := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	var buttons := GameSettings.control_scheme == "buttons"
	_sub = what
	match action:
		&"jump":
			_gesture = "up" if touch and not buttons else ""
			_title = "SWIPE UP" if _gesture == "up" else ("TAP JUMP" if touch else "PRESS JUMP")
			_keys = "" if touch else "W  /  SPACE"
		&"slide":
			_gesture = "down" if touch and not buttons else ""
			_title = "SWIPE DOWN" if _gesture == "down" else ("TAP SLIDE" if touch else "PRESS SLIDE")
			_keys = "" if touch else "S  /  SHIFT"
		&"pulse":
			_gesture = "tap" if touch and not buttons else ""
			_title = "TAP THE SCREEN" if _gesture == "tap" else ("TAP PULSE" if touch else "PRESS PULSE")
			_keys = "" if touch else "F  /  J"
	_nudge = -1.0


func _freeze() -> void:
	_phase = 2
	wants_touch = true
	get_tree().paused = true
	if _touch != null:
		_touch_mode = _touch.process_mode
		_touch.process_mode = Node.PROCESS_MODE_ALWAYS
	_prev.clear()
	for a in [&"jump", &"slide", &"pulse", &"move_down"]:
		_prev[a] = Input.is_action_pressed(a)


func _watch_input() -> void:
	for a: StringName in [&"jump", &"slide", &"pulse", &"move_down"]:
		var now := Input.is_action_pressed(a)
		var rising := now and not bool(_prev.get(a, false))
		_prev[a] = now
		if not rising:
			continue
		var act := &"slide" if a == &"move_down" else a
		if act == waiting_for:
			_release(act)
			return
		_nudge = 0.0
		Audio.sfx(&"head_bump", null, -6.0)


func _release(act: StringName) -> void:
	wants_touch = false
	get_tree().paused = false
	if _touch != null:
		_touch.process_mode = _touch_mode
	_phase = 3
	_phase_t = 0.0
	Engine.time_scale = 0.35
	if act == &"pulse":
		var pa := _pulse()
		if pa != null:
			pa.fire()  # pulsed -> counts the lesson
	else:
		player.force_press(act)
		_echo = _lesson
		_count(_lesson, true)
	waiting_for = &""
	_cool = 0.5


## Back to normal without counting (respawn, skip).
func _cancel() -> void:
	wants_touch = false
	Store.training = false
	if _phase == 2:
		get_tree().paused = false
		if _touch != null:
			_touch.process_mode = _touch_mode
	Engine.time_scale = GameSettings.pace()
	_phase = 0
	waiting_for = &""
	_cool = 0.8


func _count(lesson: String, prompted: bool) -> void:
	if not active or not _done.has(lesson):
		return
	if not _need(lesson):
		return
	_done[lesson] = int(_done[lesson]) + 1
	if _lesson == lesson:
		_lesson = ""
	if not prompted and _phase == 1:
		# Did it themselves while time was slowing: no need to stop.
		_phase = 3
		_phase_t = 0.0
		waiting_for = &""
		_cool = 0.5
	_praise = PRAISE[randi() % PRAISE.size()] if prompted or int(_done[lesson]) > 1 else "NICE!"
	_praise_t = 0.0
	Audio.sfx(&"shard", null, -2.0)
	if not _need(lesson):
		_pip_flash[lesson] = 0.0
		Audio.sfx(&"checkpoint", null, -4.0)
	# Every move done, or the last one (the bar swing near the end): the
	# training is over either way.
	var all := true
	for k in ORDER:
		if _need(k):
			all = false
	if all or not _need("swing"):
		_graduate()


func _on_jumped(kind: StringName) -> void:
	if _echo in ["jump", "walljump"]:
		_echo = ""
		return  # Counted by _release.
	if kind == &"wall":
		_count("walljump", false)
	elif kind == &"ground" or kind == &"coyote":
		if player.active_trick_zone == null:
			_count("jump", false)


func _on_trick(trick_name: String) -> void:
	var lesson: String = {"DIVE ROLL": "dive", "SPEED VAULT": "vault", "BAR SWING": "swing"}.get(trick_name, "")
	if lesson != "" and _echo == lesson:
		_echo = ""
	elif lesson != "":
		_count(lesson, false)


func _graduate() -> void:
	active = false
	Store.training = false
	_grad_t = 0.0
	# _process stops driving the release ramp once inactive, so the game
	# would stay in slow motion: back to full pace now.
	Engine.time_scale = GameSettings.pace()
	_phase = 0
	waiting_for = &""
	if _blimp != null:
		_blimp.set(&"visible", true)
	_skip.visible = false
	get_tree().create_timer(1.0, true, false, true).timeout.connect(func() -> void: Audio.sfx(&"trick"))
	graduated.emit()


func _skip_pressed() -> void:
	_cancel()
	active = false
	_skip.visible = false
	_card_t = -1.0
	if _blimp != null:
		_blimp.set(&"visible", true)
	_show_toast("TRAINING SKIPPED", Color(0.75, 0.85, 0.95))


func _show_toast(text: String, col: Color, _dur: float = 1.6) -> void:
	_toast = text
	_toast_col = col
	_toast_t = 0.0


func _tick_cards(dt: float) -> void:
	for v in ["_praise_t", "_toast_t", "_card_t", "_grad_t", "_nudge"]:
		var t: float = get(v)
		if t >= 0.0:
			t += dt
			var limit: float = {"_praise_t": 1.1, "_toast_t": 3.2, "_card_t": 4.5, "_grad_t": 4.6, "_nudge": 0.4}[v]
			set(v, t if t < limit else -1.0)
	for k in _pip_flash.keys():
		_pip_flash[k] += dt
		if _pip_flash[k] > 1.0:
			_pip_flash.erase(k)


# ---------------------------------------------------------------- drawing

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 12
	_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui)
	_view = Control.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_view)
	_view.visible = false
	_ui.add_child(_view)
	_skip = UIKit.button("SKIP TRAINING", _skip_pressed, 220)
	_skip.theme = UIKit.theme()
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.offset_left = -250
	_skip.offset_right = -30
	_skip.offset_top = -96
	_skip.offset_bottom = -40
	_skip.modulate.a = 0.75
	_skip.visible = false
	_ui.add_child(_skip)


func _ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)


func _draw_view() -> void:
	var vs := _view.size
	var frozen := 0.0
	if _phase == 1:
		frozen = clampf(_phase_t / RAMP, 0.0, 1.0)
	elif _phase == 2:
		frozen = 1.0
	elif _phase == 3:
		frozen = 1.0 - clampf(_phase_t / 0.3, 0.0, 1.0)
	_skip.visible = active and (_phase == 2 or _card_t >= 0.0)
	if frozen > 0.0:
		_draw_freeze(vs, frozen)
	if active or _grad_t >= 0.0:
		_draw_checklist(vs)
	if _card_t >= 0.0:
		_draw_card(vs, "TRAINING RUN", "Kael runs on his own. When time slows down,\ndo the move on screen.", _card_t, 4.5, CYAN)
	if _grad_t >= 1.0:  # After the last "NICE!" has cleared.
		_draw_card(vs, "TRAINING COMPLETE", "You've got every move. You're on your own now.", _grad_t - 1.0, 3.6, GOLD)
	if _praise_t >= 0.0:
		var t := _praise_t
		var a := clampf(t / 0.08, 0.0, 1.0) * clampf((1.1 - t) / 0.35, 0.0, 1.0)
		var s := 1.0 + 0.5 * maxf(0.0, 1.0 - t / 0.18)
		var y := vs.y * 0.3 - 20.0 * t
		_view.draw_set_transform(Vector2(vs.x * 0.5, y), 0.0, Vector2.ONE * s)
		_view.draw_string(FONT, Vector2(-400, 0) + Vector2(3, 3), _praise, HORIZONTAL_ALIGNMENT_CENTER, 800, 54, Color(0, 0, 0, 0.5 * a))
		_view.draw_string(FONT, Vector2(-400, 0), _praise, HORIZONTAL_ALIGNMENT_CENTER, 800, 54, Color(CYAN.lerp(Color.WHITE, 0.5), a))
		_view.draw_set_transform(Vector2.ZERO)
		for i in 10:
			var ang := TAU * float(i) / 10.0 + 0.3
			var r := 60.0 + 260.0 * _ease_out(t / 0.6)
			var p := Vector2(vs.x * 0.5, y - 18) + Vector2(cos(ang) * r, sin(ang) * r * 0.35)
			_view.draw_circle(p, 3.0 * (1.0 - clampf(t / 0.7, 0.0, 1.0)), Color(CYAN, a))
	if _toast_t >= 0.0:
		var a2 := clampf(_toast_t / 0.15, 0.0, 1.0) * clampf((3.2 - _toast_t) / 0.4, 0.0, 1.0)
		var w := FONT.get_string_size(_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 48.0
		var r2 := Rect2(vs.x * 0.5 - w * 0.5, vs.y * 0.84, w, 44)
		_view.draw_rect(r2, Color(0.02, 0.03, 0.05, 0.85 * a2))
		_view.draw_rect(Rect2(r2.position, Vector2(3, r2.size.y)), Color(_toast_col, a2))
		_view.draw_string(FONT, r2.position + Vector2(0, 30), _toast, HORIZONTAL_ALIGNMENT_CENTER, w, 22, Color(_toast_col, a2))


func _draw_freeze(vs: Vector2, k: float) -> void:
	# Darken the edges so Kael and the prompt stand out.
	for i in 8:
		var e := float(i) / 8.0
		var band := vs.y * 0.06
		var a := 0.09 * k * (1.0 - e)
		_view.draw_rect(Rect2(0, band * i, vs.x, band), Color(0, 0.01, 0.03, a))
		_view.draw_rect(Rect2(0, vs.y - band * (i + 1), vs.x, band), Color(0, 0.01, 0.03, a))
		_view.draw_rect(Rect2(band * i, 0, band, vs.y), Color(0, 0.01, 0.03, a))
		_view.draw_rect(Rect2(vs.x - band * (i + 1), 0, band, vs.y), Color(0, 0.01, 0.03, a))
	# A ring on Kael.
	var at := player.get_global_transform_with_canvas().origin + Vector2(0, -50)
	var pulse := 0.5 + 0.5 * sin(_time * 6.0)
	_view.draw_arc(at, 62.0 + 6.0 * pulse, 0, TAU, 48, Color(CYAN, 0.7 * k), 2.5, true)
	_view.draw_arc(at, 80.0 + 14.0 * pulse, 0, TAU, 48, Color(CYAN, 0.25 * k), 1.5, true)
	if _phase != 2 and _phase != 1:
		return
	# The prompt panel.
	var shake := 0.0
	if _nudge >= 0.0:
		shake = sin(_nudge * 70.0) * 10.0 * (1.0 - _nudge / 0.4)
	var c := Vector2(vs.x * 0.5 + shake, vs.y * 0.62)
	var pw := 520.0
	var ph := 150.0 if _keys == "" else 160.0
	var r := Rect2(c - Vector2(pw * 0.5, ph * 0.5), Vector2(pw, ph))
	SkillCard._panel(_view, r, Color(0.02, 0.04, 0.07, 0.86 * k), Color(CYAN, 0.8 * k), 2)
	var red := _nudge >= 0.0
	var col := SOFT_RED if red else Color.WHITE
	var gx := r.position.x + 70.0
	_draw_gesture(Vector2(gx, c.y), k)
	var tx := r.position.x + 140.0
	_view.draw_string(FONT, Vector2(tx, c.y - 6), _title, HORIZONTAL_ALIGNMENT_LEFT, pw - 160, 44, Color(col, k))
	_view.draw_string(FONT_MED, Vector2(tx, c.y + 28), _sub, HORIZONTAL_ALIGNMENT_LEFT, pw - 160, 20, Color(CYAN, 0.9 * k))
	if _keys != "":
		_view.draw_string(FONT_MED, Vector2(tx, c.y + 56), _keys, HORIZONTAL_ALIGNMENT_LEFT, pw - 160, 16, Color(0.75, 0.85, 0.95, 0.8 * k))


## An animated hint of the gesture: a fingertip swiping up/down, a tap
## ripple, or a key cap.
func _draw_gesture(c: Vector2, k: float) -> void:
	var cyc := fmod(_time, 1.1) / 1.1
	match _gesture:
		"up", "down":
			var dir := -1.0 if _gesture == "up" else 1.0
			var y0 := c.y - dir * 34.0
			var y1 := c.y + dir * 34.0
			var m := _ease_out(clampf(cyc / 0.7, 0.0, 1.0))
			var y := lerpf(y0, y1, m)
			var a := k * clampf((1.0 - cyc) / 0.3, 0.0, 1.0)
			_view.draw_line(Vector2(c.x, y0), Vector2(c.x, y), Color(CYAN, 0.45 * a), 10.0)
			_view.draw_circle(Vector2(c.x, y), 13.0, Color(1, 1, 1, 0.9 * a))
			_view.draw_circle(Vector2(c.x, y), 20.0, Color(CYAN, 0.25 * a))
			# Chevrons.
			for i in 2:
				var cy := c.y + dir * (-10.0 + 14.0 * i)
				_view.draw_polyline(PackedVector2Array([Vector2(c.x - 30, cy - dir * 8 + 0.0), Vector2(c.x - 22, cy), Vector2(c.x - 14, cy - dir * 8)]),
					Color(CYAN, 0.5 * k), 2.0, true)
		"tap":
			var a2 := k * (1.0 - cyc)
			_view.draw_circle(c, 14.0, Color(1, 1, 1, 0.9 * k * (0.6 + 0.4 * (1.0 - cyc))))
			_view.draw_arc(c, 16.0 + 30.0 * cyc, 0, TAU, 32, Color(CYAN, a2), 3.0, true)
			_view.draw_arc(c, 10.0 + 18.0 * fmod(cyc + 0.5, 1.0), 0, TAU, 32, Color(CYAN, k * (1.0 - fmod(cyc + 0.5, 1.0))), 2.0, true)
		_:
			var press := 3.0 if cyc < 0.25 else 0.0
			var kr := Rect2(c + Vector2(-34, -26 + press), Vector2(68, 52))
			SkillCard._panel(_view, Rect2(kr.position + Vector2(0, 6 - press), kr.size), Color(0.0, 0.0, 0.0, 0.5 * k), Color(0, 0, 0, 0), 0)
			SkillCard._panel(_view, kr, Color(0.08, 0.14, 0.2, k), Color(CYAN, 0.9 * k), 2)
			var glyph := "▲" if waiting_for == &"jump" else ("▼" if waiting_for == &"slide" else "✦")
			_view.draw_string(FONT, kr.position + Vector2(0, 36), glyph, HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, 24, Color(1, 1, 1, k))


func _draw_checklist(vs: Vector2) -> void:
	var fs := 13
	var gap := 10.0
	var widths := []
	var total := 0.0
	for k in ORDER:
		var w: float = FONT.get_string_size(LESSONS[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 38.0
		widths.append(w)
		total += w + gap
	total -= gap
	var x := vs.x * 0.5 - total * 0.5
	var y := 96.0
	var fade := 1.0 if _grad_t < 0.0 else clampf((4.6 - _grad_t) / 0.6, 0.0, 1.0)
	_view.draw_string(FONT_MED, Vector2(0, y - 10), "TRAINING", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 12, Color(CYAN, 0.7 * fade))
	for i in ORDER.size():
		var k: String = ORDER[i]
		var w: float = widths[i]
		var done := not _need(k)
		var r := Rect2(x, y, w, 26)
		var fl: float = _pip_flash.get(k, -1.0)
		var pop := 0.0 if fl < 0.0 else maxf(0.0, 1.0 - fl / 0.5)
		var rr := r.grow(3.0 * pop)
		SkillCard._panel(_view, rr, Color(CYAN, (0.22 if done else 0.04) * fade + 0.3 * pop), Color(CYAN, (0.9 if done else 0.35) * fade), 1)
		# Check box.
		var bc := Vector2(r.position.x + 14, r.position.y + 13)
		if done:
			_view.draw_polyline(PackedVector2Array([bc + Vector2(-5, 0), bc + Vector2(-1, 4), bc + Vector2(6, -5)]), Color(1, 1, 1, fade), 2.0, true)
		else:
			var need: int = LESSONS[k][1]
			var got: int = _done[k]
			_view.draw_arc(bc, 5.0, 0, TAU, 16, Color(1, 1, 1, 0.4 * fade), 1.5, true)
			if need > 1 and got > 0:
				_view.draw_arc(bc, 5.0, -PI * 0.5, -PI * 0.5 + TAU * float(got) / float(need), 16, Color(CYAN, fade), 2.0, true)
		_view.draw_string(FONT, Vector2(r.position.x + 26, r.position.y + 18), LESSONS[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(1, 1, 1, (1.0 if done else 0.6) * fade))
		x += w + gap


func _draw_card(vs: Vector2, kicker: String, body: String, t: float, dur: float, col: Color) -> void:
	var a := clampf(t / 0.3, 0.0, 1.0) * clampf((dur - t) / 0.5, 0.0, 1.0)
	var grow := _ease_out(t / 0.4)
	var w := 620.0 * grow
	var r := Rect2(vs.x * 0.5 - w * 0.5, vs.y * 0.36, w, 116)
	_view.draw_rect(r, Color(0.02, 0.03, 0.05, 0.85 * a))
	_view.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2), Color(col, a))
	_view.draw_rect(Rect2(r.position.x, r.end.y - 2, r.size.x, 2), Color(col, 0.5 * a))
	if grow < 0.9:
		return
	_view.draw_string(FONT, r.position + Vector2(0, 42), kicker, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 32, Color(col, a))
	var lines := body.split("\n")
	for i in lines.size():
		_view.draw_string(FONT_MED, r.position + Vector2(0, 74 + 24 * i), lines[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 19, Color(0.9, 0.95, 1.0, a))
