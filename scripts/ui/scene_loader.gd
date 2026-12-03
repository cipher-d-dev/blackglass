class_name SceneLoader
extends CanvasLayer
## Loading screen between scenes. `SceneLoader.go(tree, path)` fades to
## black, loads the scene on a thread and shows, for a district: its number,
## name and place, Kael running (his real sprint clip) along a progress
## line, and a tip. Other scenes get the bar and Kael only. It lives on the
## root, so it survives the change, then fades out over the new scene.

const FONT_BOLD := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")
const CYAN := Color(0.45, 0.92, 1.0)
## Shortest time the card stays up, so it reads instead of flashing.
const MIN_TIME := 1.1
const TIPS := [
	"SLIDE UNDER HIGH SCAN GATES. JUMP THE LOW ONES.",
	"PULSE STUNS A DRONE. HIT A STUNNED DRONE AGAIN TO DROP IT.",
	"MECHATRON SHOCKWAVES RUN ALONG THE ROOF: JUMP THEM.",
	"A TRICK CARD SHOWS THE GESTURE. HIT IT IN THE ZONE FOR SPEED.",
	"DATA SHARDS AND TIME DECIDE YOUR RANK.",
	"A RED RETICLE MEANS INCOMING FIRE: JUMP, OR CHANGE YOUR PACE.",
	"WALL-RUN UP A WALL, THEN JUMP ACROSS TO THE NEXT ONE.",
	"IN A VEHICLE: JUMP TO HOP, SLIDE TO BOOST.",
]

static var _busy: bool = false

var path: String = ""
var _info: Dictionary = {}
var _bg: ColorRect
var _card: Control
var _model: SilhouetteModel
var _progress: float = 0.0
var _shown: float = 0.0
var _time: float = 0.0
var _tip: String = ""
var _art: Texture2D


## Load `path` behind the loading screen and switch to it.
static func go(tree: SceneTree, scene_path: String) -> void:
	if _busy:
		return
	_busy = true
	var l := SceneLoader.new()
	l.path = scene_path
	tree.root.add_child(l)


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	for lv in Progress.LEVELS:
		if lv.scene == path:
			_info = lv
	_tip = TIPS[randi() % TIPS.size()]
	if not _info.is_empty():
		var art := "res://assets/ui/levels/%s.png" % _info.id
		if ResourceLoader.exists(art):
			_art = load(art) as Texture2D
	_bg = ColorRect.new()
	_bg.color = Color(0.012, 0.016, 0.026, 0.0)
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg)
	_card = Control.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	_card.draw.connect(_draw_card)
	add_child(_card)
	_model = SilhouetteModel.new()
	_model.start_clip = "sprint"
	_model.rim_color = Color(CYAN, 1.0)
	_card.add_child(_model)
	_run()


