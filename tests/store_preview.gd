extends SceneTree
## Renders the store for a visual check (write-movie). Wipes the save.

var _s: StoreScreen
var _f := 0


func _init() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Progress.SAVE_PATH))
	Store.reload()
	for i in 40:
		Store.collect_shard("preview", "S%d" % i)
	_s = StoreScreen.new()
	root.add_child.call_deferred(_s)


func _process(_d: float) -> bool:
	_f += 1
	match _f:
		40: _s._select("skill_bar_swing")
		50: _s._act()
		75: _s._select("skill_wall_flip")
		80: _s._act()
		110: _s._set_tab("gear")
		120: _s._select("gear_kinetic_boots")
		125: _s._act()
		150: _s._select("gear_jet_pack")
		155: _s._act()
		185: _s._set_tab("style")
		195: _s._select("style_ember")
		200: _s._act()
	return false
