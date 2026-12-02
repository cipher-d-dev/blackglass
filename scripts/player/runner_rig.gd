@tool
class_name RunnerRig
extends Node2D
## The courier's body, drawn as a jointed silhouette (cutout-style rig).
## A pose is a set of absolute limb angles; Phase 2 blends between poses and
## layers procedural motion (run cycle, lean, landing squash) on top.
##
## Angle convention (degrees): 0 = pointing straight down, +90 = pointing
## forward (toward facing direction), 180 = straight up, negative = behind.
## The torso angle is the forward lean from vertical.
## Origin is the hip joint. Facing right; flip with scale.x = -1.

const POSES: Dictionary = {
	"idle": {
		"torso": 4.0, "head": 0.0,
		"thigh_near": 4.0, "shin_near": -2.0, "thigh_far": -6.0, "shin_far": -8.0,
		"arm_near": -8.0, "fore_near": 18.0, "arm_far": 10.0, "fore_far": 30.0,
	},
	"run": {
		"torso": 18.0, "head": -6.0,
		"thigh_near": 62.0, "shin_near": -8.0, "thigh_far": -32.0, "shin_far": -100.0,
		"arm_near": -52.0, "fore_near": 30.0, "arm_far": 58.0, "fore_far": 150.0,
	},
	"leap": {
		"torso": 30.0, "head": -18.0,
		"thigh_near": 78.0, "shin_near": 62.0, "thigh_far": -48.0, "shin_far": -22.0,
		"arm_near": 128.0, "fore_near": 112.0, "arm_far": -62.0, "fore_far": -34.0,
	},
	"slide": {
		"torso": -58.0, "head": -40.0,
		"thigh_near": 82.0, "shin_near": 92.0, "thigh_far": 64.0, "shin_far": -10.0,
		"arm_near": -40.0, "fore_near": -80.0, "arm_far": 120.0, "fore_far": 100.0,
	},
	"wall_run": {
		"torso": 12.0, "head": 4.0,
		"thigh_near": 110.0, "shin_near": 20.0, "thigh_far": -10.0, "shin_far": -70.0,
		"arm_near": -30.0, "fore_near": 50.0, "arm_far": 70.0, "fore_far": 130.0,
	},
	"jump": {
		"torso": 8.0, "head": -10.0,
		"thigh_near": 72.0, "shin_near": -18.0, "thigh_far": -8.0, "shin_far": -44.0,
		"arm_near": 150.0, "fore_near": 168.0, "arm_far": -40.0, "fore_far": -12.0,
	},
	"fall": {
		"torso": 10.0, "head": -4.0,
		"thigh_near": 42.0, "shin_near": -6.0, "thigh_far": -18.0, "shin_far": -58.0,
		"arm_near": 130.0, "fore_near": 155.0, "arm_far": -115.0, "fore_far": -140.0,
	},
	"wall_slide": {
		"torso": -12.0, "head": -14.0,
		"thigh_near": 62.0, "shin_near": 14.0, "thigh_far": 18.0, "shin_far": -18.0,
		"arm_near": 150.0, "fore_near": 120.0, "arm_far": -30.0, "fore_far": 10.0,
	},
	"hang": {
		"torso": -4.0, "head": -8.0,
		"thigh_near": 14.0, "shin_near": -2.0, "thigh_far": -6.0, "shin_far": -14.0,
		"arm_near": 172.0, "fore_near": 176.0, "arm_far": 166.0, "fore_far": 174.0,
	},
	"climb": {
		"torso": 42.0, "head": -20.0,
		"thigh_near": 105.0, "shin_near": 18.0, "thigh_far": 12.0, "shin_far": -36.0,
		"arm_near": 96.0, "fore_near": 8.0, "arm_far": 84.0, "fore_far": -4.0,
	},
	"vault": {
		"torso": 46.0, "head": -26.0,
		"thigh_near": 102.0, "shin_near": 62.0, "thigh_far": 84.0, "shin_far": 34.0,
		"arm_near": 18.0, "fore_near": 8.0, "arm_far": -64.0, "fore_far": -40.0,
	},
	"tuck": {
		"torso": 70.0, "head": 20.0,
		"thigh_near": 150.0, "shin_near": 20.0, "thigh_far": 140.0, "shin_far": 12.0,
		"arm_near": 120.0, "fore_near": 40.0, "arm_far": 110.0, "fore_far": 30.0,
	},
	"slumped": {
		"torso": -38.0, "head": 25.0,
		"thigh_near": 88.0, "shin_near": 20.0, "thigh_far": 80.0, "shin_far": 0.0,
		"arm_near": 30.0, "fore_near": 110.0, "arm_far": -20.0, "fore_far": 10.0,
	},
	"reach": {
		"torso": -30.0, "head": 10.0,
		"thigh_near": 88.0, "shin_near": 20.0, "thigh_far": 80.0, "shin_far": 0.0,
		"arm_near": 95.0, "fore_near": 100.0, "arm_far": -20.0, "fore_far": 10.0,
	},
	"kneel": {
		"torso": 14.0, "head": 6.0,
		"thigh_near": 92.0, "shin_near": 0.0, "thigh_far": 10.0, "shin_far": -88.0,
		"arm_near": 70.0, "fore_near": 85.0, "arm_far": 20.0, "fore_far": 50.0,
	},
	"look_up": {
		"torso": -8.0, "head": -40.0,
		"thigh_near": 10.0, "shin_near": 0.0, "thigh_far": -8.0, "shin_far": -10.0,
		"arm_near": 20.0, "fore_near": 60.0, "arm_far": -10.0, "fore_far": 20.0,
	},
	"cheer": {
		"torso": -4.0, "head": -18.0,
		"thigh_near": 6.0, "shin_near": 0.0, "thigh_far": -6.0, "shin_far": -6.0,
		"arm_near": 165.0, "fore_near": 175.0, "arm_far": 150.0, "fore_far": 165.0,
	},
	"brace": {
		"torso": -14.0, "head": 18.0,
		"thigh_near": 30.0, "shin_near": -10.0, "thigh_far": -20.0, "shin_far": -30.0,
		"arm_near": 120.0, "fore_near": 60.0, "arm_far": 110.0, "fore_far": 50.0,
	},
	"land": {
		"torso": 32.0, "head": -16.0,
		"thigh_near": 86.0, "shin_near": -8.0, "thigh_far": 58.0, "shin_far": -34.0,
		"arm_near": 40.0, "fore_near": 84.0, "arm_far": -34.0, "fore_far": 26.0,
	},
}

