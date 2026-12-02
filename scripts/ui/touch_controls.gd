class_name TouchControls
extends Control
## Multi-touch on-screen buttons that press the same InputMap actions as the
## keyboard, so gameplay code never knows the difference.
## Left thumb: ◀ ▶ (slide your thumb between them). Right thumb: jump, slide, pulse.
## Hidden on devices without a touchscreen unless a touch is detected.
## Phase 2 version: functional layout. Final art pass happens in Phase 6.

@export var force_visible: bool = false
@export var accent: Color = Color(0.45, 0.88, 1.0)

## name -> {action, anchor (fraction of screen), offset (px from anchor), radius, icon}
var _buttons: Array[Dictionary] = [
	{"action": &"move_left", "anchor": Vector2(0, 1), "offset": Vector2(105, -105), "radius": 66.0, "icon": "left"},
	{"action": &"move_right", "anchor": Vector2(0, 1), "offset": Vector2(255, -105), "radius": 66.0, "icon": "right"},
	{"action": &"jump", "anchor": Vector2(1, 1), "offset": Vector2(-120, -120), "radius": 78.0, "icon": "jump"},
	{"action": &"slide", "anchor": Vector2(1, 1), "offset": Vector2(-290, -82), "radius": 58.0, "icon": "slide"},
	{"action": &"pulse", "anchor": Vector2(1, 1), "offset": Vector2(-130, -300), "radius": 54.0, "icon": "pulse"},
]
var _touches: Dictionary = {}  # touch index -> button index
var _pressed: Dictionary = {}  # button index -> number of fingers on it


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = force_visible or DisplayServer.is_touchscreen_available()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if not visible:
			visible = true
		if t.pressed:
			var b := _button_at(t.position)
			if b >= 0:
				_touches[t.index] = b
				_press(b)
		elif _touches.has(t.index):
			_release(_touches[t.index])
			_touches.erase(t.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if not _touches.has(d.index):
			return
		var current: int = _touches[d.index]
		var b := _button_at(d.position)
		# Allow sliding a thumb between left/right (or onto another button).
		if b >= 0 and b != current:
			_release(current)
			_touches[d.index] = b
			_press(b)
			queue_redraw()


func _press(b: int) -> void:
	_pressed[b] = _pressed.get(b, 0) + 1
	if _pressed[b] == 1:
		Input.action_press(_buttons[b].action)


func _release(b: int) -> void:
	_pressed[b] = maxi(_pressed.get(b, 0) - 1, 0)
	if _pressed[b] == 0:
		Input.action_release(_buttons[b].action)


func _notification(what: int) -> void:
	# Never leave an action stuck down when the app loses focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		for b: int in _pressed:
			if _pressed[b] > 0:
				Input.action_release(_buttons[b].action)
		_pressed.clear()
		_touches.clear()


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
	for i in _buttons.size():
		var b := _buttons[i]
		var c := _center(b)
		var r: float = b.radius
		var down: bool = _pressed.get(i, 0) > 0
		draw_circle(c, r, Color(0.02, 0.03, 0.05, 0.38 if not down else 0.55))
		draw_arc(c, r, 0, TAU, 48, Color(accent, 0.55 if down else 0.25), 2.0, true)
		_draw_icon(b.icon, c, r * 0.36, Color(accent, 0.95) if down else Color(0.85, 0.93, 1.0, 0.6))


func _draw_icon(icon: String, c: Vector2, s: float, col: Color) -> void:
	match icon:
		"left":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s, 0), c + Vector2(s * 0.7, -s), c + Vector2(s * 0.7, s)]), col)
		"right":
			draw_colored_polygon(PackedVector2Array([c + Vector2(s, 0), c + Vector2(-s * 0.7, -s), c + Vector2(-s * 0.7, s)]), col)
		"jump":
			draw_polyline(PackedVector2Array([c + Vector2(-s, s * 0.4), c + Vector2(0, -s * 0.6), c + Vector2(s, s * 0.4)]), col, 4.0, true)
			draw_line(c + Vector2(-s * 0.7, s * 0.95), c + Vector2(s * 0.7, s * 0.95), col, 3.0, true)
		"slide":
			draw_polyline(PackedVector2Array([c + Vector2(-s, -s * 0.5), c + Vector2(0, s * 0.5), c + Vector2(s, -s * 0.5)]), col, 4.0, true)
		"pulse":
			draw_arc(c, s * 0.9, 0, TAU, 32, col, 3.0, true)
			draw_circle(c, s * 0.3, col)
