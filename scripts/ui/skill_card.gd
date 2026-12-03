@tool
class_name SkillCard
extends RefCounted
## Glossy glass card floating over a skill spot: a still of the move
## (pre-rendered from Kael's mocap, tools/ui/render_skill_cards.gd), its
## name and the gesture, all inside one rounded glass panel, projected from
## a small pad at the take-off point like a hologram.

const SPEED_VAULT := "speed_vault"
const WALL_FLIP := "wall_flip"
const DIVE_ROLL := "dive_roll"
const BAR_SWING := "bar_swing"
const RAIL_GRIND := "rail_grind"
const GLIDER := "glider"
const PARACHUTE := "parachute"

const SIZE := Vector2(196, 132)
const CYAN := Color(0.5, 0.92, 1.0)
const NAMES := {
	"speed_vault": "SPEED VAULT", "wall_flip": "WALL FLIP", "dive_roll": "DIVE ROLL",
	"bar_swing": "BAR SWING", "rail_grind": "RAIL GRIND", "glider": "GLIDER", "parachute": "PARACHUTE",
}
## Gesture per skill: 1 = swipe up / jump, -1 = swipe down / slide, 0 = automatic.
const GESTURE := {
	"speed_vault": 1, "wall_flip": 1, "dive_roll": -1, "bar_swing": -1, "rail_grind": -1, "glider": 0, "parachute": 0,
}
const FONT := preload("res://assets/fonts/chakra_petch/ChakraPetch-Bold.ttf")
const FONT_MED := preload("res://assets/fonts/chakra_petch/ChakraPetch-Medium.ttf")

static var _tex: Dictionary = {}
static var _box: StyleBoxFlat


static func texture(kind: String) -> Texture2D:
	if not _tex.has(kind):
		var path := "res://assets/ui/skills/%s.png" % kind
		_tex[kind] = load(path) if ResourceLoader.exists(path) else null
	return _tex[kind]


## Draw a card centred on `center` (local to `ci`). `hot` 0..1 = the player
## is in the window (brighter, slightly larger); `alpha` fades it out once
## passed; `ground` = where the projection beam lands (local).
## `lock` 1 = locked (see-through card, padlock, price), easing to 0 as it
## unlocks (the shackle lifts and the padlock fades). `price` < 0 hides it.
static func draw_card(ci: CanvasItem, center: Vector2, kind: String, time: float, hot: float, mandatory: bool,
		alpha: float = 1.0, ground: Vector2 = Vector2(NAN, NAN), lock: float = 0.0, price: int = -1) -> void:
	if alpha <= 0.01:
		return
	var lock_alpha := alpha
	alpha *= 1.0 - 0.55 * clampf(lock, 0.0, 1.0)
	var bob := sin(time * 1.7) * 3.0
	var scale := 1.0 + 0.06 * hot
	var c := center + Vector2(0, bob)
	var accent := Color(1.0, 0.78, 0.45) if mandatory else CYAN
	# Projection beam down to a pad on the ground.
	if not is_nan(ground.x):
		var top := c + Vector2(0, SIZE.y * 0.5 * scale)
		ci.draw_colored_polygon(PackedVector2Array([top + Vector2(-30, 0), top + Vector2(30, 0), ground + Vector2(10, 0), ground + Vector2(-10, 0)]),
			Color(accent, 0.07 * alpha * (0.6 + 0.4 * hot)))
		var pulse := 0.5 + 0.5 * sin(time * (7.0 if hot > 0.5 else 3.0))
		_ellipse(ci, ground, Vector2(22, 5), Color(accent, (0.25 + 0.25 * pulse) * alpha))
		_ellipse(ci, ground, Vector2(9, 2.2), Color(1, 1, 1, 0.7 * alpha))
	ci.draw_set_transform(c, 0.0, Vector2.ONE * scale)
	var r := Rect2(-SIZE * 0.5, SIZE)
	# Soft outer glow, then the glass body.
	for i in 3:
		var g := r.grow(4.0 + i * 4.0)
		_panel(ci, g, Color(accent, (0.05 - i * 0.015) * alpha * (0.5 + hot)), Color(0, 0, 0, 0), 0)
	_panel(ci, r, Color(0.03, 0.07, 0.1, 0.72 * alpha), Color(accent, (0.55 + 0.4 * hot) * alpha), 2)
	# Glass gloss: a lighter top half and a diagonal sheen that sweeps
	# across when the player is near.
	var inner := r.grow(-3)
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.42)), Color(0.7, 0.95, 1.0, 0.07 * alpha))
	var sx := fposmod(time * 0.6, 2.2) - 0.6
	var x0 := inner.position.x + inner.size.x * sx
	var sheen := PackedVector2Array([Vector2(x0, inner.position.y), Vector2(x0 + 26, inner.position.y),
		Vector2(x0 - 14, inner.end.y), Vector2(x0 - 40, inner.end.y)])
	var clipped := Geometry2D.intersect_polygons(sheen, PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]))
	for poly in clipped:
		ci.draw_colored_polygon(poly, Color(1, 1, 1, (0.04 + 0.08 * hot) * alpha))
	# The move still.
	var img := Rect2(inner.position + Vector2(4, 4), Vector2(inner.size.x - 8, 90))
	ci.draw_rect(img, Color(0.0, 0.02, 0.04, 0.45 * alpha))
	var tex := texture(kind)
	if tex != null:
		var ar := float(tex.get_width()) / float(tex.get_height())
		var w := minf(img.size.x, img.size.y * ar)
		var dst := Rect2(img.get_center() - Vector2(w, w / ar) * 0.5, Vector2(w, w / ar))
		ci.draw_texture_rect(tex, dst, false, Color(0.78, 0.96, 1.0, 0.95 * alpha))
	# Scan line drifting down the still.
	var sy := img.position.y + fposmod(time * 30.0, img.size.y)
	ci.draw_line(Vector2(img.position.x, sy), Vector2(img.end.x, sy), Color(accent, 0.12 * alpha), 1.0)
	ci.draw_rect(img, Color(accent, 0.25 * alpha), false, 1.0)
	# Name and gesture.
	var base := img.end.y + 22.0
	ci.draw_string(FONT, Vector2(img.position.x + 2, base), NAMES.get(kind, kind.to_upper()), HORIZONTAL_ALIGNMENT_LEFT, img.size.x - 34, 17, Color(0.95, 0.99, 1.0, alpha))
	var gc := Vector2(img.end.x - 12, base - 6)
	var gdir: int = GESTURE.get(kind, 0)
	ci.draw_arc(gc, 11, 0, TAU, 24, Color(accent, 0.85 * alpha), 1.5, true)
	if gdir == 0:
		ci.draw_string(FONT_MED, gc + Vector2(-9, 4), "AUTO", HORIZONTAL_ALIGNMENT_CENTER, 18, 7, Color(accent, alpha))
	else:
		var d := -float(gdir)
		ci.draw_polyline(PackedVector2Array([gc + Vector2(-5, -d * 2.5), gc + Vector2(0, d * 3.5), gc + Vector2(5, -d * 2.5)]), Color(1, 1, 1, alpha), 2.0, true)
	if mandatory:
		ci.draw_string(FONT_MED, Vector2(r.position.x + 8, r.position.y - 6), "REQUIRED", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(accent, 0.9 * alpha))
	if lock > 0.01:
		# Padlock over the still: the shackle lifts open as `lock` falls.
		var open := 1.0 - lock
		var la := lock_alpha * clampf(lock * 1.6, 0.0, 1.0)
		draw_padlock(ci, img.get_center() + Vector2(0, 6), 1.0 + 0.25 * open, open, Color(1, 1, 1, la))
		if price >= 0 and lock > 0.99:
			var tag := Rect2(r.position.x + 8, r.end.y + 6, r.size.x - 16, 22)
			_panel(ci, tag, Color(0.02, 0.03, 0.05, 0.85 * lock_alpha), Color(accent, 0.6 * lock_alpha), 1)
			if price == 0 or mandatory:
				ci.draw_string(FONT_MED, tag.position + Vector2(0, 16), "TRY IT TO UNLOCK", HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 11, Color(1, 1, 1, 0.9 * lock_alpha))
			else:
				draw_diamond(ci, tag.position + Vector2(tag.size.x * 0.5 - 22, 11), 6.0, Color(CYAN, lock_alpha))
				ci.draw_string(FONT, tag.position + Vector2(tag.size.x * 0.5 - 12, 17), str(price), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, lock_alpha))
	ci.draw_set_transform(Vector2.ZERO)


