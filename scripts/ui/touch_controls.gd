class_name TouchControls
extends Control
## On-screen touch input. Presses the same InputMap actions as the keyboard,
## so gameplay code never knows the difference. Two schemes (Settings):
##
## SWIPE (default)
##   Left half:  hold the outer quarter to run left, the inner quarter to run
##               right (slide your thumb across to turn).
##   Right half: swipe UP = jump (keep the finger down for a higher jump),
##               swipe DOWN = slide, TAP = pulse. Trick gestures are the
##               same swipes.
## BUTTONS
##   ◀ ▶ bottom-left; jump, slide, pulse bottom-right.
##
## Both: a pause button top-right. Hidden on devices without a touchscreen
## until a touch is detected.

const SWIPE_DIST := 34.0
const TAP_TIME := 0.28
const TAP_SLOP := 22.0

@export var force_visible: bool = false
@export var accent: Color = Color(0.45, 0.88, 1.0)

var _buttons: Array[Dictionary] = [
	{"action": &"move_left", "anchor": Vector2(0, 1), "offset": Vector2(105, -105), "radius": 66.0, "icon": "left"},
	{"action": &"move_right", "anchor": Vector2(0, 1), "offset": Vector2(255, -105), "radius": 66.0, "icon": "right"},
	{"action": &"jump", "anchor": Vector2(1, 1), "offset": Vector2(-120, -120), "radius": 78.0, "icon": "jump"},
	{"action": &"slide", "anchor": Vector2(1, 1), "offset": Vector2(-290, -82), "radius": 58.0, "icon": "slide"},
	{"action": &"pulse", "anchor": Vector2(1, 1), "offset": Vector2(-130, -300), "radius": 54.0, "icon": "pulse"},
]
const PAUSE_POS := Vector2(-56, 56)
const PAUSE_RADIUS := 30.0

var _scheme: String = "swipe"
## touch index -> state dictionary
var _touches: Dictionary = {}
## action -> number of fingers holding it
var _held: Dictionary = {}
var _taps: Array[Dictionary] = []   # visual feedback rings
var _pulse_release: int = 0
var _slide_release: int = 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"touch_controls")
	GameSettings.load_settings()
	refresh_scheme()
	visible = force_visible or DisplayServer.is_touchscreen_available()


func refresh_scheme() -> void:
	_release_all()
	_scheme = GameSettings.control_scheme
	queue_redraw()


func _process(delta: float) -> void:
	# One-frame actions (slide / pulse) are released on the next frame.
	if _slide_release > 0:
		_slide_release -= 1
		if _slide_release == 0:
			_release(&"slide")
	if _pulse_release > 0:
		_pulse_release -= 1
		if _pulse_release == 0:
			_release(&"pulse")
	for t in _taps:
		t.age = float(t.age) + delta
	_taps = _taps.filter(func(t: Dictionary) -> bool: return float(t.age) < 0.35)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if not visible:
			visible = true
		if t.pressed:
			_on_down(t.index, t.position)
		else:
			_on_up(t.index, t.position)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_on_drag(d.index, d.position)


func _on_down(index: int, p: Vector2) -> void:
	if p.distance_to(_pause_center()) <= PAUSE_RADIUS * 1.4:
		get_tree().call_group(&"pause_menu", &"open")
		get_viewport().set_input_as_handled()
		return
	# Paused: ignore touches (pause menu), except while the Level 1 training
	# run is frozen on a prompt and waiting for exactly this gesture.
	if get_tree().paused and not TutorialDirector.wants_touch:
		return
	if _scheme == "buttons":
		var b := _button_at(p)
		if b >= 0:
			_touches[index] = {"kind": "button", "button": b}
			_press(_buttons[b].action)
		return
	if p.x < size.x * 0.5 and _scheme != "simple":
		var action := &"move_left" if p.x < size.x * 0.25 else &"move_right"
		_touches[index] = {"kind": "move", "action": action}
		_press(action)
	else:
		_touches[index] = {"kind": "gesture", "start": p, "pos": p, "time": Time.get_ticks_msec(), "state": "pending"}


func _on_drag(index: int, p: Vector2) -> void:
	if not _touches.has(index):
		return
	var t: Dictionary = _touches[index]
	match String(t.kind):
		"button":
			var b := _button_at(p)
			if b >= 0 and b != int(t.button):
				_release(_buttons[int(t.button)].action)
				t.button = b
				_press(_buttons[b].action)
		"move":
			var action := &"move_left" if p.x < size.x * 0.25 else &"move_right"
			if action != t.action:
				_release(t.action)
				t.action = action
				_press(action)
		"gesture":
			t.pos = p
			if String(t.state) != "pending":
				return
			var d: Vector2 = p - (t.start as Vector2)
			if d.y < -SWIPE_DIST and absf(d.y) > absf(d.x) * 0.7:
				t.state = "jump"
				_press(&"jump")  # Held while the finger stays down = higher jump.
			elif d.y > SWIPE_DIST and absf(d.y) > absf(d.x) * 0.7:
				t.state = "slide"
				_press(&"slide")
				_slide_release = 2


