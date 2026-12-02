class_name RunHUD
extends CanvasLayer
## Run timer + best time. Best time is stored locally in user://.

const SAVE_PATH := "user://best_times.cfg"

@export var level: Level
@export var level_id: String = "sandbox"

@onready var _time_label: Label = %Time
@onready var _best_label: Label = %Best
@onready var _message: Label = %Message
@onready var _shards: Label = get_node_or_null(^"%Shards") as Label

var _best: float = -1.0


func _ready() -> void:
	_best = _load_best()
	_update_best()
	_message.visible = false
	if _shards != null:
		_shards.visible = false
	if level != null:
		level.run_finished.connect(_on_finished)
		level.shards_changed.connect(_on_shards)


func _process(_delta: float) -> void:
	if level != null:
		_time_label.text = _fmt(level.run_time)


func _on_finished(t: float) -> void:
	var record := _best < 0.0 or t < _best
	if record:
		_best = t
		_save_best(t)
		_update_best()
	_message.text = ("NEW BEST  %s" if record else "RUN COMPLETE  %s") % _fmt(t)
	if level != null and level.shards_total > 0:
		_message.text += "\nDATA  %d / %d" % [level.shards_collected, level.shards_total]
	_message.visible = true


func _on_shards(got: int, total: int) -> void:
	if _shards == null:
		return
	_shards.visible = total > 0
	_shards.text = "DATA  %d / %d" % [got, total]


func _update_best() -> void:
	_best_label.text = "BEST  %s" % (_fmt(_best) if _best >= 0.0 else "--:--.--")


static func _fmt(t: float) -> String:
	var m := int(t / 60.0)
	var s := fmod(t, 60.0)
	return "%02d:%05.2f" % [m, s]


func _load_best() -> float:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return -1.0
	return float(cfg.get_value("best", level_id, -1.0))


func _save_best(t: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)  # Missing file is fine.
	cfg.set_value("best", level_id, t)
	cfg.save(SAVE_PATH)