## A padlock icon: body plus a shackle that lifts and swings as `open` -> 1.
static func draw_padlock(ci: CanvasItem, c: Vector2, size: float, open: float, col: Color) -> void:
	var bw := 26.0 * size
	var bh := 20.0 * size
	var body := Rect2(c - Vector2(bw * 0.5, 0), Vector2(bw, bh))
	var lift := 9.0 * size * open
	var sc := c + Vector2(4.0 * size * open, -lift)
	var sr := 8.0 * size
	ci.draw_arc(sc, sr, PI, TAU, 16, col, 3.5 * size, true)
	ci.draw_line(sc + Vector2(-sr, 0), sc + Vector2(-sr, lift + 2.0 * size * (1.0 - open)), col, 3.5 * size)
	ci.draw_line(sc + Vector2(sr, 0), sc + Vector2(sr, 2.0 * size), col, 3.5 * size)
	ci.draw_rect(body, col)
	ci.draw_circle(c + Vector2(0, bh * 0.42), 3.0 * size, Color(0, 0, 0, col.a * 0.8))
	ci.draw_rect(Rect2(c + Vector2(-1.2 * size, bh * 0.42), Vector2(2.4 * size, 6.0 * size)), Color(0, 0, 0, col.a * 0.8))


## The DATA currency mark: a cut glass diamond.
static func draw_diamond(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r * 1.3), c + Vector2(r, 0), c + Vector2(0, r * 1.3), c + Vector2(-r, 0)])
	ci.draw_colored_polygon(pts, Color(col, col.a * 0.35))
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), col, 1.5, true)
	ci.draw_line(pts[0], pts[2], Color(1, 1, 1, col.a * 0.5), 1.0)


static func _panel(ci: CanvasItem, r: Rect2, bg: Color, border: Color, width: int) -> void:
	if _box == null:
		_box = StyleBoxFlat.new()
		_box.set_corner_radius_all(10)
		_box.anti_aliasing = true
	_box.bg_color = bg
	_box.border_color = border
	_box.set_border_width_all(width)
	_box.draw(ci.get_canvas_item(), r)


static func _ellipse(ci: CanvasItem, c: Vector2, rad: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))
	ci.draw_colored_polygon(pts, col)
