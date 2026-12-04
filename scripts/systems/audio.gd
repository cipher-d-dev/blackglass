class_name Audio
extends Node
## Sound for the whole game, without an autoload: a persistent host node is
## created under the SceneTree root on first use, so music keeps playing
## across scene changes.
##   Audio.sfx(&"jump")                 non-positional effect
##   Audio.sfx(&"bolt_fire", position)  positional effect in the world
##   Audio.music(true)                  start the two-layer music + rain
##   Audio.set_intensity(1.0)           crossfade toward the intense layer

const SFX_PATH := "res://assets/audio/sfx/%s.ogg"
const MUSIC_CALM := "res://assets/audio/music/music_calm.ogg"
const MUSIC_INTENSE := "res://assets/audio/music/music_intense.ogg"
const MUSIC_THEME := "res://assets/audio/music/music_theme.ogg"
const MUSIC_SOLEMN := "res://assets/audio/music/music_solemn.ogg"
const AMBIENCE := "res://assets/audio/sfx/ambience_rain.ogg"

## Per-sound mix (dB) so loud synth hits sit under the music correctly.
const MIX := {
	&"step_0": -11.0, &"step_1": -11.0, &"step_2": -11.0, &"slide": -6.0, &"jump": -6.0,
	&"land": -6.0, &"land_hard": -3.0, &"whoosh": -5.0, &"trick": -3.0, &"head_bump": -4.0,
	&"pulse": -2.0, &"bolt_fire": -5.0, &"bolt_pop": -8.0, &"lock_on": -6.0, &"hurt": -1.0,
	&"drone_down": -2.0, &"shard": -4.0, &"checkpoint": -6.0, &"glass": -1.0, &"explosion": 0.0,
	&"ui_click": -8.0, &"ui_back": -8.0, &"device_beep": -6.0, &"death": -2.0,
}

static var _host: Audio
static var _cache: Dictionary = {}

var _solemn: AudioStreamPlayer
var _solemn_on: bool = false
var _solemn_k: float = 0.0
var _theme: AudioStreamPlayer
var _theme_on: bool = false
var _theme_k: float = 0.0
var _calm: AudioStreamPlayer
var _intense: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _intensity: float = 0.0
var _target_intensity: float = 0.0
var _music_on: bool = false


static func _get_host() -> Audio:
	if _host != null and is_instance_valid(_host):
		return _host
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	_host = Audio.new()
	_host.name = "AudioHost"
	_host.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_host)
	return _host


static func _stream(sfx_name: StringName) -> AudioStream:
	if _cache.has(sfx_name):
		return _cache[sfx_name]
	var path := SFX_PATH % String(sfx_name)
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	_cache[sfx_name] = s
	return s


## Play a one-shot effect. `at` = world position for 2D panning/attenuation.
static func sfx(sfx_name: StringName, at: Variant = null, volume_db: float = 0.0, pitch_jitter: float = 0.06) -> void:
	var host := _get_host()
	var stream := _stream(sfx_name)
	if host == null or stream == null:
		return
	var p: Node
	if at is Vector2:
		var p2 := AudioStreamPlayer2D.new()
		p2.max_distance = 1800.0
		p2.attenuation = 1.4
		p2.stream = stream
		p2.bus = &"SFX"
		p2.volume_db = float(MIX.get(sfx_name, 0.0)) + volume_db
		p2.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
		var scene := (Engine.get_main_loop() as SceneTree).current_scene
		if scene == null:
			return
		scene.add_child(p2)
		p2.global_position = at
		p = p2
		p2.finished.connect(p2.queue_free)
		p2.play()
	else:
		var p1 := AudioStreamPlayer.new()
		p1.stream = stream
		p1.bus = &"SFX"
		p1.volume_db = float(MIX.get(sfx_name, 0.0)) + volume_db
		p1.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
		p1.process_mode = Node.PROCESS_MODE_ALWAYS
		if host.is_inside_tree():
			host.add_child(p1)
		else:
			host.add_child.call_deferred(p1)
		p = p1
		p1.finished.connect(p1.queue_free)
		if p1.is_inside_tree():
			p1.play()
		else:
			p1.ready.connect(p1.play)


static func music(on: bool) -> void:
	var host := _get_host()
	if host != null:
		host._set_music(on)


## Main theme (title screen, opening film) instead of the gameplay pair.
static func theme(on: bool) -> void:
	var host := _get_host()
	if host != null:
		host._theme_on = on
		if on and host._theme != null and host._theme.stream != null and not host._theme.playing and host._music_on:
			host._theme.play()


## A sombre cue for story moments (Level 12's ending). Plays over silence,
## even with the gameplay music switched off by a cutscene.
static func solemn(on: bool) -> void:
	var host := _get_host()
	if host == null or host._solemn == null or host._solemn.stream == null:
		return
	host._solemn_on = on
	if on and not host._solemn.playing:
		host._solemn.play()


static func set_intensity(value: float) -> void:
	var host := _get_host()
	if host != null:
		host._target_intensity = clampf(value, 0.0, 1.0)


func _ready() -> void:
	_calm = _make_player(MUSIC_CALM, &"Music")
	_intense = _make_player(MUSIC_INTENSE, &"Music")
	_rain = _make_player(AMBIENCE, &"SFX")
	_theme = _make_player(MUSIC_THEME, &"Music")
	_solemn = _make_player(MUSIC_SOLEMN, &"Music")
	if _music_on:
		_start()


func _make_player(path: String, bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	if ResourceLoader.exists(path):
		var s := load(path) as AudioStreamOggVorbis
		if s != null:
			s.loop = true
		p.stream = s
	p.volume_db = -80.0
	add_child(p)
	return p


func _set_music(on: bool) -> void:
	if on == _music_on:
		return
	_music_on = on
	if not is_inside_tree():
		return
	if on:
		_start()


func _start() -> void:
	if _calm.stream == null:
		return
	_calm.play()
	_intense.play()
	_rain.play()
	if _theme_on and _theme.stream != null:
		_theme.play()


func _process(delta: float) -> void:
	if _calm == null:
		return
	if _solemn != null:
		_solemn_k = move_toward(_solemn_k, 1.0 if _solemn_on else 0.0, delta * (0.5 if _solemn_on else 0.35))
		_solemn.volume_db = linear_to_db(maxf(0.0001, 0.85 * _solemn_k))
		if _solemn_k <= 0.0 and _solemn.playing:
			_solemn.stop()
	_intensity = move_toward(_intensity, _target_intensity if _music_on else 0.0, delta * 0.8)
	var master := 1.0 if _music_on else 0.0
	_theme_k = move_toward(_theme_k, 1.0 if _theme_on else 0.0, delta * 0.6)
	var game := 1.0 - _theme_k
	_theme.volume_db = linear_to_db(maxf(0.0001, 0.9 * _theme_k * master))
	if _theme_k <= 0.0 and _theme.playing:
		_theme.stop()
	# Calm and chase are separate loops: the chase fades over the calm one.
	_calm.volume_db = linear_to_db(maxf(0.0001, 0.8 * (1.0 - 0.7 * _intensity) * game * master))
	_intense.volume_db = linear_to_db(maxf(0.0001, 0.9 * _intensity * game * master))
	_rain.volume_db = linear_to_db(maxf(0.0001, 0.55 * master))
	if not _music_on and _calm.playing and _intensity <= 0.0:
		_calm.stop()
		_intense.stop()
		_rain.stop()
		_theme.stop()
