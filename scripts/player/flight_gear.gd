class_name FlightGear
extends Node2D
## The glider wing or parachute canopy over Kael while he flies (GLIDE),
## drawn in the game's language: a black silhouette with a cool rim light.
## The control bar / risers hang from his actual hand bones (the mocap
## "hang" clip), so the lines always meet his hands. Unfolds on deploy,
## folds away on landing. Reads the controller; never changes gameplay.

@export var player: PlayerController
@export var model: SilhouetteModel
@export var body_color: Color = Color(0.016, 0.022, 0.032)
@export var rim_color: Color = Color(0.55, 0.9, 1.0, 0.85)

var _open: float = 0.0
var _mode: int = 0
var _time: float = 0.0
var _flying: bool = false
var _tw: Tween


func _ready() -> void:
	if player == null:
		return
	player.glide_changed.connect(_on_glide)
	visible = false


func _on_glide(active: bool) -> void:
	_flying = active
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	if active:
		_mode = int(player.glide_mode)
		visible = true
		_open = 0.0
		Audio.sfx(&"whoosh", null, -2.0)
		_tw.tween_property(self, "_open", 1.0, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_tw.tween_property(self, "_open", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tw.tween_callback(func() -> void: visible = _flying)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _hands() -> Array[Vector2]:
	var l := Vector2(-6, -150)
	var r := Vector2(6, -150)
	if model != null:
		var a := model.bone_2d("LeftHand")
		var b := model.bone_2d("RightHand")
		if not is_nan(a.x):
			l = a + model.position
		if not is_nan(b.x):
			r = b + model.position
	return [l, r]


func _draw() -> void:
	if _open <= 0.01:
		return
	var f := float(player.facing) if player != null else 1.0
	var hands := _hands()
	var grip := (hands[0] + hands[1]) * 0.5
	if _mode == 0:
		draw_glider(self, _open, _time, f, grip, hands, body_color, rim_color)
	else:
		draw_parachute(self, _open, _time, grip, hands, body_color, rim_color)


## Side-on hang glider: a long swept sail above, its far wing showing behind,
## an A-frame down to the control bar in his hands.
static func draw_glider(ci: CanvasItem, k: float, time: float, f: float, grip: Vector2, hands: Array[Vector2], body_color: Color, rim_color: Color) -> void:
	var hang := grip + Vector2(0, -78.0 * k)          # Keel hang point.
	var flap := sin(time * 9.0) * 2.0
	var span := 150.0 * k
	var nose := hang + Vector2(f * span * 0.62, 10.0)
	var tail := hang + Vector2(-f * span * 0.75, -8.0 + flap)
	# Far wing: a paler sliver behind and above.
	var far := PackedVector2Array()
	for i in 13:
		var t := float(i) / 12.0
		far.append(nose.lerp(tail, t) + Vector2(-f * 14.0, -26.0 * k - sin(t * PI) * 22.0 * k))
	for i in range(12, -1, -1):
		var t := float(i) / 12.0
		far.append(nose.lerp(tail, t) + Vector2(-f * 14.0, -20.0 * k - sin(t * PI) * 8.0 * k))
	Draw2D.colored_polygon(ci, far, Color(body_color.lightened(0.08), 0.9))
	# Near sail: billowed top edge, taut lower edge.
	var sail := PackedVector2Array()
	var top := PackedVector2Array()
	for i in 17:
		var t := float(i) / 16.0
		var p := nose.lerp(tail, t) + Vector2(0, -sin(t * PI) * 26.0 * k + (flap * t))
		sail.append(p)
		top.append(p)
	for i in range(16, -1, -1):
		var t := float(i) / 16.0
		sail.append(nose.lerp(tail, t) + Vector2(0, -sin(t * PI) * 6.0 * k + 4.0))
	Draw2D.colored_polygon(ci, sail, body_color)
	Draw2D.polyline(ci, top, rim_color, 2.0, true)
	# Battens.
	for i in range(3, 15, 3):
		var t := float(i) / 16.0
		var a := nose.lerp(tail, t)
		Draw2D.line(ci, a + Vector2(0, -sin(t * PI) * 24.0 * k), a + Vector2(0, 3.0), Color(rim_color, 0.18), 1.0)
	# A-frame and control bar.
	var bar_a := hands[0] + Vector2(-f * 4.0, -4.0)
	var bar_b := hands[1] + Vector2(f * 4.0, -4.0)
	Draw2D.line(ci, hang, bar_a, body_color, 2.5, true)
	Draw2D.line(ci, hang, bar_b, body_color, 2.5, true)
	Draw2D.line(ci, bar_a + Vector2(-f * 8.0, 0), bar_b + Vector2(f * 8.0, 0), body_color, 3.0, true)
	Draw2D.line(ci, hang, nose, Color(rim_color, 0.25), 1.0, true)
	Draw2D.line(ci, hang, tail, Color(rim_color, 0.25), 1.0, true)
	# Wing-tip strobe.
	if fmod(time, 1.1) < 0.12:
		Draw2D.circle(ci, tail, 7.0, Color(1, 0.3, 0.25, 0.25))
		Draw2D.circle(ci, tail, 2.2, Color(1, 0.4, 0.35))


## Ram-air canopy: cells arched over him, lines down to two risers.
static func draw_parachute(ci: CanvasItem, k: float, time: float, grip: Vector2, hands: Array[Vector2], body_color: Color, rim_color: Color) -> void:
	var sway := sin(time * 1.6) * 0.06
	var c := grip + Vector2(0, -210.0 * k)
	var half := 130.0 * k
	var cells := 9
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in cells * 2 + 1:
		var t := float(i) / float(cells * 2)
		var a := lerpf(-1.0, 1.0, t)
		var x := a * half
		var arch := (1.0 - a * a) * 42.0 * k
		var rot := Vector2(x, -arch).rotated(sway)
		var cell_bulge := 4.0 * absf(sin(t * PI * cells)) * k
		top.append(c + rot + Vector2(0, -cell_bulge))
		bottom.append(c + Vector2(x, -arch + 22.0 * k).rotated(sway))
	var poly := PackedVector2Array(top)
	for i in range(bottom.size() - 1, -1, -1):
		poly.append(bottom[i])
	Draw2D.colored_polygon(ci, poly, body_color)
	Draw2D.polyline(ci, top, rim_color, 2.0, true)
	for i in range(2, bottom.size() - 1, 2):
		Draw2D.line(ci, top[i], bottom[i], Color(rim_color, 0.2), 1.0)
	# Suspension lines to the two risers just above his hands.
	var riser_l := hands[0] + Vector2(0, -26.0)
	var riser_r := hands[1] + Vector2(0, -26.0)
	for i in range(0, bottom.size(), 3):
		var r := riser_l if i < bottom.size() / 2 else riser_r
		Draw2D.line(ci, bottom[i], r, Color(body_color.lightened(0.15), 0.9), 1.0, true)
	Draw2D.line(ci, riser_l, hands[0], body_color, 2.5, true)
	Draw2D.line(ci, riser_r, hands[1], body_color, 2.5, true)
