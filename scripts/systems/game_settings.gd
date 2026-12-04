class_name GameSettings
extends RefCounted
## Player settings, stored in user://settings.cfg. Static so any script can
## read them without an autoload. Call GameSettings.load_settings() once at
## startup and save() after changes; apply() pushes them to the engine.

const PATH := "user://settings.cfg"

## "simple" (default: auto-run, swipe up = jump, down = slide, like
## Vector), or the classic modes "swipe" / "buttons" (steer yourself).
static var control_scheme: String = "simple"
static var music_volume: float = 0.8
static var sfx_volume: float = 0.9
static var screen_shake: bool = true
## "performance" renders at 720p and scales up (default on phones);
## "quality" renders at full screen resolution.
static var show_fps: bool = false
## "wide" (see more of the city) or "close" (Kael bigger on screen).
static var camera_view: String = "close"
static var graphics: String = "performance" if OS.has_feature("mobile") else "quality"
## Game speed: "slow" (default, a calmer pace) or "fast" (full speed).
static var game_speed: String = "slow"
## Level 1 guided tutorial: "first" (until Level 1 is cleared), "always", "off".
static var tutorial: String = "first"
## easy = the original game (falls are free); medium (default) and hard:
## falls cost a life, lasers are faster, Sentinels react quicker. Hard
## also starts with 2 lives and checkpoints don't heal.
static var difficulty: String = "medium"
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
		graphics = String(cfg.get_value("video", "graphics", graphics))
		show_fps = bool(cfg.get_value("video", "show_fps", show_fps))
		camera_view = String(cfg.get_value("video", "camera", camera_view))
		tutorial = String(cfg.get_value("game", "tutorial", tutorial))
		game_speed = String(cfg.get_value("game", "speed", game_speed))
		difficulty = String(cfg.get_value("game", "difficulty", difficulty))
	if not difficulty in ["easy", "medium", "hard"]:
		difficulty = "medium"
	if not game_speed in ["slow", "fast"]:
		game_speed = "slow"
	if not control_scheme in ["simple", "swipe", "buttons"]:
		control_scheme = "simple"
	apply()


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "scheme", control_scheme)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("video", "screen_shake", screen_shake)
	cfg.set_value("video", "graphics", graphics)
	cfg.set_value("video", "show_fps", show_fps)
	cfg.set_value("video", "camera", camera_view)
	cfg.set_value("game", "tutorial", tutorial)
	cfg.set_value("game", "speed", game_speed)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.save(PATH)
	apply()


static func apply() -> void:
	_set_bus("Music", music_volume)
	_set_bus("SFX", sfx_volume)
	FollowCamera.shake_enabled = screen_shake
	PlayerController.auto_run = control_scheme == "simple"
	FollowCamera.view_zoom = 1.3 if camera_view == "close" else 1.0
	var t2 := Engine.get_main_loop() as SceneTree
	if t2 != null:
		t2.call_group(&"follow_camera", &"apply_view")
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		# Viewport mode draws the 2D scene at the 1280x720 base size and
		# scales the result: ~2.8x fewer pixels on a 2400x1080 phone.
		tree.root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if graphics == "performance" else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS


## The time scale a level runs at: everything (Kael, Sentinels, traffic)
## moves at this fraction of full speed. Slow-motion effects scale from it.
static func pace() -> float:
	return 0.8 if game_speed == "slow" else 1.0


## Pick a tuning value by difficulty: diff(easy, medium, hard).
static func diff(easy: float, medium: float, hard: float) -> float:
	match difficulty:
		"easy": return easy
		"hard": return hard
	return medium


## Falling off the city costs a life on medium and hard.
static func falls_hurt() -> bool:
	return difficulty != "easy"


static func _set_bus(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))
