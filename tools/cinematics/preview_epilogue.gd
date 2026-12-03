extends SceneTree
## Plays the Level 10 epilogue film on its own, for review renders:
## xvfb-run ... --write-movie out.avi --script res://tools/cinematics/preview_epilogue.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var f := EpilogueFilm.new()
	root.add_child(f)
	await f.play()
	await f.roll_credits()
	quit()