@export_enum("idle", "run", "leap", "slide", "wall_run", "jump", "fall", "wall_slide", "hang", "climb", "vault", "tuck", "land", "slumped", "reach", "kneel", "look_up") var pose_name: String = "leap":
	set(v): pose_name = v; _pose = POSES.get(v, POSES["idle"]).duplicate(); queue_redraw()

@export_group("Proportions")
@export var torso_len: float = 30.0
@export var head_radius: float = 7.2
@export var upper_arm_len: float = 16.0
@export var fore_arm_len: float = 15.0
@export var thigh_len: float = 22.0
@export var shin_len: float = 22.0

@export_group("Look")
@export var body_color: Color = Color(0.015, 0.017, 0.024)
## Far-side limbs are a touch lighter so overlapping limbs stay readable.
@export var far_color: Color = Color(0.1, 0.11, 0.14)
## Warm rim from the burning district behind.
@export var rim_warm: Color = Color(1.0, 0.5, 0.25, 0.85)
@export var rim_warm_offset: Vector2 = Vector2(1.8, -0.6)
## Cool rim from the city's tech lighting.
@export var rim_cool: Color = Color(0.45, 0.85, 1.0, 0.7)
@export var rim_cool_offset: Vector2 = Vector2(-1.4, -1.4)
## Signature pale scarf: the character's identity mark, readable at any speed.
@export var scarf_color: Color = Color(0.86, 0.92, 0.96)
@export var device_color: Color = Color(0.4, 0.9, 1.0)
@export var speed_lines: bool = false
@export_group("Outfit")
## Courier kit: scarf, sling bag, hood. Turn off to dress other characters.
@export var show_scarf: bool = true
@export var show_bag: bool = true
@export var show_hood: bool = true
@export var show_device: bool = true
## Optional long coat panel (e.g. the engineer's directorate coat).
@export var coat_color: Color = Color(0, 0, 0, 0)
## 0 = scarf hangs (standing still), 1 = streams behind at full speed.
@export_range(0.0, 1.0) var scarf_wind: float = 1.0
@export var animate: bool = true

## Current pose angles; Phase 2's animator writes into this.
var _pose: Dictionary = POSES["leap"].duplicate()
var _time: float = 0.0


func _process(delta: float) -> void:
	if animate:
		_time += delta
		queue_redraw()


func set_pose_angles(angles: Dictionary) -> void:
	_pose = angles
	queue_redraw()


func get_pose_angles() -> Dictionary:
	return _pose


