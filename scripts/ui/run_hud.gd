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
var _wallet: WalletChip
var _banner: Control
var _banner_t: float = -1.0
var _banner_title: String = ""
var _banner_kicker: String = ""
var _banner_col: Color = Color(0.45, 0.92, 1.0)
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
		level.data_earned_changed.connect(func(_e: int) -> void: _wallet.refresh())
		if level.player != null:
			level.player.skill_unlocked.connect(_on_skill_unlocked)
		# Health + pulse status under the timer.
		var status := HudStatus.new()
		status.player = level.player
		status.position = Vector2(34, 88)
		add_child(status)
		# How far to the exit, top centre.
		var meter := ProgressMeter.new()
		meter.level = level
		add_child(meter)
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
	# The DATA wallet, under the run's shard tally.
	_wallet = WalletChip.new()
	_wallet.font_size = 20
	_wallet.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_wallet.offset_left = -250.0
	_wallet.offset_right = -124.0
	_wallet.offset_top = 60.0
	_wallet.offset_bottom = 92.0
	add_child(_wallet)
	# Skill-unlock banner (centre top).
	_banner = Control.new()
	_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.draw.connect(_draw_banner)
	add_child(_banner)


func _on_skill_unlocked(sid: String, result: String) -> void:
	if result == "need":
		return
	_banner_title = str(Store.ITEMS.get(sid, {}).get("name", sid))
	_banner_kicker = "FIELD UNLOCK" if result == "field" else "SKILL UNLOCKED"
	_banner_col = Color(1.0, 0.82, 0.4) if result == "field" else Color(0.45, 0.92, 1.0)
	_banner_t = 0.0
	_wallet.refresh()


func _draw_banner() -> void:
	if _banner_t < 0.0:
		return
	# A toast under the wallet (top right), clear of the hint blimp.
	var t := _banner_t
	var a := clampf(t / 0.15, 0.0, 1.0) * clampf((2.2 - t) / 0.4, 0.0, 1.0)
	var grow := 1.0 - pow(1.0 - clampf(t / 0.35, 0.0, 1.0), 3.0)
	var bw := 330.0 * grow
	var r := Rect2(_banner.size.x - 124.0 - bw, 100.0, bw, 66.0)
	_banner.draw_rect(r, Color(0.02, 0.03, 0.05, 0.82 * a))
	_banner.draw_rect(Rect2(r.position.x, r.position.y, 3, r.size.y), Color(_banner_col, a))
	var k := clampf(t / 0.6, 0.0, 1.0)
	_banner.draw_rect(Rect2(r.position.x + (bw - 26.0) * k, r.position.y, 26, r.size.y), Color(1, 1, 1, 0.18 * (1.0 - k)))
	if bw < 200.0:
		return
	_banner.draw_string(FONT_BOLD, r.position + Vector2(18, 22), _banner_kicker, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(_banner_col, a))
	_banner.draw_string(FONT_BOLD, r.position + Vector2(18, 52), _banner_title, HORIZONTAL_ALIGNMENT_LEFT, bw - 30.0, 26, Color(1, 1, 1, a))


var _fps_label: Label

func _process(_delta: float) -> void:
	if _banner_t >= 0.0:
		_banner_t += _delta
		if _banner_t > 2.2:
			_banner_t = -1.0
		_banner.queue_redraw()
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
		if MavulyTracker.status != "off":
			_fps_label.text += "  ·  MAVULY: " + MavulyTracker.status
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
		_message.text += "\nSHARDS  %d / %d" % [level.shards_collected, level.shards_total]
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
	_shards.text = "SHARDS  %d / %d" % [got, total]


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
