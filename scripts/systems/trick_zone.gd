@tool
class_name TrickZone
extends Area2D
## A marked trick spot. While the player is inside the window and moving the
## right way, the matching gesture (UP = jump / swipe up, DOWN = slide /
## swipe down) performs a dedicated parkour move along an authored path.
##
## Origin = take-off point at floor level. The path is built from the trick
## type and `span` (local, x forward, y up = negative). `direction` flips it.
## Mandatory spots catch a miss (fall below catch_depth) and put the player
## back at retry_offset, without damage.

signal performed(zone: TrickZone)

enum Trick { SPEED_VAULT, WALL_FLIP, DIVE_ROLL, BAR_SWING, RAIL_GRIND }
enum Gesture { UP, DOWN }

const NAMES := {
	Trick.SPEED_VAULT: "SPEED VAULT",
	Trick.WALL_FLIP: "WALL FLIP",
	Trick.DIVE_ROLL: "DIVE ROLL",
	Trick.BAR_SWING: "BAR SWING",
	Trick.RAIL_GRIND: "RAIL GRIND",
}

@export var trick: Trick = Trick.SPEED_VAULT:
	set(v): trick = v; queue_redraw()
## Width (x) and height (y, positive = up) the move covers.
@export var span: Vector2 = Vector2(260, 110):
	set(v): span = v; queue_redraw()
@export var direction: int = 1:
	set(v): direction = 1 if v >= 0 else -1; queue_redraw()
## Trigger window, local to the origin.
@export var window: Rect2 = Rect2(-150, -140, 170, 150):
	set(v): window = v; _sync_shape(); queue_redraw()
@export var mandatory: bool = false:
	set(v): mandatory = v; queue_redraw()
## Mandatory only: falling this far below the origin counts as a miss.
@export var catch_depth: float = 220.0
@export var retry_offset: Vector2 = Vector2(-240, 0)

var _player: PlayerController
var _time: float = 0.0
var _used_recently: float = 0.0
## Unlock effect clock (-1 = idle) and what happened ("bought", "field", "need").
var _fx_t: float = -1.0
var _fx_result: String = ""
const FX_TIME := 1.6


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	monitorable = false
	_sync_shape()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_enter)
		body_exited.connect(_on_exit)


func _sync_shape() -> void:
	if not is_inside_tree():
		return
	var cs := get_node_or_null(^"Window") as CollisionShape2D
	if cs == null:
		cs = CollisionShape2D.new()
		cs.name = "Window"
		add_child(cs, false, Node.INTERNAL_MODE_FRONT)
	var r := RectangleShape2D.new()
	r.size = window.size
	cs.shape = r
	cs.position = window.get_center()


func gesture() -> Gesture:
	match trick:
		Trick.SPEED_VAULT, Trick.WALL_FLIP:
			return Gesture.UP
		_:
			return Gesture.DOWN


func trick_name() -> String:
	return NAMES[trick]


func duration() -> float:
	match trick:
		Trick.SPEED_VAULT: return 0.42
		Trick.WALL_FLIP: return 0.62
		Trick.DIVE_ROLL: return 0.55
		Trick.BAR_SWING: return 0.6
		Trick.RAIL_GRIND: return maxf(0.3, span.x / 640.0)
	return 0.5


## Velocity handed back to the player when the move ends (direction applied).
func exit_velocity(entry_speed: float) -> Vector2:
	var d := float(direction)
	match trick:
		Trick.SPEED_VAULT: return Vector2(d * maxf(entry_speed, 470.0), 0.0)
		Trick.WALL_FLIP: return Vector2(d * 300.0, 0.0)
		Trick.DIVE_ROLL: return Vector2(d * maxf(entry_speed, 430.0), 0.0)
		Trick.BAR_SWING: return Vector2(d * 560.0, -380.0)
		Trick.RAIL_GRIND: return Vector2(d * 640.0, 0.0)
	return Vector2.ZERO