## Lowest point of the feet in rig-local space (unscaled). The animator uses
## it to plant the feet on the ground whatever the pose.
func lowest_point() -> float:
	var j := _joints()
	var low := 0.0
	for k in ["ankle_near", "ankle_far", "toe_near", "toe_far", "knee_near", "knee_far"]:
		low = maxf(low, (j[k] as Vector2).y)
	return low + 3.0  # Shoe thickness.


static func _dir(deg: float) -> Vector2:
	var r := deg_to_rad(deg)
	return Vector2(sin(r), cos(r))


func _joints() -> Dictionary:
	var p := _pose
	var hip := Vector2.ZERO
	var torso_dir := Vector2(sin(deg_to_rad(p.torso)), -cos(deg_to_rad(p.torso)))
	var neck := hip + torso_dir * torso_len
	var shoulder := hip + torso_dir * (torso_len - 4.0)
	var head := neck + Vector2(sin(deg_to_rad(p.torso + p.head)), -cos(deg_to_rad(p.torso + p.head))) * (head_radius + 3.0)
	var j := {"hip": hip, "neck": neck, "shoulder": shoulder, "head": head, "torso_dir": torso_dir}
	for side in ["near", "far"]:
		var knee: Vector2 = hip + _dir(p["thigh_" + side]) * thigh_len
		var ankle: Vector2 = knee + _dir(p["shin_" + side]) * shin_len
		var toe: Vector2 = ankle + _dir(p["shin_" + side] + 90.0) * 9.0
		var elbow: Vector2 = shoulder + _dir(p["arm_" + side]) * upper_arm_len
		var hand: Vector2 = elbow + _dir(p["fore_" + side]) * fore_arm_len
		j["knee_" + side] = knee
		j["ankle_" + side] = ankle
		j["toe_" + side] = toe
		j["elbow_" + side] = elbow
		j["hand_" + side] = hand
	return j


func _draw() -> void:
	var j := _joints()
	if speed_lines:
		_draw_speed_lines()
	if show_scarf:
		_draw_scarf(j)
	# Far limbs sit behind the body and get no rim (they're in shadow).
	_draw_limbs(j, "far", Color(rim_cool, rim_cool.a * 0.45), rim_cool_offset)
	_draw_limbs(j, "far", far_color, Vector2.ZERO)
	# Rim passes: the near silhouette offset in rim colours, then the body on
	# top. The warm rim only traces the torso and head (fewer draw calls).
	_draw_torso_rim(j, rim_warm, rim_warm_offset)
	_draw_body(j, rim_cool, rim_cool_offset)
	_draw_body(j, body_color, Vector2.ZERO)
	if coat_color.a > 0.0:
		_draw_coat(j)
	if show_device:
		_draw_device(j)


func _draw_torso_rim(j: Dictionary, c: Color, o: Vector2) -> void:
	var td: Vector2 = j.torso_dir
	var side := Vector2(-td.y, td.x)
	var hip: Vector2 = j.hip + o
	var neck: Vector2 = j.neck + o
	draw_colored_polygon(PackedVector2Array([
		hip + side * 5.0, hip - side * 5.5,
		neck - td * 6.0 - side * 7.5, neck - side * 4.0,
		neck + side * 4.0, neck - td * 6.0 + side * 7.0]), c)
	draw_circle(j.head + o, head_radius, c)


func _draw_body(j: Dictionary, c: Color, o: Vector2) -> void:
	var td: Vector2 = j.torso_dir
	var side := Vector2(-td.y, td.x)  # Perpendicular to the torso.
	# Torso: wider at the chest than the waist.
	var hip: Vector2 = j.hip + o
	var neck: Vector2 = j.neck + o
	draw_colored_polygon(PackedVector2Array([
		hip + side * 5.0, hip - side * 5.5,
		neck - td * 6.0 - side * 7.5, neck - side * 4.0,
		neck + side * 4.0, neck - td * 6.0 + side * 7.0]), c)
	draw_circle(hip, 6.0, c)
	# Courier bag on the back, strap across the chest.
	var back := -side if td.x >= 0.0 else side
	if show_bag:
		var bag_c: Vector2 = hip + td * 15.0 + back * 7.5
		_capsule(bag_c - td * 7.0, bag_c + td * 6.0, 6.5, 5.5, c)
		draw_line(neck - td * 3.0 + back * 4.0, hip + td * 6.0 - back * 5.0, c, 2.0)
	# Head with a hood peaked toward the back.
	var head: Vector2 = j.head + o
	draw_circle(head, head_radius, c)
	if show_hood:
		draw_colored_polygon(PackedVector2Array([
			head + back * head_radius * 0.3 - td * head_radius * 0.9,
			head + back * (head_radius + 5.0) + td * 1.5,
			head + td * head_radius * 0.95 + back * 1.0,
			head - td * 2.0 - back * 2.0]), c)
	draw_line(neck, head, c, 7.0)
	_draw_limbs(j, "near", c, o)


