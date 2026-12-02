class_name FinishZone
extends Area2D
## Ends the run when the player enters. Tells the nearest ancestor Level.

func _ready() -> void:
	body_entered.connect(func(body: Node2D) -> void:
		if body is PlayerController:
			var n: Node = get_parent()
			while n != null and not n is Level:
				n = n.get_parent()
			if n != null:
				(n as Level).finish())
