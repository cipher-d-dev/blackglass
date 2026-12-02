class_name ScanBrackets
extends Node2D
## SENTINEL face-tracking frames: cyan corner brackets that lock onto the
## heads of chosen actors one after another, turning red when hostile.

@export var color: Color = Color(0.45, 0.92, 1.0)
var targets: Array[Node2D] = []
var head_offset: Vector2 = Vector2(0, -80)
var box: float = 34.0
var shown: int = 0
var hostile: bool = false
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var c := Color(1.0, 0.25, 0.15) if hostile else color
	for i in mini(shown, targets.size()):
		var t := targets[i]
		if not is_instance_valid(t):
			continue
		var p := to_local(t.global_position + head_offset * t.scale.y)
		var s := box * (1.0 + 0.08 * sin(_time * 8.0 + float(i)))
		var a := s * 0.35
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var q: Vector2 = p + corner * s * 0.5
			draw_line(q, q - Vector2(corner.x * a, 0), c, 2.0)
			draw_line(q, q - Vector2(0, corner.y * a), c, 2.0)
