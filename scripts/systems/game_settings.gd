class_name GameSettings
extends RefCounted
## Player settings, stored in user://settings.cfg. Static so any script can
## read them without an autoload. Call GameSettings.load_settings() once at
## startup and save() after changes; apply() pushes them to the engine.

const PATH := "user://settings.cfg"

## "swipe" (default) or "buttons".
static var control_scheme: String = "swipe"
static var music_volume: float = 0.8
static var sfx_volume: float = 0.9
static var screen_shake: bool = true
static var _loaded: bool = false


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		control_scheme = String(cfg.get_value("controls", "scheme", control_scheme))
		music_volume = float(cfg.get_value("audio", "music", music_volume))
		sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
		screen_shake = bool(cfg.get_value("video", "screen_shake", screen_shake))
	if control_scheme != "swipe" and control_scheme != "buttons":
		control_scheme = "swipe"
	apply()


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "scheme", control_scheme)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("video", "screen_shake", screen_shake)
	cfg.save(PATH)
	apply()


static func apply() -> void:
	_set_bus("Music", music_volume)
	_set_bus("SFX", sfx_volume)
	FollowCamera.shake_enabled = screen_shake


static func _set_bus(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))
