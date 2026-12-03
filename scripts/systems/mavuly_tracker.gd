class_name MavulyTracker
extends Node
## Mavuly Hackathon user tracking (the official "Option 2: in-app SDK
## tracker", as published by Mavuly to participants):
##
##   On launch: POST https://api.mavuly.com/api/v1/hackathon/sdk/session-start
##              {"appKey": <key>, "deviceId": <id>}  ->  201 {"sessionId", "status"}
##   While the app is in use, every 30 s:
##              POST https://api.mavuly.com/api/v1/hackathon/sdk/heartbeat
##              {"sessionId": <id>}
##
## Honest by construction: it only runs in the real Android app (never in
## the editor, on desktop, in tests or bots), sends nothing but those two
## calls, never repeats them faster than Mavuly asks, sends no heartbeat
## while the app is in the background, and never retries in a loop. It
## never affects the game: failures are silent.
##
## The App Key is NOT in the repository: it is read from
## res://secrets/mavuly.cfg (git-ignored, packed into the APK at export):
##   [mavuly]
##   app_key="pk_live_..."
## deviceId: a random ID generated once and stored on the device
## (user://mavuly.cfg). No hardware IDs, no personal data.

const API := "https://api.mavuly.com/api/v1/hackathon/sdk/"
const KEY_PATH := "res://secrets/mavuly.cfg"
const DEVICE_PATH := "user://mavuly.cfg"
const HEARTBEAT_EVERY := 30.0
## After a failed session-start, wait this long before one more try.
const RETRY_AFTER := 60.0
const MAX_START_TRIES := 5

## Human-readable state, for the debug overlay and logcat.
static var status: String = "off"
static var _instance: MavulyTracker

var _key: String = ""
var _device: String = ""
var _session: String = ""
var _http: HTTPRequest
var _busy: bool = false
var _foreground: bool = true
var _wait: float = 0.0          ## Seconds until the next request is due.
var _start_tries: int = 0


## Start tracking once per app launch. Safe to call from any scene; does
## nothing unless this is the real Android app with a key configured.
static func start(tree: SceneTree) -> void:
	if _instance != null or not should_run(tree):
		return
	var key := load_key()
	if key == "":
		status = "no app key"
		return
	_instance = MavulyTracker.new()
	_instance.name = "MavulyTracker"
	_instance._key = key
	tree.root.add_child.call_deferred(_instance)


## Real Android app only: not the editor, not desktop, not a test script.
static func should_run(tree: SceneTree) -> bool:
	if OS.has_feature("editor") or not OS.has_feature("android"):
		return false
	if tree.get_script() != null:  # Headless tests and bots.
		return false
	return true


static func load_key() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(KEY_PATH) != OK:
		return ""
	return str(cfg.get_value("mavuly", "app_key", "")).strip_edges()


## A random device ID, made once and kept on the device (>= 6 chars).
static func device_id() -> String:
	var cfg := ConfigFile.new()
	cfg.load(DEVICE_PATH)
	var id := str(cfg.get_value("device", "id", ""))
	if id.length() < 6:
		var crypto := Crypto.new()
		id = "halcyon-" + crypto.generate_random_bytes(16).hex_encode()
		cfg.set_value("device", "id", id)
		cfg.save(DEVICE_PATH)
	return id


static func start_body(key: String, device: String) -> String:
	return JSON.stringify({"appKey": key, "deviceId": device})


static func heartbeat_body(session: String) -> String:
	return JSON.stringify({"sessionId": session})


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # Paused menus still count as use.
	_device = device_id()
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	_http.request_completed.connect(_on_done)
	add_child(_http)
	status = "starting"
	_send_start()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_foreground = false
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_foreground = true


func _process(delta: float) -> void:
	if not _foreground or _busy:
		return
	# Real seconds, whatever the game's time scale (slow-motion, pauses).
	_wait -= delta / maxf(Engine.time_scale, 0.01)
	if _wait > 0.0:
		return
	if _session == "":
		if _start_tries < MAX_START_TRIES:
			_send_start()
	else:
		_post("heartbeat", heartbeat_body(_session))
		_wait = HEARTBEAT_EVERY


func _send_start() -> void:
	_start_tries += 1
	_post("session-start", start_body(_key, _device))
	_wait = RETRY_AFTER


func _post(endpoint: String, body: String) -> void:
	_busy = true
	var err := _http.request(API + endpoint, PackedStringArray(["Content-Type: application/json"]),
		HTTPClient.METHOD_POST, body)
	if err != OK:
		_busy = false
		status = "request error %d" % err


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	var ok := result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300
	if _session == "":
		if ok:
			var data: Variant = JSON.parse_string(body.get_string_from_utf8())
			if data is Dictionary and str(data.get("sessionId", "")) != "":
				_session = str(data.sessionId)
				_wait = HEARTBEAT_EVERY
				status = "tracking"
				print("Mavuly: session started")
				return
		status = "start failed (%d / HTTP %d)" % [result, code]
		print("Mavuly: ", status)
		return
	if ok:
		status = "tracking"
	elif code >= 400 and code < 500:
		# The session is no longer accepted: open a new one next time.
		_session = ""
		_start_tries = 0
		_wait = HEARTBEAT_EVERY
		status = "session rejected (HTTP %d)" % code
		print("Mavuly: ", status)
	else:
		status = "heartbeat failed (%d / HTTP %d)" % [result, code]