func _on_up(index: int, p: Vector2) -> void:
	if not _touches.has(index):
		return
	var t: Dictionary = _touches[index]
	_touches.erase(index)
	match String(t.kind):
		"button":
			_release(_buttons[int(t.button)].action)
		"move":
			_release(t.action)
		"gesture":
			if String(t.state) == "jump":
				_release(&"jump")
			elif String(t.state) == "pending":
				var quick := Time.get_ticks_msec() - int(t.time) <= int(TAP_TIME * 1000.0)
				if quick and p.distance_to(t.start) <= TAP_SLOP:
					_press(&"pulse")
					_pulse_release = 2
					_taps.append({"pos": p, "age": 0.0})


func _press(action: StringName) -> void:
	_held[action] = int(_held.get(action, 0)) + 1
	if int(_held[action]) == 1:
		Input.action_press(action)


func _release(action: StringName) -> void:
	_held[action] = maxi(int(_held.get(action, 0)) - 1, 0)
	if int(_held[action]) == 0:
		Input.action_release(action)


func _release_all() -> void:
	for a: StringName in _held:
		if int(_held[a]) > 0:
			Input.action_release(a)
	_held.clear()
	_touches.clear()


func _notification(what: int) -> void:
	# Never leave an action stuck down when the app loses focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_release_all()


func _pause_center() -> Vector2:
	return Vector2(size.x, 0) + PAUSE_POS


func _center(b: Dictionary) -> Vector2:
	return size * (b.anchor as Vector2) + (b.offset as Vector2)


func _button_at(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in _buttons.size():
		var d := p.distance_to(_center(_buttons[i]))
		if d <= float(_buttons[i].radius) * 1.3 and d < best_d:
			best = i
			best_d = d
	return best


func _draw() -> void:
	# Pause button.
	var pc := _pause_center()
	Draw2D.circle(self, pc, PAUSE_RADIUS, Color(0.02, 0.03, 0.05, 0.4))
	Draw2D.arc(self, pc, PAUSE_RADIUS, 0, TAU, 32, Color(accent, 0.3), 1.5, true)
	Draw2D.rect(self, Rect2(pc + Vector2(-8, -9), Vector2(5, 18)), Color(0.85, 0.93, 1.0, 0.7))
	Draw2D.rect(self, Rect2(pc + Vector2(3, -9), Vector2(5, 18)), Color(0.85, 0.93, 1.0, 0.7))
	if _scheme == "buttons":
		_draw_buttons()
	else:
		_draw_swipe_hints()


func _draw_swipe_hints() -> void:
	# Very faint zone hints so the screen stays clear.
	var y := size.y - 70.0
	var hint := Color(0.85, 0.93, 1.0, 0.16)
	var left_on := _is_held(&"move_left")
	var right_on := _is_held(&"move_right")
	if _scheme != "simple":
		_draw_icon("left", Vector2(size.x * 0.125, y), 18.0, Color(accent, 0.7) if left_on else hint)
		_draw_icon("right", Vector2(size.x * 0.375, y), 18.0, Color(accent, 0.7) if right_on else hint)
		Draw2D.line(self, Vector2(size.x * 0.25, size.y - 120), Vector2(size.x * 0.25, size.y - 24), Color(1, 1, 1, 0.05), 1.0)
	# Swipe trails on the right half.
	for t in _touches.values():
		if String(t.kind) == "gesture":
			var c := Color(accent, 0.55)
			Draw2D.line(self, t.start, t.pos, c, 3.0, true)
			Draw2D.circle(self, t.pos, 6.0, c)
	for t in _taps:
		var a := 1.0 - float(t.age) / 0.35
		Draw2D.arc(self, t.pos, 20.0 + 40.0 * (1.0 - a), 0, TAU, 32, Color(accent, 0.6 * a), 2.0, true)


func _is_held(action: StringName) -> bool:
	return int(_held.get(action, 0)) > 0


func _draw_buttons() -> void:
	for i in _buttons.size():
		var b := _buttons[i]
		var c := _center(b)
		var r: float = b.radius
		var down := _is_held(b.action)
		Draw2D.circle(self, c, r, Color(0.02, 0.03, 0.05, 0.38 if not down else 0.55))
		Draw2D.arc(self, c, r, 0, TAU, 48, Color(accent, 0.55 if down else 0.25), 2.0, true)
		_draw_icon(b.icon, c, r * 0.36, Color(accent, 0.95) if down else Color(0.85, 0.93, 1.0, 0.6))


func _draw_icon(icon: String, c: Vector2, s: float, col: Color) -> void:
	match icon:
		"left":
			Draw2D.colored_polygon(self, PackedVector2Array([c + Vector2(-s, 0), c + Vector2(s * 0.7, -s), c + Vector2(s * 0.7, s)]), col)
		"right":
			Draw2D.colored_polygon(self, PackedVector2Array([c + Vector2(s, 0), c + Vector2(-s * 0.7, -s), c + Vector2(-s * 0.7, s)]), col)
		"jump":
			Draw2D.polyline(self, PackedVector2Array([c + Vector2(-s, s * 0.4), c + Vector2(0, -s * 0.6), c + Vector2(s, s * 0.4)]), col, 4.0, true)
			Draw2D.line(self, c + Vector2(-s * 0.7, s * 0.95), c + Vector2(s * 0.7, s * 0.95), col, 3.0, true)
		"slide":
			Draw2D.polyline(self, PackedVector2Array([c + Vector2(-s, -s * 0.5), c + Vector2(0, s * 0.5), c + Vector2(s, -s * 0.5)]), col, 4.0, true)
		"pulse":
			Draw2D.arc(self, c, s * 0.9, 0, TAU, 32, col, 3.0, true)
			Draw2D.circle(self, c, s * 0.3, col)
