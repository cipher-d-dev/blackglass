extends SceneTree
## Renders the gear in a real level for a visual check (write-movie):
## a jump + boot air jump, then a jump + jet pack thrust. Wipes the save.

var _lvl: Level
var _f := 0
var _phase := 0


func _init() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.SAVE_PATH))
	Store.reload()
	var gear: String = "boots"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("gear="):
			gear = a.substr(5)
	Store.grant("gear_kinetic_boots" if gear == "boots" else "gear_jet_pack")
	Store.grant("style_cyan")
	Store.set_style("style_cyan")
	GameSettings.load_settings()
	GameSettings.control_scheme = "simple"
	GameSettings.apply()
	_lvl = (load("res://scenes/levels/level_01_rooftops.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_lvl)


func _physics_process(_d: float) -> bool:
	_f += 1
	for at in [60, 140]:
		if _f == at:
			Input.action_press(&"jump")
		if _f == at + 3:
			Input.action_release(&"jump")
		if _f == at + 20:
			Input.action_press(&"jump")
		if _f == at + 60:
			Input.action_release(&"jump")
	return false
