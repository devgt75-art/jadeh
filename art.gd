extends RefCounted

static var _box := StyleBoxFlat.new()

static func rounded(c: CanvasItem, r: Rect2, color: Color, radius: int) -> void:
	_box.bg_color = color
	_box.set_corner_radius_all(radius)
	c.draw_style_box(_box, r)

static func poly(c: CanvasItem, points: Array, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array(points), color)

# 0 = سواری، 1 = کامیون، 2 = اتوبوس
static func size_of(kind: int) -> Vector2:
	if kind == 1:
		return Vector2(100, 250)
	if kind == 2:
		return Vector2(100, 270)
	return Vector2(90, 160)

static func car(c: CanvasItem, p: Vector2, color: Color, kind: int, lights := false) -> void:
	var s := size_of(kind)
	var o := p - s / 2
	var glass := Color("16283d")
	if lights:
		for x: float in [18.0, s.x - 18.0]:
			c.draw_polygon(
				PackedVector2Array([o + Vector2(x - 8, 6), o + Vector2(x + 8, 6), o + Vector2(x + 40, -170), o + Vector2(x - 40, -170)]),
				PackedColorArray([Color(1, 0.95, 0.6, 0.35), Color(1, 0.95, 0.6, 0.35), Color(1, 0.95, 0.6, 0), Color(1, 0.95, 0.6, 0)]))
	rounded(c, Rect2(o + Vector2(10, 14), s), Color(0, 0, 0, 0.3), 26)
	for y: float in [22.0, s.y - 56.0]:
		for x: float in [-7.0, s.x - 11.0]:
			rounded(c, Rect2(o + Vector2(x, y), Vector2(18, 36)), Color("0d0d0d"), 6)

	if kind == 1:
		rounded(c, Rect2(o, Vector2(s.x, 70)), color, 18)
		rounded(c, Rect2(o + Vector2(12, 14), Vector2(s.x - 24, 28)), glass, 8)
		rounded(c, Rect2(o + Vector2(0, 76), Vector2(s.x, s.y - 76)), Color("c9ced6"), 8)
		for i in 7:
			c.draw_line(o + Vector2(6, 94 + i * 22), o + Vector2(s.x - 6, 94 + i * 22), Color("8f96a3"), 4)
	elif kind == 2:
		rounded(c, Rect2(o, s), color, 22)
		rounded(c, Rect2(o + Vector2(10, 10), Vector2(s.x - 20, 34)), glass, 10)
		rounded(c, Rect2(o + Vector2(18, 58), Vector2(s.x - 36, s.y - 88)), color.lightened(0.25), 14)
		for i in 6:
			for x: float in [4.0, s.x - 14.0]:
				rounded(c, Rect2(o + Vector2(x, 56 + i * 31), Vector2(10, 23)), glass, 3)
		for y: float in [90.0, 170.0]:
			rounded(c, Rect2(o + Vector2(30, y), Vector2(40, 36)), Color("d8dde3"), 8)
	else:
		rounded(c, Rect2(o, s), color.darkened(0.3), 28)
		rounded(c, Rect2(o + Vector2(5, 3), s - Vector2(10, 8)), color, 25)
		for x: float in [32.0, 52.0]:
			rounded(c, Rect2(o + Vector2(x, 6), Vector2(6, 32)), Color(1, 1, 1, 0.35), 3)
		poly(c, [o + Vector2(12, 50), o + Vector2(24, 40), o + Vector2(66, 40), o + Vector2(78, 50), o + Vector2(70, 72), o + Vector2(20, 72)], glass)
		c.draw_line(o + Vector2(28, 66), o + Vector2(46, 46), Color(1, 1, 1, 0.45), 5)
		rounded(c, Rect2(o + Vector2(18, 74), Vector2(54, 40)), color.lightened(0.18), 12)
		poly(c, [o + Vector2(20, 117), o + Vector2(70, 117), o + Vector2(76, 136), o + Vector2(14, 136)], glass)
		for x: float in [-9.0, 85.0]:
			rounded(c, Rect2(o + Vector2(x, 54), Vector2(14, 10)), color, 4)

	for x: float in [10.0, s.x - 32.0]:
		rounded(c, Rect2(o + Vector2(x, 2), Vector2(22, 10)), Color("fff6c2"), 5)
		rounded(c, Rect2(o + Vector2(x, s.y - 10), Vector2(22, 8)), Color("ff2d20"), 3)

static func road(c: CanvasItem, screen: Vector2, margin: float, lanes: int, dist: float) -> void:
	var w := screen.x - margin * 2
	c.draw_rect(Rect2(Vector2.ZERO, screen), Color("d9a35b"))
	c.draw_rect(Rect2(margin - 12, 0, w + 24, screen.y), Color("8c6a45"))
	c.draw_rect(Rect2(margin, 0, w, screen.y), Color("3b3e49"))
	var y := fposmod(dist, 120.0) - 120.0
	while y < screen.y:
		for x: float in [margin - 10.0, screen.x - margin]:
			c.draw_rect(Rect2(x, y, 10, 60), Color("e63946"))
			c.draw_rect(Rect2(x, y + 60, 10, 60), Color.WHITE)
		for i in range(1, lanes):
			c.draw_rect(Rect2(margin + w / lanes * i - 3, y, 6, 60), Color(1, 1, 1, 0.75))
		y += 120.0

static func scenery(c: CanvasItem, screen: Vector2, dist: float) -> void:
	var count := int(screen.y / 190.0) + 3
	for i in count:
		var y := fposmod(dist + i * 190.0, count * 190.0) - 190.0
		for side in 2:
			var p := Vector2(24 if side == 0 else screen.x - 24, y + side * 95)
			var kind := (i + side) % 3
			if kind == 0:
				c.draw_circle(p + Vector2(8, 10), 22, Color(0, 0, 0, 0.2))
				for a in 7:
					var d := Vector2.from_angle(a * TAU / 7)
					c.draw_line(p, p + d * 30, Color("2f7d32"), 10)
				c.draw_circle(p, 9, Color("8d5524"))
			elif kind == 1:
				rounded(c, Rect2(p + Vector2(-8, -28), Vector2(16, 58)), Color("3c8d4a"), 8)
				rounded(c, Rect2(p + Vector2(-22, -10), Vector2(18, 12)), Color("3c8d4a"), 6)
				rounded(c, Rect2(p + Vector2(4, 4), Vector2(18, 12)), Color("3c8d4a"), 6)
			else:
				c.draw_circle(p, 18, Color("9c7a54"))
				c.draw_circle(p + Vector2(-5, -5), 10, Color("b99568"))

static func coin(c: CanvasItem, p: Vector2, t: float) -> void:
	c.draw_circle(p, 34, Color(1, 0.85, 0.2, 0.2))
	c.draw_set_transform(p, 0, Vector2(maxf(absf(cos(t * 4.0)), 0.15), 1))
	c.draw_circle(Vector2.ZERO, 25, Color("b8860b"))
	c.draw_circle(Vector2.ZERO, 19, Color("ffd23f"))
	c.draw_rect(Rect2(-4, -12, 8, 24), Color("fff1a8"))
	c.draw_set_transform(Vector2.ZERO)
