extends SceneTree
## Loads every level in turn in one process, as a player going 1 -> 10
## would, and prints memory after each: anything that keeps growing is a leak.

var _i := 0
var _t := 0.0
var _rounds := 2

func _initialize() -> void:
	_next()

func _next() -> void:
	var levels := ["01_rooftops","02_transit","03_spire","04_harbor","05_foundry","06_skyway","07_towers","08_expressway","09_uplink","10_core"]
	if _i >= levels.size() * _rounds:
		quit()
		return
	change_scene_to_file("res://scenes/levels/level_%s.tscn" % levels[_i % levels.size()])
	_i += 1
	_t = 0.0

func _process(delta: float) -> bool:
	_t += delta
	if _t > 4.0:
		print("after L%d: objs=%d nodes=%d orphans=%d mem=%.1fMB tex=%.1fMB vram=%.1fMB rids_ci? res=%d" % [
			(_i - 1) % 10 + 1,
			Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])
		_next()
	return false
