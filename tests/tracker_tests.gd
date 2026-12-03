extends SceneTree
## Mavuly tracker: never runs here, and builds the documented bodies.
## Sends nothing over the network. Run:
## godot --headless --path . --script res://tests/tracker_tests.gd

var _fails := 0


func _check(name: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + name)
	if not ok:
		_fails += 1


func _init() -> void:
	_check("never runs under a test script or on desktop", not MavulyTracker.should_run(self))
	MavulyTracker.start(self)
	_check("start() adds nothing here", root.get_node_or_null(^"MavulyTracker") == null and MavulyTracker.status == "off")
	var s: Dictionary = JSON.parse_string(MavulyTracker.start_body("pk_live_test", "halcyon-abc123"))
	_check("session-start body is {appKey, deviceId}", s.size() == 2 and s.appKey == "pk_live_test" and s.deviceId == "halcyon-abc123")
	var h: Dictionary = JSON.parse_string(MavulyTracker.heartbeat_body("550e8400"))
	_check("heartbeat body is {sessionId}", h.size() == 1 and h.sessionId == "550e8400")
	var id := MavulyTracker.device_id()
	_check("device id is stored and at least 6 chars", id.length() >= 6 and MavulyTracker.device_id() == id)
	_check("heartbeat every 30 s", is_equal_approx(MavulyTracker.HEARTBEAT_EVERY, 30.0))
	print("\n%s" % ("all passed" if _fails == 0 else "%d failed" % _fails))
	quit(_fails)