## Path in local space (origin = take-off), before direction flip.
func local_path() -> PackedVector2Array:
	var w := span.x
	var h := span.y
	match trick:
		Trick.SPEED_VAULT:
			return PackedVector2Array([Vector2(0, 0), Vector2(w * 0.35, -h - 22), Vector2(w * 0.65, -h - 16), Vector2(w, 0)])
		Trick.WALL_FLIP:
			return PackedVector2Array([Vector2(0, 0), Vector2(w * 0.55, -h * 0.55), Vector2(w * 0.7, -h - 46), Vector2(w, -h)])
		Trick.DIVE_ROLL:
			return PackedVector2Array([Vector2(0, 0), Vector2(w * 0.3, -h), Vector2(w * 0.62, -h), Vector2(w, 0)])
		Trick.BAR_SWING:
			return PackedVector2Array([Vector2(0, 0), Vector2(w * 0.3, 30), Vector2(w * 0.55, 48), Vector2(w * 0.8, -10), Vector2(w, -60)])
		Trick.RAIL_GRIND:
			return PackedVector2Array([Vector2(0, 0), Vector2(w * 0.5, -h * 0.5), Vector2(w, -h)])
	return PackedVector2Array([Vector2.ZERO, Vector2(w, 0)])


func global_path() -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in local_path():
		out.append(to_global(Vector2(p.x * float(direction), p.y)))
	return out


## Called by the player when the matching gesture happens inside the window.
func can_trigger(p: PlayerController) -> bool:
	if _used_recently > 0.0:
		return false
	if p.facing != direction:
		return false
	return p.state in [PlayerController.State.GROUND, PlayerController.State.AIR,
		PlayerController.State.SLIDE, PlayerController.State.ROLL, PlayerController.State.VAULT]


## A locked skill was attempted here (see Store.field_unlock).
func play_unlock(result: String) -> void:
	_fx_t = 0.0
	_fx_result = result
	if result == "need":
		Audio.sfx(&"ui_back", global_position, 0.0)
	else:
		Audio.sfx(&"lock_on", global_position, 2.0)
		Audio.sfx(&"shard", global_position, 0.0)
		Audio.sfx(&"pulse", global_position, -6.0)
	queue_redraw()


func skill_id() -> String:
	return Store.skill_for_trick(trick)


func notify_performed() -> void:
	_used_recently = 0.5
	performed.emit(self)


func _on_enter(body: Node2D) -> void:
	if body is PlayerController:
		_player = body
		_player.active_trick_zone = self


func _on_exit(body: Node2D) -> void:
	if body is PlayerController and (body as PlayerController).active_trick_zone == self:
		(body as PlayerController).active_trick_zone = null


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_used_recently = maxf(_used_recently - delta, 0.0)
	if not mandatory:
		return
	var p := _player if _player != null else get_tree().get_first_node_in_group(&"player") as PlayerController
	if p == null:
		return
	_player = p
	var local := to_local(p.global_position)
	var x_forward := local.x * float(direction)
	if x_forward > -260.0 and x_forward < span.x + 80.0 and local.y > catch_depth:
		p.reposition(to_global(Vector2(retry_offset.x * float(direction), retry_offset.y)))


var _clock: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	if _fx_t >= 0.0:
		_fx_t += delta
		if _fx_t > FX_TIME:
			_fx_t = -1.0
		queue_redraw()
		return
	if _clock >= 1.0 / 30.0 and (Engine.is_editor_hint() or OnScreen.check(self, 500.0)):
		_clock = 0.0
		queue_redraw()


const CARD_KIND := {
	Trick.SPEED_VAULT: "speed_vault", Trick.WALL_FLIP: "wall_flip", Trick.DIVE_ROLL: "dive_roll",
	Trick.BAR_SWING: "bar_swing", Trick.RAIL_GRIND: "rail_grind",
}


