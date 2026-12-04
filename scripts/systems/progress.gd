class_name Progress
extends RefCounted
## The three levels, which are unlocked, and each one's best rank.
## A level unlocks when the one before it has been finished once.
## Best times live in RunHUD.SAVE_PATH; completion and ranks here.

const SAVE_PATH := "user://progress.cfg"
const LEVELS := [
	{"id": "level_01", "num": "01", "title": "ROOFTOPS", "place": "CENTRAL DISTRICT · NIGHT",
		"scene": "res://scenes/levels/level_01_rooftops.tscn"},
	{"id": "level_02", "num": "02", "title": "TRANSIT YARDS", "place": "ELEVATED YARDS · DAWN",
		"scene": "res://scenes/levels/level_02_transit.tscn"},
	{"id": "level_03", "num": "03", "title": "THE SPIRE", "place": "CENTRAL SPIRE · NIGHT",
		"scene": "res://scenes/levels/level_03_spire.tscn"},
	{"id": "level_04", "num": "04", "title": "THE HARBOR", "place": "CONTAINER PORT · STORM",
		"scene": "res://scenes/levels/level_04_harbor.tscn"},
	{"id": "level_05", "num": "05", "title": "THE FOUNDRY", "place": "SMELTING WORKS · NIGHT",
		"scene": "res://scenes/levels/level_05_foundry.tscn"},
	{"id": "level_06", "num": "06", "title": "THE SKYWAY", "place": "ABOVE THE CITY · NIGHT",
		"scene": "res://scenes/levels/level_06_skyway.tscn"},
	{"id": "level_07", "num": "07", "title": "THE TOWERS", "place": "BUSINESS DISTRICT · DAY",
		"scene": "res://scenes/levels/level_07_towers.tscn"},
	{"id": "level_08", "num": "08", "title": "THE EXPRESSWAY", "place": "ELEVATED ROADS · DUSK",
		"scene": "res://scenes/levels/level_08_expressway.tscn"},
	{"id": "level_09", "num": "09", "title": "THE UPLINK", "place": "BROADCAST TOWER · DAWN",
		"scene": "res://scenes/levels/level_09_uplink.tscn"},
	{"id": "level_10", "num": "10", "title": "THE CORE", "place": "SENTINEL CORE · NIGHT",
		"scene": "res://scenes/levels/level_10_core.tscn"},
	{"id": "level_11", "num": "11", "title": "THE UNDERCITY", "place": "FLOODED OLD CITY · NIGHT",
		"scene": "res://scenes/levels/level_11_undercity.tscn"},
	{"id": "level_12", "num": "12", "title": "THE MAGLEV LINE", "place": "EXPRESS LINE · DAWN",
		"scene": "res://scenes/levels/level_12_maglev.tscn"},
]
const RANKS := ["S", "A", "B", "C"]


static func _cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)  # Missing file is fine.
	return cfg


static func index_of(level_id: String) -> int:
	for i in LEVELS.size():
		if LEVELS[i].id == level_id:
			return i
	return -1


static func completed(level_id: String) -> bool:
	return bool(_cfg().get_value("done", level_id, false))


static func unlocked(i: int) -> bool:
	return i <= 0 or (i < LEVELS.size() and completed(LEVELS[i - 1].id))


static func best_rank(level_id: String) -> String:
	return str(_cfg().get_value("rank", level_id, ""))


static func best_time(level_id: String) -> float:
	var cfg := ConfigFile.new()
	if cfg.load(RunHUD.SAVE_PATH) != OK:
		return -1.0
	return float(cfg.get_value("best", level_id, -1.0))


## Record a finished run. Returns true if this unlocked the next level.
static func complete(level_id: String, rank: String) -> bool:
	var i := index_of(level_id)
	var was_locked := i >= 0 and i + 1 < LEVELS.size() and not unlocked(i + 1)
	var cfg := _cfg()
	cfg.set_value("done", level_id, true)
	var old := str(cfg.get_value("rank", level_id, ""))
	if old == "" or RANKS.find(rank) < RANKS.find(old):
		cfg.set_value("rank", level_id, rank)
	cfg.save(SAVE_PATH)
	return was_locked


## The scene after this level, or "" for the last one.
static func next_scene(level_id: String) -> String:
	var i := index_of(level_id)
	if i < 0 or i + 1 >= LEVELS.size():
		return ""
	return LEVELS[i + 1].scene
