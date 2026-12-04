class_name FrameGovernor
extends Node
## Phones only: if the game can't hold a smooth frame rate, lock it to a
## steady 30. A phone pushing for 60 and managing 35-45 heats up, throttles
## and ends a long district in single figures; at a fixed 30 it does half the
## work and stays there. Once set, the cap holds for the rest of the session.

const WINDOW := 4.0      ## seconds of real time per check
const THRESHOLD := 42.0  ## average fps below this switches the cap on
const CAP := 30

static var capped: bool = false

var _start_us: int = 0
var _frames: int = 0
var _skip: int = 30      ## loading hitches at the start of a level


static func wanted() -> bool:
	return OS.has_feature("mobile") and not Engine.is_editor_hint() \
		and DisplayServer.get_name() != "headless"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if capped:
		Engine.max_fps = CAP
		set_process(false)


func _process(_delta: float) -> void:
	if _skip > 0:
		_skip -= 1
		_start_us = Time.get_ticks_usec()
		return
	if get_tree().paused:
		_start_us = Time.get_ticks_usec()
		_frames = 0
		return
	_frames += 1
	var secs := float(Time.get_ticks_usec() - _start_us) / 1000000.0
	if secs < WINDOW:
		return
	if float(_frames) / secs < THRESHOLD:
		capped = true
		Engine.max_fps = CAP
		set_process(false)
	_start_us = Time.get_ticks_usec()
	_frames = 0