func _run() -> void:
	var tw := create_tween()
	tw.tween_property(_bg, "color:a", 1.0, 0.3)
	tw.tween_property(_card, "modulate:a", 1.0, 0.25)
	await tw.finished
	get_tree().paused = false
	if ResourceLoader.load_threaded_request(path) != OK:
		push_error("SceneLoader: cannot load %s" % path)
		_busy = false
		queue_free()
		return
	var prog := []
	var scene: PackedScene
	while true:
		var st := ResourceLoader.load_threaded_get_status(path, prog)
		if not prog.is_empty():
			_progress = maxf(_progress, float(prog[0]))
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			scene = ResourceLoader.load_threaded_get(path) as PackedScene
			break
		if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_error("SceneLoader: failed to load %s" % path)
			break
		await get_tree().process_frame
	_progress = 1.0
	while _shown < MIN_TIME:
		await get_tree().process_frame
	if scene != null:
		get_tree().change_scene_to_packed(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	var out := create_tween()
	out.tween_property(_card, "modulate:a", 0.0, 0.2)
	out.tween_property(_bg, "color:a", 0.0, 0.35)
	await out.finished
	_busy = false
	queue_free()


func _process(delta: float) -> void:
	_time += delta
	if _card.modulate.a > 0.99:
		_shown += delta
	_card.queue_redraw()
	# Kael runs along the progress line.
	var vs := _card.get_viewport_rect().size
	var x0 := vs.x * 0.12
	var x1 := vs.x * 0.88
	var shown_p := minf(_progress, _shown / MIN_TIME)
	_model.position = Vector2(lerpf(x0, x1, shown_p), vs.y * 0.72)
	_model.scale = Vector2.ONE * 0.9


func _draw_card() -> void:
	var vs := _card.get_viewport_rect().size
	# The district itself, dimmed, drifting slowly; darker toward the text.
	if _art != null:
		var drift := Vector2(-20.0 * minf(_time / 4.0, 1.0), 0)
		_card.draw_texture_rect(_art, Rect2(drift, vs + Vector2(20, 0)), false, Color(1, 1, 1, 0.32))
		var steps := 16
		for i in steps:
			var a := float(i) / steps
			_card.draw_rect(Rect2(vs.x * a * 0.7, 0, vs.x * 0.7 / steps + 1, vs.y), Color(0.012, 0.016, 0.026, 0.85 * (1.0 - a)))
		_card.draw_rect(Rect2(0, vs.y * 0.66, vs.x, vs.y * 0.34), Color(0.012, 0.016, 0.026, 0.75))
	var x0 := vs.x * 0.12
	var x1 := vs.x * 0.88
	var y := vs.y * 0.72
	var shown_p := minf(_progress, _shown / MIN_TIME)
	# Progress line: dim track, bright run behind Kael, tick marks.
	_card.draw_line(Vector2(x0, y), Vector2(x1, y), Color(1, 1, 1, 0.12), 2.0)
	_card.draw_line(Vector2(x0, y), Vector2(lerpf(x0, x1, shown_p), y), CYAN, 3.0)
	for i in 11:
		var tx := lerpf(x0, x1, float(i) / 10.0)
		_card.draw_line(Vector2(tx, y + 6), Vector2(tx, y + 12), Color(1, 1, 1, 0.2), 1.0)
	_card.draw_string(FONT_MED, Vector2(x1 - 120, y + 34), "%3d%%" % int(shown_p * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, 120, 18, Color(1, 1, 1, 0.5))
	if not _info.is_empty():
		var accent := CYAN
		_card.draw_string(FONT_MED, Vector2(x0, vs.y * 0.26), "DISTRICT", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(accent, 0.8))
		_card.draw_string(FONT_BOLD, Vector2(x0 - 4, vs.y * 0.26 + 86), str(_info.num), HORIZONTAL_ALIGNMENT_LEFT, -1, 92, Color(1, 1, 1, 0.95))
		_card.draw_string(FONT_BOLD, Vector2(x0 + 140, vs.y * 0.26 + 50), str(_info.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.95, 0.97, 1.0))
		_card.draw_string(FONT_MED, Vector2(x0 + 142, vs.y * 0.26 + 82), str(_info.place), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.55))
		_card.draw_rect(Rect2(x0 + 142, vs.y * 0.26 + 94, 60, 2), accent)
	else:
		_card.draw_string(FONT_BOLD, Vector2(x0, vs.y * 0.3), "HALCYON", HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(1, 1, 1, 0.9))
	# Tip under the line.
	_card.draw_string(FONT_MED, Vector2(x0, vs.y * 0.86), "TIP", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(CYAN, 0.8))
	_card.draw_string(FONT_MED, Vector2(x0 + 46, vs.y * 0.86), _tip, HORIZONTAL_ALIGNMENT_LEFT, x1 - x0 - 46, 16, Color(1, 1, 1, 0.7))
	# A blinking SENTINEL lamp, top right: they are still looking.
	if fmod(_time, 1.4) < 0.7:
		_card.draw_circle(Vector2(vs.x - 48, 44), 10.0, Color(1, 0.25, 0.15, 0.25))
		_card.draw_circle(Vector2(vs.x - 48, 44), 4.0, Color(1, 0.3, 0.2))
