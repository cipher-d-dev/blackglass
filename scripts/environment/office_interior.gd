@tool
class_name OfficeInterior
extends Node2D
## An open-plan office floor seen from the side, drawn behind the player
## between a floor slab and the ceiling: pale back wall with a window band
## onto the city, ceiling light strips, desks and chairs, partitions,
## plants, a printer and a water cooler, all in mid grey so the black play
## layer (Kael, gates, drones) stays the only true black. Origin = the
## room's bottom-left (the floor). Drawn once; decorative only.

@export var size: Vector2 = Vector2(900, 320):
	set(v): size = v; queue_redraw()
@export var seed_value: int = 5:
	set(v): seed_value = v; queue_redraw()
@export var wall: Color = Color(0.83, 0.85, 0.87)
@export var furniture: Color = Color(0.36, 0.39, 0.43)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var w := size.x
	var h := size.y
	var top := -h
	# Back wall and a window band onto the bright city.
	Draw2D.rect(self, Rect2(0, top, w, h), wall)
	var band_top := top + h * 0.16
	var band_h := h * 0.42
	Draw2D.rect(self, Rect2(0, band_top, w, band_h), Color(0.9, 0.94, 0.97))
	var bx := 0.0
	while bx < w:
		var bw := rng.randf_range(40, 110)
		var bh := band_h * rng.randf_range(0.3, 0.85)
		Draw2D.rect(self, Rect2(bx, band_top + band_h - bh, bw, bh), Color(0.74, 0.8, 0.86))
		bx += bw + rng.randf_range(4, 20)
	var mx := 0.0
	while mx <= w:
		Draw2D.rect(self, Rect2(mx, band_top, 4, band_h), Color(0.62, 0.66, 0.7))
		mx += 120.0
	Draw2D.rect(self, Rect2(0, band_top + band_h, w, 6), Color(0.62, 0.66, 0.7))
	# Ceiling: dark soffit, light strips with a soft spill.
	Draw2D.rect(self, Rect2(0, top, w, 14), Color(0.55, 0.58, 0.62))
	var lx := 30.0
	while lx < w - 80.0:
		Draw2D.rect(self, Rect2(lx, top + 14, 70, 4), Color(1, 1, 1, 0.95))
		Draw2D.colored_polygon(self, PackedVector2Array([Vector2(lx, top + 18), Vector2(lx + 70, top + 18),
			Vector2(lx + 110, top + 120), Vector2(lx - 40, top + 120)]), Color(1, 1, 1, 0.08))
		lx += 180.0
	# Skirting.
	Draw2D.rect(self, Rect2(0, -8, w, 8), Color(0.6, 0.63, 0.67))
	# Furniture along the floor.
	var f := furniture
	var x := rng.randf_range(20, 60)
	while x < w - 70.0:
		match rng.randi() % 7:
			0, 1, 2:
				# Desk, monitor (pale screen), chair.
				Draw2D.rect(self, Rect2(x, -46, 74, 5), f)
				Draw2D.rect(self, Rect2(x + 4, -41, 4, 41), f)
				Draw2D.rect(self, Rect2(x + 66, -41, 4, 41), f)
				Draw2D.rect(self, Rect2(x + 26, -76, 30, 22), f)
				Draw2D.rect(self, Rect2(x + 29, -73, 24, 16), Color(0.75, 0.88, 0.95))
				Draw2D.rect(self, Rect2(x + 38, -54, 6, 8), f)
				Draw2D.rect(self, Rect2(x + 80, -40, 20, 5), f)
				Draw2D.rect(self, Rect2(x + 96, -70, 5, 35), f)
				Draw2D.rect(self, Rect2(x + 88, -35, 3, 35), f)
				x += 120.0
			3:
				# Glass partition with a frame.
				Draw2D.rect(self, Rect2(x, -150, 80, 150), Color(0.7, 0.8, 0.86, 0.35))
				Draw2D.rect(self, Rect2(x, -150, 80, 4), f)
				Draw2D.rect(self, Rect2(x, -150, 4, 150), f)
				Draw2D.rect(self, Rect2(x + 76, -150, 4, 150), f)
				x += 100.0
			4:
				# Potted plant.
				Draw2D.rect(self, Rect2(x + 6, -30, 24, 30), f)
				for k in 6:
					var a := -PI * 0.5 + (k - 2.5) * 0.35
					Draw2D.line(self, Vector2(x + 18, -30), Vector2(x + 18, -30) + Vector2(cos(a), sin(a)) * 46.0, f, 5.0)
				x += 60.0
			5:
				# Printer on a cabinet.
				Draw2D.rect(self, Rect2(x, -60, 50, 60), f)
				Draw2D.rect(self, Rect2(x - 4, -84, 58, 24), f)
				Draw2D.rect(self, Rect2(x + 6, -78, 30, 3), Color(0.55, 0.9, 0.6))
				x += 80.0
			_:
				# Water cooler.
				Draw2D.rect(self, Rect2(x + 4, -70, 28, 70), f)
				Draw2D.rect(self, Rect2(x + 8, -108, 20, 38), Color(0.65, 0.8, 0.92, 0.8))
				x += 56.0
		x += rng.randf_range(10, 50)