func _draw_limbs(j: Dictionary, s: String, c: Color, o: Vector2) -> void:
	# Leg: thigh, shin, shoe.
	_capsule(j.hip + o, j["knee_" + s] + o, 5.6, 4.6, c)
	_capsule(j["knee_" + s] + o, j["ankle_" + s] + o, 4.6, 3.2, c)
	_capsule(j["ankle_" + s] + o, j["toe_" + s] + o, 3.6, 2.6, c)
	# Arm: upper arm, forearm, fist.
	_capsule(j.shoulder + o, j["elbow_" + s] + o, 4.0, 3.3, c)
	_capsule(j["elbow_" + s] + o, j["hand_" + s] + o, 3.3, 2.8, c)
	draw_circle(j["hand_" + s] + o, 3.4, c)


func _draw_scarf(j: Dictionary) -> void:
	# Trails behind the runner, rippling with speed.
	var pts := PackedVector2Array()
	var start: Vector2 = j.neck - j.torso_dir * 2.0
	var p := start
	var seg := 7.5
	for i in 9:
		pts.append(p)
		var t := float(i) / 8.0
		var wave := sin(_time * lerpf(3.0, 14.0, scarf_wind) - float(i) * 0.9) * (2.0 + t * 7.0) * lerpf(0.25, 1.0, scarf_wind)
		var step := Vector2(-seg, -1.6 + wave * 0.35).lerp(Vector2(-2.0 + wave * 0.2, seg * 0.85), 1.0 - scarf_wind)
		p += step
		p.y += wave * 0.25 * scarf_wind
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in pts.size():
		var t := float(i) / float(pts.size() - 1)
		var half := lerpf(3.2, 0.6, t)
		var tangent := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-tangent.y, tangent.x)
		left.append(pts[i] + n * half)
		right.append(pts[i] - n * half)
	right.reverse()
	var outline := left + right
	draw_colored_polygon(outline, scarf_color.darkened(0.25))
	# Lit top edge of the scarf.
	draw_polyline(left, scarf_color, 1.4)


func _draw_coat(j: Dictionary) -> void:
	# A long coat panel hanging from the shoulders past the hips.
	var td: Vector2 = j.torso_dir
	var side := Vector2(-td.y, td.x)
	var top: Vector2 = j.neck - td * 4.0
	var low: Vector2 = j.hip - td * 14.0
	draw_colored_polygon(PackedVector2Array([
		top + side * 6.0, top - side * 6.0, low - side * 9.0, low + side * 9.0]), coat_color)
	draw_line(top + side * 6.0, low + side * 9.0, Color(coat_color.lightened(0.25), 0.8), 1.2)


func _draw_device(j: Dictionary) -> void:
	# The engineer's device, strapped to the near forearm, glowing cyan.
	var e: Vector2 = j.elbow_near
	var h: Vector2 = j.hand_near
	var mid := e.lerp(h, 0.62)
	var pulse := 0.65 + 0.35 * sin(_time * 3.0)
	draw_circle(mid, 14.0, Color(device_color, 0.05 * pulse))
	draw_circle(mid, 7.0, Color(device_color, 0.14 * pulse))
	var d := (h - e).normalized()
	draw_line(mid - d * 3.0, mid + d * 3.0, Color(device_color, 0.95), 3.0)


func _draw_speed_lines() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 7:
		var y := rng.randf_range(-60.0, 30.0)
		var x := rng.randf_range(-150.0, -40.0) - fmod(_time * 600.0 + float(i) * 47.0, 60.0)
		var l := rng.randf_range(30.0, 80.0)
		draw_line(Vector2(x, y), Vector2(x + l, y), Color(0.7, 0.9, 1.0, rng.randf_range(0.06, 0.16)), 1.2)


func _capsule(a: Vector2, b: Vector2, ra: float, rb: float, c: Color) -> void:
	var d := b - a
	if d.length_squared() < 0.001:
		draw_circle(a, maxf(ra, rb), c)
		return
	var n := Vector2(-d.y, d.x).normalized()
	draw_colored_polygon(PackedVector2Array([a + n * ra, b + n * rb, b - n * rb, a - n * ra]), c)
	draw_circle(a, ra, c)
	draw_circle(b, rb, c)
