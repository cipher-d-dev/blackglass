class_name GlideZone
extends Area2D
## Run off a high edge into this zone and the glider (or parachute) opens.
## Put it just past the edge of a tall roof: the "flight from a height"
## moments. A glass skill card floats over the launch edge.

@export_enum("glider", "parachute") var mode: int = 0
@export var size: Vector2 = Vector2(260, 600):
	set(v):
		size = v
		_sync()
## World x of the landing roof: past this he lets go and drops onto it, so
## a glide (with updrafts and climbs) never skips what comes after it.
## 0 = glide until touching down.
@export var land_x: float = 0.0
## Where the launch card floats, relative to the zone origin.
@export var card_offset: Vector2 = Vector2(-120, -150)

var _time: float = 0.0
var _used_at: float = -99.0
var _flyer: PlayerController


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	_sync()
	body_entered.connect(func(b: Node2D) -> void:
		var p := b as PlayerController
		if p != null and p.state != PlayerController.State.GLIDE and p.state != PlayerController.State.GROUND:
			p.start_glide(mode as PlayerController.Glide)
			_flyer = p
			_used_at = _time)


func _physics_process(_delta: float) -> void:
	if _flyer == null:
		return
	if _flyer.state != PlayerController.State.GLIDE:
		_flyer = null
	elif land_x != 0.0 and _flyer.global_position.x > land_x:
		_flyer.end_glide()
		_flyer = null


func _sync() -> void:
	var cs := get_node_or_null(^"Shape") as CollisionShape2D
	if cs == null:
		cs = CollisionShape2D.new()
		cs.name = "Shape"
		add_child(cs)
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = size * 0.5


func _process(delta: float) -> void:
	_time += delta
	if OnScreen.check(self, 300.0, size):
		queue_redraw()


func _draw() -> void:
	var near := 1.0 - clampf((_time - _used_at) / 0.6, 0.0, 1.0)
	SkillCard.draw_card(self, card_offset, SkillCard.GLIDER if mode == 0 else SkillCard.PARACHUTE, _time, near, false)
	# Wind streaks flowing off the edge.
	for i in 5:
		var t := fposmod(_time * 0.6 + float(i) * 0.2, 1.0)
		var y := 30.0 + float(i) * 26.0
		var x0 := t * size.x
		draw_line(Vector2(x0, y), Vector2(x0 + 50.0, y + 6.0), Color(0.55, 0.9, 1.0, 0.25 * sin(t * PI)), 2.0)
