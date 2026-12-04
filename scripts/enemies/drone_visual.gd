@tool
class_name DroneVisual
extends Node2D
## SENTINEL security drone body + scanning spotlight. Purely visual: the
## SentinelDrone script drives the beam and state flags. Red is reserved for
## threats, so the eye and the beam are the most saturated red in any scene.

@export var body_color: Color = Color(0.03, 0.035, 0.045)
@export var rim_color: Color = Color(0.5, 0.6, 0.7, 0.6)
@export var eye_color: Color = Color(1.0, 0.18, 0.12)
## Beam direction in degrees (0 = straight down, positive = toward +x).
@export var beam_angle: float = 20.0
@export var beam_length: float = 380.0
@export var beam_spread: float = 14.0
@export var beam_alpha: float = 0.16
@export var beam_enabled: bool = true
## Decorative drones sway their beam on their own; driven drones don't.
@export var auto_sweep: bool = true
@export var animate: bool = true
## Larger body, for the chase hunter.
@export var heavy: bool = false

## 0 = searching, 1 = locked on (beam narrows and brightens).
var alert: float = 0.0
var stunned: bool = false
var disabled: bool = false
## Telegraph line to where a shot is about to go (local space), or zero.
var aim_line: Vector2 = Vector2.ZERO
var aim_strength: float = 0.0

var _time: float = 0.0


## Film drones: wander a little on their own (px), with banking from motion.
@export var drift: float = 0.0
@export var drift_seed: float = 0.0

var _last_pos: Vector2 = Vector2.ZERO
var _bank: float = 0.0
var _vel_x: float = 0.0


func _process(delta: float) -> void:
	if animate:
		_time += delta
		if drift > 0.0 and delta > 0.0:
			if _last_pos == Vector2.ZERO:
				_last_pos = global_position
			var vx := (global_position.x - _last_pos.x) / delta
			_last_pos = global_position
			_vel_x = lerpf(_vel_x, vx, 1.0 - exp(-4.0 * delta))
		if Engine.is_editor_hint() or OnScreen.check(self, 700.0):
			queue_redraw()


