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
var _trick_label: Label
var _trick_tween: Tween
const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")


func _ready() -> void:
	_best = _load_best()
	_update_best()
	_message.visible = false
	if _shards != null:
		_shards.visible = false
	if level != null:
		level.run_finished.connect(_on_finished)
		level.shards_changed.connect(_on_shards)
		level.trick_done.connect(_on_trick)
		# Health + pulse status under the timer.
		var status := HudStatus.new()
		status.player = level.player
		status.position = Vector2(34, 88)
		add_child(status)
	# Trick popup, centred, hidden until a trick lands.
	_trick_label = Label.new()
	_trick_label.add_theme_font_override(&"font", FONT_BOLD)
	_trick_label.add_theme_font_size_override(&"font_size", 30)
	_trick_label.add_theme_color_override(&"font_color", Color(0.75, 0.96, 1.0))
	_trick_label.add_theme_color_override(&"font_outline_color", Color(0, 0.05, 0.1, 0.8))
	_trick_label.add_theme_constant_override(&"outline_size", 6)
	_trick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trick_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_trick_label.offset_left = -300.0
	_trick_label.offset_right = 300.0
	_trick_label.offset_top = 190.0
	_trick_label.offset_bottom = 230.0
	_trick_label.modulate.a = 0.0
	add_child(_trick_label)


var _fps_label: Label

func _process(_delta: float) -> void:
	if level != null:
		_time_label.text = _fmt(level.run_time)
	if GameSettings.show_fps:
		if _fps_label == null:
			_fps_label = Label.new()
			_fps_label.position = Vector2(36, 120)
			_fps_label.add_theme_font_size_override(&"font_size", 16)
			_fps_label.add_theme_color_override(&"font_color", Color(0.7, 1.0, 0.75))
			add_child(_fps_label)
		_fps_label.visible = true
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	elif _fps_label != null:
		_fps_label.visible = false


func _on_finished(t: float) -> void:
	var record := _best < 0.0 or t < _best
	if record:
		_best = t
		_save_best(t)
		_update_best()
	_message.text = ("NEW BEST  %s" if record else "RUN COMPLETE  %s") % _fmt(t)
	if level != null and level.shards_total > 0:
		_message.text += "\nDATA  %d / %d" % [level.shards_collected, level.shards_total]
	if level != null and level.tricks_performed > 0:
		_message.text += "   TRICKS  %d" % level.tricks_performed
	_message.visible = true


func _on_trick(trick_name: String, _total: int) -> void:
	_trick_label.text = "+ " + trick_name
	_trick_label.modulate.a = 1.0
	_trick_label.scale = Vector2(1.25, 1.25)
	_trick_label.pivot_offset = _trick_label.size * 0.5
	if _trick_tween != null:
		_trick_tween.kill()
	_trick_tween = create_tween()
	_trick_tween.tween_property(_trick_label, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_trick_tween.tween_interval(0.6)
	_trick_tween.tween_property(_trick_label, "modulate:a", 0.0, 0.35)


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
