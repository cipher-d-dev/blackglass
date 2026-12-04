class_name GameOverScreen
extends CanvasLayer
## Shown when the last health bar goes: SENTINEL has scanned Kael. Time
## slows, the screen bleeds red, a scan bar sweeps down and tracking brackets
## close on him; then SCANNED with RESTART LEVEL / QUIT TO TITLE.
## The level has already stopped the run; this only presents it.

const TITLE_SCENE := "res://scenes/main/boot_screen.tscn"
const RED := Color(1.0, 0.28, 0.16)

var player: PlayerController

var _t: float = 0.0
var _fx: Control
var _menu: VBoxContainer
var _shown: bool = false
var _target: Vector2 = Vector2(640, 360)


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fx = Control.new()
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_STOP
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	if player != null:
		_target = player.get_global_transform_with_canvas().origin + Vector2(0, -40)
	Engine.time_scale = 0.25
	Audio.sfx(&"lock_on", null, -2.0)


func _process(delta: float) -> void:
	# Real time, not scaled: the slow-motion should not slow the overlay.
	_t += delta / maxf(Engine.time_scale, 0.01)
	if player != null and _t < 1.2:
		_target = _target.lerp(player.get_global_transform_with_canvas().origin + Vector2(0, -40), 0.2)
	if _t > 1.3 and not _shown:
		_show_menu()
	_fx.queue_redraw()


func _show_menu() -> void:
	_shown = true
	Engine.time_scale = 1.0
	get_tree().paused = true
	_menu = VBoxContainer.new()
	_menu.theme = UIKit.theme()
	_menu.add_theme_constant_override(&"separation", 14)
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.modulate.a = 0.0
	add_child(_menu)
	_menu.add_child(UIKit.title("SCANNED", 64, Color(1.0, 0.86, 0.82)))
	var sub := UIKit.title("SENTINEL HAS YOUR FACE. THE RUN IS OVER.", 18, Color(RED, 0.95))
	_menu.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	_menu.add_child(gap)
	var arena := get_tree().get_first_node_in_group(&"boss_arena") as BossArena
	if arena != null and arena.fighting:
		_menu.add_child(UIKit.button("RETRY FIGHT", func() -> void:
			get_tree().paused = false
			Engine.time_scale = GameSettings.pace()
			arena.retry()
			queue_free()))
	var touch := DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	if arena != null and arena.fighting and touch and GameSettings.control_scheme != "buttons":
		# Buttons give full control of distance and timing in this fight.
		_menu.add_child(UIKit.button("RETRY WITH BUTTONS", func() -> void:
			GameSettings.control_scheme = "buttons"
			GameSettings.apply()
			GameSettings.save()
			get_tree().call_group(&"touch_controls", &"refresh_scheme")
			get_tree().call_group(&"hints", &"refresh")
			get_tree().paused = false
			Engine.time_scale = GameSettings.pace()
			arena.retry()
			queue_free()))
	_menu.add_child(UIKit.button("RESTART LEVEL", _restart))
	_menu.add_child(UIKit.button("QUIT TO TITLE", _quit))
	if arena != null and arena.fighting:
		var tips: Array[String] = []
		if not Store.equipped("gear_pulse_gauntlet"):
			tips.append("Too tough? The Pulse Gauntlet in the store doubles kick damage.")
		if Store.equipped("gear_jet_pack"):
			tips.append("Jet Pack: jump, then %s to fly over his lasers." % ("swipe up again and keep your finger down" if touch and GameSettings.control_scheme != "buttons" else "press and hold JUMP again in the air"))
		else:
			tips.append("The Jet Pack in the store can fly you over his lasers.")
		for t in tips:
			var tip := UIKit.caption(t, 15, Color(1.0, 0.82, 0.35))
			tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tip.custom_minimum_size.x = 520
			_menu.add_child(tip)
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.35)
	(_menu.get_child(3) as Button).grab_focus.call_deferred()


func _restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


func _quit() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	SceneLoader.go(get_tree(), TITLE_SCENE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _shown:
		_quit()


func _draw_fx() -> void:
	var vs := _fx.size
	# Red bleed, then darkened behind the menu.
	var bleed := clampf(_t / 0.6, 0.0, 1.0)
	_fx.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.35, 0.02, 0.0, 0.35 * bleed))
	if _shown:
		_fx.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.0, 0.0, 0.01, clampf((_t - 1.3) / 0.4, 0.0, 1.0) * 0.6))
	# Scan lines over everything.
	for y in range(0, int(vs.y), 4):
		_fx.draw_line(Vector2(0, y), Vector2(vs.x, y), Color(1, 0.3, 0.2, 0.04 * bleed), 1.0)
	# The sweep: one bright bar down the screen.
	var k := clampf(_t / 1.0, 0.0, 1.0)
	if k < 1.0:
		var sy := ease(k, 0.6) * vs.y
		_fx.draw_rect(Rect2(0, sy - 40, vs.x, 40), Color(RED, 0.08))
		_fx.draw_line(Vector2(0, sy), Vector2(vs.x, sy), Color(1, 0.55, 0.45, 0.9), 2.0)
	# Tracking brackets closing on Kael, then a lock tag.
	var close := ease(clampf(_t / 0.8, 0.0, 1.0), 0.4)
	var half := lerpf(220.0, 58.0, close)
	var c := _target
	var col := Color(RED, 0.95 if fmod(_t, 0.2) < 0.13 or _t > 0.8 else 0.4)
	if _t < 1.6:
		for sx in [-1.0, 1.0]:
			for syy in [-1.0, 1.0]:
				var corner := c + Vector2(sx * half, syy * half * 1.3)
				_fx.draw_line(corner, corner + Vector2(-sx * 18.0, 0), col, 2.5)
				_fx.draw_line(corner, corner + Vector2(0, -syy * 18.0), col, 2.5)
		if _t > 0.8:
			var font := CinematicUI.FONT_SEMI
			var pct := minf(97.0 + (_t - 0.8) * 8.0, 99.8)
			_fx.draw_string(font, c + Vector2(half + 10, -half * 1.3 + 14), "MATCH %.1f%%" % pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
			_fx.draw_string(font, c + Vector2(half + 10, -half * 1.3 + 34), "KAEL · UNCLEARED", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col, 0.8))