func _draw() -> void:
	var bob := Vector2(0, sin(_time * 2.4 + drift_seed) * 3.0) if not stunned else Vector2(sin(_time * 40.0) * 2.0, 0)
	if drift > 0.0:
		var t := _time + drift_seed * 7.0
		bob += Vector2(sin(t * 0.73) + 0.5 * sin(t * 1.91), cos(t * 0.61) + 0.4 * sin(t * 1.37)) * drift
	var size := 1.35 if heavy else 1.0
	var eye := Vector2(0, 6 * size) + bob

	# Searchlight: a volumetric cone (soft core, hard edges, a scan line
	# travelling down it, dust motes) ending in a ground spot with a reticle.
	if beam_enabled and not stunned and not disabled:
		var sweep := sin(_time * 0.9 + drift_seed) * 6.0 if auto_sweep else 0.0
		var a := deg_to_rad(beam_angle + sweep)
		var spread := deg_to_rad(lerpf(beam_spread, beam_spread * 0.45, alert))
		var alpha := lerpf(beam_alpha, beam_alpha * 2.2, alert)
		var dir := Vector2(sin(a), cos(a))
		var l := Vector2(sin(a - spread), cos(a - spread)) * beam_length
		var r := Vector2(sin(a + spread), cos(a + spread)) * beam_length
		var clear := Color(eye_color, 0.0)
		Draw2D.polygon(self, PackedVector2Array([eye, eye + l, eye + r]),
			PackedColorArray([Color(eye_color, alpha), clear, clear]))
		Draw2D.polygon(self, PackedVector2Array([eye, eye + l * 0.55, eye + r * 0.55]),
			PackedColorArray([Color(eye_color, alpha * 0.8), clear, clear]))
		var core := spread * 0.25
		Draw2D.polygon(self, PackedVector2Array([eye, eye + Vector2(sin(a - core), cos(a - core)) * beam_length * 0.8,
			eye + Vector2(sin(a + core), cos(a + core)) * beam_length * 0.8]),
			PackedColorArray([Color(1, 1, 1, alpha * 0.9), Color(eye_color, 0.0), Color(eye_color, 0.0)]))
		# Hard cone edges fade out with distance.
		Draw2D.polygon(self, PackedVector2Array([eye, eye + l * 0.9, eye + l * 0.9 + dir * 1.5]),
			PackedColorArray([Color(eye_color, alpha * 2.0), clear, clear]))
		Draw2D.line(self, eye, eye + l * 0.7, Color(eye_color, alpha * 1.6), 1.0)
		Draw2D.line(self, eye, eye + r * 0.7, Color(eye_color, alpha * 1.6), 1.0)
		# Scan line sliding down the cone.
		var sk := fposmod(_time * (0.7 + alert * 0.8) + drift_seed, 1.0)
		Draw2D.line(self, eye + l * sk, eye + r * sk, Color(eye_color, alpha * 2.2 * (1.0 - sk)), 1.5)
		# Dust motes caught in the light.
		for i in 7:
			var u := fposmod(float(i) * 0.37 + _time * 0.05 * float(1 + i % 3), 1.0)
			var v := sin(float(i) * 12.9 + _time * 0.4) * 0.8
			var mp := eye + (l * (0.5 - v * 0.5) + r * (0.5 + v * 0.5)) * u
			Draw2D.circle(self, mp, 1.1, Color(1, 1, 1, alpha * 1.8 * (1.0 - u)))
		# Ground spot + reticle where the light lands.
		var spot := eye + dir * beam_length * 0.92
		var sw := (r - l).length() * 0.46
		_ellipse(spot, Vector2(sw, sw * 0.22), Color(eye_color, alpha * 0.9))
		_ellipse(spot, Vector2(sw * 0.5, sw * 0.11), Color(1, 1, 1, alpha * 0.6))
		if alert > 0.05:
			var rr := sw * lerpf(0.9, 0.45, alert) * (1.0 + 0.06 * sin(_time * 9.0))
			var rc := Color(eye_color, 0.8 * alert)
			for q in 4:
				var qa := _time * 1.5 + float(q) * TAU / 4.0
				Draw2D.arc(self, spot, rr, qa, qa + 0.9, 8, rc, 1.5)
			Draw2D.line(self, spot - Vector2(rr * 1.3, 0), spot - Vector2(rr * 0.6, 0), rc, 1.0)
			Draw2D.line(self, spot + Vector2(rr * 0.6, 0), spot + Vector2(rr * 1.3, 0), rc, 1.0)

	# Shot telegraph: a charging laser sight with a white-hot core, a soft
	# glow, a target reticle closing in and a muzzle bloom at the eye.
	if aim_strength > 0.0 and not stunned:
		var k := aim_strength
		var tgt := eye + aim_line
		Draw2D.line(self, eye, tgt, Color(eye_color, 0.12 + 0.2 * k), 6.0 + 8.0 * k)
		Draw2D.line(self, eye, tgt, Color(eye_color, 0.35 + 0.55 * k), 1.0 + 2.0 * k)
		Draw2D.line(self, eye, tgt, Color(1, 0.9, 0.85, 0.5 * k * k), 1.0)
		var n := aim_line.normalized()
		var dash := fposmod(_time * 300.0, 24.0)
		var dl := aim_line.length()
		var x := dash
		while x < dl:
			Draw2D.circle(self, eye + n * x, 1.2 + k, Color(1, 0.85, 0.8, 0.5 * k))
			x += 24.0
		var rr2 := lerpf(26.0, 9.0, k)
		Draw2D.arc(self, tgt, rr2, 0, TAU, 24, Color(eye_color, 0.4 + 0.5 * k), 1.5)
		for q in 4:
			var cd := Vector2.from_angle(float(q) * PI * 0.5 + PI * 0.25)
			Draw2D.line(self, tgt + cd * rr2 * 1.2, tgt + cd * rr2 * 1.8, Color(eye_color, 0.8 * k), 2.0)
		Draw2D.circle(self, eye, 5.0 + 9.0 * k, Color(eye_color, 0.25 * k))
		Draw2D.circle(self, eye, 2.0 + 3.0 * k, Color(1, 0.95, 0.9, 0.7 * k))

	if drift > 0.0:
		_bank = clampf(_vel_x / 900.0, -0.35, 0.35)
		draw_set_transform(Vector2.ZERO, _bank, Vector2.ONE)
		_draw_body(bob.rotated(-_bank), size, eye.rotated(-_bank))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_draw_body(bob, size, eye)


func _ellipse(c: Vector2, rad: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var t := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(t) * rad.x, sin(t) * rad.y))
	Draw2D.colored_polygon(self, pts, col)


