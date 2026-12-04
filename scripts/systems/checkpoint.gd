@tool
class_name Checkpoint
extends Area2D
## Touching this sets the player's respawn point. Draws a small relay beacon
## that switches from dim to lit cyan when activated.

signal activated(checkpoint: Checkpoint)

@export var active: bool = false:
	set(v): active = v; queue_redraw()

var _time: float = 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body_entered)


var _clock: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	_clock += delta
	if _clock >= 0.1 and (Engine.is_editor_hint() or OnScreen.check(self, 300.0)):
		_clock = 0.0
		queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if active or not body is PlayerController:
		return
	active = true
	Audio.sfx(&"checkpoint", global_position)
	activated.emit(self)


func _draw() -> void:
	var c := Color(0.4, 0.88, 1.0) if active else Color(0.35, 0.42, 0.5)
	Draw2D.rect(self, Rect2(-3, -64, 6, 64), Color(0.03, 0.035, 0.045))
	Draw2D.rect(self, Rect2(-9, -4, 18, 4), Color(0.03, 0.035, 0.045))
	var pulse := 0.6 + 0.4 * sin(_time * 3.0) if active else 0.5
	if active:
		Draw2D.circle(self, Vector2(0, -68), 22.0, Color(c, 0.08 * pulse))
		Draw2D.circle(self, Vector2(0, -68), 10.0, Color(c, 0.2 * pulse))
	Draw2D.circle(self, Vector2(0, -68), 4.5, Color(c, pulse))
