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
	SkillCard.draw_card(self, Vector2(-40.0 * float(direction), -215.0), CARD_KIND[trick], _time, hot, mandatory, alpha, Vector2(0, -2))
	var path := local_path()
	for i in range(path.size() - 1):
		var a := Vector2(path[i].x * float(direction), path[i].y - 44.0)
		var b := Vector2(path[i + 1].x * float(direction), path[i + 1].y - 44.0)
		var n := int(a.distance_to(b) / 14.0)
		for k in n:
			if k % 2 == 0:
				draw_circle(a.lerp(b, float(k) / float(maxi(n, 1))), 1.6, Color(cyan, (0.18 + 0.12 * pulse) * alpha))