## Detailed SENTINEL hull, front-on: armoured pod with a lit top plate and
## panel seams, four arms (far pair darker), motor nacelles with spinning
## rotor discs, a gimbal turret holding the eye, antennas and nav lights.
func _draw_body(bob: Vector2, k: float, eye: Vector2) -> void:
	var dead := stunned or disabled
	var dark := body_color
	var mid := body_color.lightened(0.12)
	var lit := body_color.lightened(0.3)
	var rim := rim_color
	var spin_rate := 4.0 if dead else 46.0
	# Far arms and rotors (behind the hull).
	for sx in [-1.0, 1.0]:
		var hub := Vector2(sx * 25.0, -17.0) * k + bob
		Draw2D.line(self, Vector2(sx * 8.0, -8.0) * k + bob, hub, dark.darkened(0.3), 3.0 * k)
		_rotor(hub, 13.0 * k, spin_rate, sx * 1.3, 0.55)
		_nacelle(hub, k * 0.8, dark.darkened(0.2), mid.darkened(0.2))
	# Near arms: tapered struts with a lit top edge.
	for sx in [-1.0, 1.0]:
		var root := Vector2(sx * 14.0, -6.0) * k + bob
		var hub := Vector2(sx * 38.0, -12.0) * k + bob
		Draw2D.colored_polygon(self, PackedVector2Array([root + Vector2(0, -3.5) * k, hub + Vector2(0, -2.2) * k,
			hub + Vector2(0, 2.4) * k, root + Vector2(0, 3.5) * k]), dark)
		Draw2D.line(self, root + Vector2(0, -3.5) * k, hub + Vector2(0, -2.2) * k, Color(rim, rim.a * 0.8), 1.0)
	# Hull: belly, side skirts, armoured top plate with a gradient.
	var belly := _pts([[-21, -2], [-15, 9], [15, 9], [21, -2]], k, bob)
	Draw2D.colored_polygon(self, belly, dark.darkened(0.25))
	var hull := _pts([[-24, -4], [-17, -14], [-6, -17], [6, -17], [17, -14], [24, -4], [17, 2], [-17, 2]], k, bob)
	var top := lit if not dead else mid
	Draw2D.polygon(self, hull, PackedColorArray([mid, top, top, top, top, mid, dark, dark]))
	# Seams, a vent grille and a stripe.
	var seam := Color(0, 0, 0, 0.55)
	Draw2D.line(self, _pt(-17, -14, k, bob), _pt(-12, 1, k, bob), seam, 1.0)
	Draw2D.line(self, _pt(17, -14, k, bob), _pt(12, 1, k, bob), seam, 1.0)
	Draw2D.line(self, _pt(-10, -9, k, bob), _pt(10, -9, k, bob), seam, 1.0)
	for v in 4:
		var vx := -6.0 + float(v) * 4.0
		Draw2D.line(self, _pt(vx, -6.5, k, bob), _pt(vx, -2.5, k, bob), Color(0, 0, 0, 0.7), 1.2)
	Draw2D.line(self, _pt(-16, -1.5, k, bob), _pt(-11, -1.5, k, bob), Color(eye_color, 0.6), 1.2)
	Draw2D.line(self, _pt(11, -1.5, k, bob), _pt(16, -1.5, k, bob), Color(eye_color, 0.6), 1.2)
	# Rim light along the top edge.
	Draw2D.polyline(self, PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[4], hull[5]]), rim, 1.3)
	# Rivets.
	for r in [[-14, -11], [14, -11], [-19, -5], [19, -5]]:
		Draw2D.circle(self, _pt(r[0], r[1], k, bob), 0.9 * k, Color(lit, 0.9))
	# Antennas with a tip light.
	for a in [[-4, -17, -7, -27], [5, -17, 9, -24]]:
		Draw2D.line(self, _pt(a[0], a[1], k, bob), _pt(a[2], a[3], k, bob), mid, 1.0)
	if not dead and fmod(_time * 1.3, 1.0) < 0.12:
		Draw2D.circle(self, _pt(-7, -27, k, bob), 1.8 * k, Color(0.8, 1.0, 1.0, 0.9))
	# Near nacelles + rotors.
	for sx in [-1.0, 1.0]:
		var hub := Vector2(sx * 38.0, -12.0) * k + bob
		_nacelle(hub, k, dark, mid)
		_rotor(hub + Vector2(0, -4.0 * k), 17.0 * k, spin_rate, sx, 0.9)
		# Wingtip nav light (white/cyan: red is reserved for the eye).
		if not dead and fmod(_time * 1.1 + (0.5 if sx > 0 else 0.0), 1.0) < 0.15:
			Draw2D.circle(self, hub + Vector2(sx * 7.0, 1.0) * k, 3.5 * k, Color(0.7, 0.95, 1.0, 0.25))
			Draw2D.circle(self, hub + Vector2(sx * 7.0, 1.0) * k, 1.2 * k, Color(0.9, 1.0, 1.0))
	# Gimbal turret holding the eye.
	Draw2D.circle(self, eye, 9.0 * k, dark.darkened(0.3))
	Draw2D.arc(self, eye, 9.0 * k, PI * 1.1, PI * 1.9, 12, Color(rim, rim.a * 0.9), 1.2)
	Draw2D.circle(self, eye, 6.3 * k, Color(0.01, 0.01, 0.015))
	_draw_eye(eye, k)