func _draw() -> void:
	# Cue: a glass skill card (still of the move, its name, the gesture)
	# projected from a pad at the take-off point, plus a faint dotted
	# preview of the move. Fades away once the player is past.
	var cyan := Color(0.45, 0.92, 1.0)
	var near := _player != null and _player.active_trick_zone == self
	var pulse := 0.55 + 0.45 * sin(_time * (8.0 if near else 3.0))
	var alpha := 1.0
	if _player != null and not Engine.is_editor_hint():
		var ahead := to_local(_player.global_position).x * float(direction)
		alpha = clampf(1.0 - (ahead - span.x - 40.0) / 200.0, 0.0, 1.0)
	var hot := 1.0 if near else 0.0
	var card := Vector2(-40.0 * float(direction), -215.0)
	var sid := "" if Engine.is_editor_hint() else skill_id()
	var lock := 0.0 if sid == "" or Store.owns(sid) else 1.0
	if _fx_t >= 0.0 and _fx_result != "need":
		lock = 1.0 - clampf(_fx_t / 0.55, 0.0, 1.0)
		alpha = maxf(alpha, 1.0 - clampf((_fx_t - 1.0) / 0.6, 0.0, 1.0))
	if _fx_t >= 0.0 and _fx_result == "need":
		card.x += sin(_fx_t * 60.0) * 8.0 * maxf(0.0, 1.0 - _fx_t * 2.5)
	SkillCard.draw_card(self, card, CARD_KIND[trick], _time, hot, mandatory, alpha, Vector2(0, -2), lock,
		Store.price(sid) if sid != "" else -1)
	if _fx_t >= 0.0:
		_draw_unlock_fx(card)
	var path := local_path()
	for i in range(path.size() - 1):
		var a := Vector2(path[i].x * float(direction), path[i].y - 44.0)
		var b := Vector2(path[i + 1].x * float(direction), path[i + 1].y - 44.0)
		var n := int(a.distance_to(b) / 14.0)
		for k in n:
			if k % 2 == 0:
				Draw2D.circle(self, a.lerp(b, float(k) / float(maxi(n, 1))), 1.6, Color(cyan, (0.18 + 0.12 * pulse) * alpha))


## Unlock burst over the card: white flash, an expanding ring, sparks, and
## the result rising above it. Denied: a red "NEED n DATA".
func _draw_unlock_fx(card: Vector2) -> void:
	var t := _fx_t
	var sz := SkillCard.SIZE
	if _fx_result == "need":
		var a := clampf(1.0 - (t - 1.0) / 0.6, 0.0, 1.0)
		var txt := "NEED %d DATA" % Store.price(skill_id())
		_tag(card + Vector2(0, -sz.y * 0.5 - 30.0), txt, Color(1.0, 0.35, 0.3), a)
		return
	var cyan := Color(0.45, 0.92, 1.0)
	var gold := Color(1.0, 0.82, 0.4)
	var col := gold if _fx_result == "field" else cyan
	# Flash over the card.
	var fa := clampf(1.0 - t / 0.35, 0.0, 1.0)
	if fa > 0.0:
		Draw2D.rect(self, Rect2(card - sz * 0.5, sz), Color(1, 1, 1, 0.55 * fa))
	# Ring and sparks.
	var k := clampf(t / 0.7, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	Draw2D.arc(self, card, 40.0 + 150.0 * e, 0, TAU, 48, Color(col, 0.8 * (1.0 - k)), 4.0 * (1.0 - k) + 1.0, true)
	Draw2D.arc(self, card, 20.0 + 90.0 * e, 0, TAU, 40, Color(1, 1, 1, 0.6 * (1.0 - k)), 2.0, true)
	for i in 18:
		var ang := TAU * float(i) / 18.0 + 0.3 * sin(float(i) * 7.1)
		var d := Vector2(cos(ang), sin(ang))
		var r0 := 30.0 + 170.0 * e * (0.7 + 0.3 * fmod(float(i) * 0.37, 1.0))
		Draw2D.line(self, card + d * r0, card + d * (r0 + 14.0 * (1.0 - k)), Color(col, 0.9 * (1.0 - k)), 2.0)
	# Result text rising.
	var ta := clampf(t / 0.2, 0.0, 1.0) * clampf((FX_TIME - t) / 0.5, 0.0, 1.0)
	var y := -sz.y * 0.5 - 34.0 - 20.0 * e
	if _fx_result == "field":
		_tag(card + Vector2(0, y), "FIELD UNLOCK", gold, ta)
	else:
		_tag(card + Vector2(0, y), "UNLOCKED   -%d" % Store.price(skill_id()), cyan, ta, true)


func _tag(at: Vector2, text: String, col: Color, a: float, diamond: bool = false) -> void:
	var f := SkillCard.FONT
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + (22.0 if diamond else 0.0)
	var r := Rect2(at - Vector2(w * 0.5 + 14.0, 18.0), Vector2(w + 28.0, 30.0))
	Draw2D.rect(self, r, Color(0.02, 0.03, 0.05, 0.85 * a))
	Draw2D.rect(self, Rect2(r.position.x, r.end.y - 2.0, r.size.x, 2.0), Color(col, a))
	draw_string(f, Vector2(r.position.x + 14.0, at.y + 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, a))
	if diamond:
		SkillCard.draw_diamond(self, Vector2(r.end.x - 22.0, at.y - 3.0), 6.0, Color(col, a))
