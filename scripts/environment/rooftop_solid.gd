@tool
class_name RooftopSolid
extends StaticBody2D

const WORLD_LAYER := 1
const PLATFORM_LAYER := 64
## A solid building block for levels: collision + RooftopBlock visuals kept
## in sync from one `size`. Origin is the top-left corner of the roof.
## Set `wall_run` to make its side faces wall-runnable (adds the group and
## the cyan chevron panel players learn to look for).

@export var size: Vector2 = Vector2(400, 300):
	set(v): size = v; _sync()
@export var wall_run: bool = false:
	set(v): wall_run = v; _sync()
## Which face shows the wall-run marker (both faces are runnable).
@export var wall_run_left: bool = true:
	set(v): wall_run_left = v; _sync()
@export var seed_value: int = 1:
	set(v): seed_value = v; _sync()
@export var props: bool = true:
	set(v): props = v; _sync()
@export var railing: bool = false:
	set(v): railing = v; _sync()
@export var festival_banner: bool = false:
	set(v): festival_banner = v; _sync()
@export var warning_light: bool = false:
	set(v): warning_light = v; _sync()
## Draw as a steel girder instead of a building.
@export var girder: bool = false:
	set(v): girder = v; _sync()
## Draw as a slab of light (The Grid) instead of a building.
@export var data: bool = false:
	set(v): data = v; _sync()
## Draw as a scanned memory slab (The Archive).
@export var archive: bool = false:
	set(v): archive = v; _sync()
## Silhouette shape: plain building, rail car (Level 2 trains) or a
## shipping container.
@export_enum("building", "railcar", "container") var kind: int = 0:
	set(v): kind = v; _sync()
## The Undercity: grass, trees and vines instead of roof gear.
@export var overgrown: bool = false:
	set(v): overgrown = v; _sync()
@export var moss_color: Color = Color(0.1, 0.24, 0.2):
	set(v): moss_color = v; _sync()
## Jump up through from below, land on top (girders, rails, awnings).
@export var one_way: bool = false:
	set(v): one_way = v; _sync()


func _ready() -> void:
	_sync()


func _sync() -> void:
	if not is_inside_tree():
		return
	var col := get_node_or_null(^"Collision") as CollisionShape2D
	var vis := get_node_or_null(^"Visual") as RooftopBlock
	if col != null:
		var shape := col.shape as RectangleShape2D
		if shape == null:
			shape = RectangleShape2D.new()
			col.shape = shape
		shape.size = size
		col.position = size * 0.5
		col.one_way_collision = one_way
		col.one_way_collision_margin = 8.0
	# Jump-through platforms live on their own layer: the player collides with
	# them, but wall / ledge / headroom sensors (world layer only) ignore them.
	collision_layer = PLATFORM_LAYER if one_way else WORLD_LAYER
	if vis != null:
		vis.size = size
		vis.seed_value = seed_value
		vis.props = props
		vis.railing = railing
		vis.festival_banner = festival_banner
		vis.warning_light = warning_light
		vis.wall_run_panel = wall_run
		vis.wall_run_left = wall_run_left
		vis.style = 3 if archive else (2 if data else (1 if girder else 0))
		vis.kind = kind
		vis.overgrown = overgrown
		vis.moss_color = moss_color
	if not Engine.is_editor_hint():
		if wall_run:
			add_to_group(PlayerController.WALL_RUN_GROUP)
		elif is_in_group(PlayerController.WALL_RUN_GROUP):
			remove_from_group(PlayerController.WALL_RUN_GROUP)