func _draw_eye(eye: Vector2, k: float) -> void:
	if stunned or disabled:
		Draw2D.circle(self, eye, 3.2 * k, Color(0.25, 0.08, 0.06))
		if fmod(_time * 7.0, 1.0) < 0.35:
			var sp := Vector2(sin(_time * 31.0), cos(_time * 17.0)) * 14.0 * k
			Draw2D.line(self, eye + sp, eye + sp * 1.5 + Vector2(4, -3), Color(0.55, 0.9, 1.0, 0.9), 2.0)
			Draw2D.line(self, eye - sp * 0.6, eye - sp * 0.9 + Vector2(-3, 4), Color(0.55, 0.9, 1.0, 0.7), 1.5)
		return
	var flick := 0.85 + 0.15 * sin(_time * 9.0)
	var glow := 1.0 + alert * 0.6
	Draw2D.circle(self, eye, 16.0 * k * glow, Color(eye_color, 0.08 * flick))
	Draw2D.circle(self, eye, 8.0 * k, Color(eye_color, 0.22 * flick * glow))
	# Lens: iris ring, aperture segments, hot pupil, a glint.
	Draw2D.arc(self, eye, 4.8 * k, 0.0, TAU, 20, Color(eye_color, 0.75), 1.4 * k)
	for b in 6:
		var a := float(b) * TAU / 6.0 + _time * 0.4
		Draw2D.line(self, eye + Vector2.from_angle(a) * 2.6 * k, eye + Vector2.from_angle(a + 0.5) * 4.6 * k, Color(0, 0, 0, 0.6), 1.0)
	Draw2D.circle(self, eye, 2.6 * k, Color(1.0, 0.8, 0.75, flick))
	Draw2D.circle(self, eye + Vector2(-1.6, -1.8) * k, 0.9 * k, Color(1, 1, 1, 0.85))


func _nacelle(hub: Vector2, k: float, dark: Color, mid: Color) -> void:
	var r := Rect2(hub - Vector2(5.5, 4.0) * k, Vector2(11.0, 8.0) * k)
	Draw2D.polygon(self, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([mid, mid, dark, dark]))
	Draw2D.line(self, r.position, Vector2(r.end.x, r.position.y), Color(rim_color, rim_color.a * 0.7), 1.0)
	Draw2D.rect(self, Rect2(hub + Vector2(-2.0, 4.0) * k, Vector2(4.0, 1.2) * k), Color(0.45, 0.85, 1.0, 0.18))  # Thruster glow.


## Spinning rotor seen edge-on: a faint blur disc plus two moving blade glints.
func _rotor(hub: Vector2, radius: float, rate: float, phase: float, alpha: float) -> void:
	var c := Color(rim_color, 0.09 * alpha)
	var disc := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		disc.append(hub + Vector2(cos(a) * radius, sin(a) * radius * 0.16))
	Draw2D.colored_polygon(self, disc, c)
	for b in 2:
		var x := sin(_time * rate + phase + float(b) * PI) * radius
		Draw2D.line(self, hub + Vector2(x * 0.15, 0), hub + Vector2(x, 0), Color(rim_color, 0.35 * alpha), 1.4)
	Draw2D.line(self, hub + Vector2(0, -1.5), hub + Vector2(0, 1.5), body_color.lightened(0.2), 2.0)


func _pt(x: float, y: float, k: float, bob: Vector2) -> Vector2:
	return Vector2(x, y) * k + bob


func _pts(arr: Array, k: float, bob: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		out.append(Vector2(float(p[0]), float(p[1])) * k + bob)
	return out
