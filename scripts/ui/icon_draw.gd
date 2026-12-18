class_name IconDraw
extends RefCounted
## Icônes vectorielles originales, dessinées à la volée (nettes à toutes les résolutions).


static var _geo_cache: Dictionary = {}


static func _cached(key: String, arr: Array) -> PackedVector2Array:
	if not _geo_cache.has(key):
		_geo_cache[key] = _pts(arr)
	return _geo_cache[key]


static func _rounded_cached(key: String, x: float, y: float, w: float, h: float, r: float) -> PackedVector2Array:
	if not _geo_cache.has(key):
		_geo_cache[key] = PackedVector2Array([
			Vector2(x + r, y), Vector2(x + w - r, y), Vector2(x + w, y + r), Vector2(x + w, y + h - r),
			Vector2(x + w - r, y + h), Vector2(x + r, y + h), Vector2(x, y + h - r), Vector2(x, y + r)
		])
	return _geo_cache[key]


static func _pts(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		out.append(Vector2(float(p[0]), float(p[1])))
	return out


static func _poly(ci: CanvasItem, arr: Array, color: Color) -> void:
	ci.draw_colored_polygon(_pts(arr), color)


static func _line(ci: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float = 8.0) -> void:
	ci.draw_line(a, b, color, width, true)
	ci.draw_circle(a, width * 0.5, color)
	ci.draw_circle(b, width * 0.5, color)


static func _polyline(ci: CanvasItem, arr: Array, color: Color, width: float = 8.0) -> void:
	var p := _pts(arr)
	ci.draw_polyline(p, color, width, true)
	for q in p:
		ci.draw_circle(q, width * 0.5, color)


static func _arc(ci: CanvasItem, center: Vector2, radius: float, a0: float, a1: float, color: Color, width: float = 8.0) -> void:
	ci.draw_arc(center, radius, a0, a1, 28, color, width, true)


static func _dot(ci: CanvasItem, pos: Vector2, radius: float, color: Color) -> void:
	ci.draw_circle(pos, radius, color, true, -1.0, true)


static func _sparkle(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var q := r * 0.24
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(center.x, center.y - r), Vector2(center.x + q, center.y - q), Vector2(center.x + r, center.y),
		Vector2(center.x + q, center.y + q), Vector2(center.x, center.y + r),
		Vector2(center.x - q, center.y + q), Vector2(center.x - r, center.y), Vector2(center.x - q, center.y - q)
	]), color)


static func _rounded_rect(ci: CanvasItem, x: float, y: float, w: float, h: float, r: float, color: Color) -> void:
	# Rectangle arrondi simple par polygone à coins chanfreinés.
	_poly(ci, [
		[x + r, y], [x + w - r, y], [x + w, y + r], [x + w, y + h - r],
		[x + w - r, y + h], [x + r, y + h], [x, y + h - r], [x, y + r]
	], color)


static func draw_icon(ci: CanvasItem, icon_name: String, rect: Rect2, tint: Color, secondary: Color = Color(0, 0, 0, 0)) -> void:
	var s: float = minf(rect.size.x, rect.size.y) / 100.0
	var off := rect.position + (rect.size - Vector2(100.0, 100.0) * s) * 0.5
	ci.draw_set_transform(off, 0.0, Vector2(s, s))
	match icon_name:
		"sentinel":
			_draw_sentinel_fast(ci, tint, secondary)
		"tap":
			_draw_tap_fast(ci, tint, secondary)
		"lock":
			_draw_lock_fast(ci, tint, secondary)
		_:
			_draw(ci, icon_name, tint, secondary)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_sentinel_fast(ci: CanvasItem, c: Color, _sec: Color) -> void:
	var pale := c.lightened(0.68)
	var dark := c.darkened(0.32)
	_dot(ci, Vector2(50, 50), 42.0, Color(c, 0.14))
	ci.draw_colored_polygon(_cached("sen_l", [[8, 50], [28, 36], [32, 60]]), Color(c, 0.55))
	ci.draw_colored_polygon(_cached("sen_r", [[92, 50], [72, 36], [68, 60]]), Color(c, 0.55))
	ci.draw_arc(Vector2(50, 50), 35.0, -2.7, -0.4, 28, c, 5.0, true)
	ci.draw_arc(Vector2(50, 50), 35.0, 0.45, 2.75, 28, c, 5.0, true)
	_dot(ci, Vector2(50, 50), 19.0, dark)
	_dot(ci, Vector2(50, 50), 15.0, c)
	_dot(ci, Vector2(45, 45), 6.0, pale)
	_sparkle(ci, Vector2(82, 18), 9.0, pale)
	_sparkle(ci, Vector2(16, 24), 6.0, c)


static func _draw_tap_fast(ci: CanvasItem, c: Color, _sec: Color) -> void:
	var pale := c.lightened(0.68)
	ci.draw_arc(Vector2(50, 36), 26.0, 0.0, TAU, 28, Color(c, 0.34), 5.0, true)
	ci.draw_arc(Vector2(50, 36), 37.0, 0.0, TAU, 28, Color(c, 0.16), 4.0, true)
	ci.draw_colored_polygon(_rounded_cached("tap_f", 41, 22, 18, 56, 9.0), c)
	ci.draw_colored_polygon(_rounded_cached("tap_p", 33, 62, 38, 26, 10.0), c)
	ci.draw_colored_polygon(_rounded_cached("tap_h", 45, 28, 5, 30, 2.5), pale)


static func _draw_lock_fast(ci: CanvasItem, c: Color, _sec: Color) -> void:
	var deep := c.darkened(0.58)
	ci.draw_arc(Vector2(50, 42), 19.0, PI, TAU, 28, c, 9.0, true)
	ci.draw_line(Vector2(31, 42), Vector2(31, 50), c, 9.0, true)
	ci.draw_line(Vector2(69, 42), Vector2(69, 50), c, 9.0, true)
	ci.draw_colored_polygon(_rounded_cached("lock_b", 20, 46, 60, 44, 9.0), c)
	_dot(ci, Vector2(50, 64), 7.0, deep)
	ci.draw_colored_polygon(_rounded_cached("lock_k", 47, 64, 6, 14, 3.0), deep)


static func _draw(ci: CanvasItem, n: String, c: Color, sec: Color) -> void:
	var light := c.lightened(0.38)
	var pale := c.lightened(0.68)
	var dark := c.darkened(0.32)
	var deep := c.darkened(0.58)
	var gold := sec if sec.a > 0.01 else Color("#FFD36A")

	match n:
		"shard":
			_poly(ci, [[50, 4], [84, 48], [50, 96], [16, 48]], c)
			_poly(ci, [[50, 4], [84, 48], [50, 55]], light)
			_poly(ci, [[16, 48], [50, 55], [50, 96]], dark)
			_poly(ci, [[50, 4], [64, 34], [50, 55], [36, 34]], pale)
			_line(ci, Vector2(50, 8), Vector2(50, 92), Color(1, 1, 1, 0.28), 2.0)
		"crystal", "gem":
			_poly(ci, [[30, 10], [70, 10], [94, 40], [50, 95], [6, 40]], c)
			_poly(ci, [[30, 10], [70, 10], [61, 40], [39, 40]], pale)
			_poly(ci, [[6, 40], [39, 40], [50, 95]], light)
			_poly(ci, [[70, 10], [94, 40], [61, 40]], dark)
			_poly(ci, [[94, 40], [61, 40], [50, 95]], deep)
			_poly(ci, [[39, 40], [61, 40], [50, 95]], dark.lerp(light, 0.35))
			_polyline(ci, [[6, 40], [39, 40], [61, 40], [94, 40]], Color(1, 1, 1, 0.34), 2.5)
			_line(ci, Vector2(50, 40), Vector2(50, 92), Color(1, 1, 1, 0.25), 2.5)
		"star":
			_sparkle(ci, Vector2(50, 50), 47.0, c)
			_sparkle(ci, Vector2(50, 50), 25.0, pale)
			_dot(ci, Vector2(50, 50), 7.0, Color(1, 1, 1, 0.92))
			_sparkle(ci, Vector2(82, 18), 10.0, pale)
		"pickaxe", "mine":
			_line(ci, Vector2(24, 86), Vector2(66, 38), Color("#3B2A1E"), 15.0)
			_line(ci, Vector2(24, 86), Vector2(66, 38), Color("#C58B4E"), 9.0)
			_line(ci, Vector2(30, 80), Vector2(62, 42), Color("#F1C587"), 3.0)
			_poly(ci, [[8, 26], [30, 8], [60, 4], [94, 18], [88, 36], [64, 24], [38, 28], [24, 44]], dark)
			_poly(ci, [[10, 22], [30, 6], [60, 2], [92, 16], [86, 30], [62, 18], [38, 22], [24, 36]], c)
			_poly(ci, [[18, 18], [34, 8], [58, 6], [80, 13], [62, 12], [38, 16], [24, 27]], pale)
			_dot(ci, Vector2(66, 38), 7.0, gold)
			_sparkle(ci, Vector2(86, 58), 9.0, gold)
		"echo":
			_dot(ci, Vector2(22, 50), 11.0, c)
			_arc(ci, Vector2(22, 50), 26.0, -1.05, 1.05, c, 9.0)
			_arc(ci, Vector2(22, 50), 46.0, -1.05, 1.05, Color(c, 0.72), 8.0)
			_arc(ci, Vector2(22, 50), 66.0, -1.05, 1.05, Color(c, 0.42), 7.0)
			_dot(ci, Vector2(66, 26), 4.5, pale)
		"sentinel":
			_dot(ci, Vector2(50, 50), 42.0, Color(c, 0.14))
			_poly(ci, [[8, 50], [28, 36], [32, 60]], Color(c, 0.55))
			_poly(ci, [[92, 50], [72, 36], [68, 60]], Color(c, 0.55))
			_arc(ci, Vector2(50, 50), 35.0, -2.7, -0.4, c, 5.0)
			_arc(ci, Vector2(50, 50), 35.0, 0.45, 2.75, c, 5.0)
			_dot(ci, Vector2(50, 50), 19.0, dark)
			_dot(ci, Vector2(50, 50), 15.0, c)
			_dot(ci, Vector2(45, 45), 6.0, pale)
			_sparkle(ci, Vector2(82, 18), 9.0, pale)
			_sparkle(ci, Vector2(16, 24), 6.0, c)
		"fortune":
			_dot(ci, Vector2(50, 50), 44.0, Color(c, 0.16))
			_arc(ci, Vector2(50, 50), 38.0, 0.0, TAU, c, 8.0)
			_arc(ci, Vector2(50, 50), 28.0, 0.0, TAU, Color(c, 0.42), 4.0)
			_sparkle(ci, Vector2(50, 50), 22.0, pale)
			_dot(ci, Vector2(78, 22), 6.0, gold)
		"map", "boussole":
			_arc(ci, Vector2(50, 50), 38.0, 0.0, TAU, c, 7.0)
			_arc(ci, Vector2(50, 50), 27.0, 0.0, TAU, Color(c, 0.35), 3.0)
			_poly(ci, [[50, 12], [62, 45], [50, 50], [38, 45]], pale)
			_poly(ci, [[50, 88], [62, 55], [50, 50], [38, 55]], dark)
			_dot(ci, Vector2(50, 50), 6.0, gold)
			for a in [0.0, PI * 0.5, PI, PI * 1.5]:
				_dot(ci, Vector2(50 + cos(a) * 38.0, 50 + sin(a) * 38.0), 4.0, c)
		"gear":
			for i in 8:
				var a := float(i) * TAU / 8.0
				var p0 := Vector2(50 + cos(a) * 26.0, 50 + sin(a) * 26.0)
				var p1 := Vector2(50 + cos(a) * 37.0, 50 + sin(a) * 37.0)
				ci.draw_line(p0, p1, c, 17.0, true)
				_dot(ci, p1, 8.5, c)
			_arc(ci, Vector2(50, 50), 27.0, 0.0, TAU, c, 17.0)
			_dot(ci, Vector2(50, 50), 13.0, deep)
			_arc(ci, Vector2(50, 50), 13.0, 0.0, TAU, Color(1, 1, 1, 0.25), 2.5)
		"lock":
			_arc(ci, Vector2(50, 42), 19.0, PI, TAU, c, 9.0)
			_line(ci, Vector2(31, 42), Vector2(31, 50), c, 9.0)
			_line(ci, Vector2(69, 42), Vector2(69, 50), c, 9.0)
			_rounded_rect(ci, 20, 46, 60, 44, 9.0, c)
			_dot(ci, Vector2(50, 64), 7.0, deep)
			_rounded_rect(ci, 47, 64, 6, 14, 3.0, deep)
		"check":
			_polyline(ci, [[18, 52], [41, 75], [82, 25]], c, 12.0)
		"close":
			_line(ci, Vector2(24, 24), Vector2(76, 76), c, 10.0)
			_line(ci, Vector2(76, 24), Vector2(24, 76), c, 10.0)
		"chevron":
			_polyline(ci, [[36, 20], [68, 50], [36, 80]], c, 10.0)
		"gift":
			_rounded_rect(ci, 20, 44, 60, 42, 6.0, c)
			_rounded_rect(ci, 13, 31, 74, 18, 6.0, light)
			_rounded_rect(ci, 44, 31, 12, 55, 3.0, gold)
			_arc(ci, Vector2(39, 25), 12.0, PI * 0.85, PI * 2.15, gold, 6.0)
			_arc(ci, Vector2(61, 25), 12.0, -PI * 1.15, PI * 0.15, gold, 6.0)
			_sparkle(ci, Vector2(50, 66), 10.0, pale)
		"flame":
			_poly(ci, [[51, 4], [66, 28], [82, 50], [80, 70], [66, 88], [48, 95], [29, 88], [16, 70], [18, 48], [32, 28], [38, 44], [44, 24]], c)
			_poly(ci, [[51, 44], [63, 62], [65, 76], [55, 88], [44, 86], [36, 74], [39, 60]], pale)
			_poly(ci, [[50, 62], [56, 73], [53, 82], [46, 82], [42, 73]], Color(1, 1, 1, 0.9))
		"sun":
			_dot(ci, Vector2(50, 50), 21.0, c)
			_dot(ci, Vector2(44, 44), 9.0, pale)
			for i in 8:
				var a := float(i) * TAU / 8.0
				_line(ci, Vector2(50 + cos(a) * 31.0, 50 + sin(a) * 31.0), Vector2(50 + cos(a) * 44.0, 50 + sin(a) * 44.0), c, 7.0)
		"crown":
			_poly(ci, [[12, 76], [18, 32], [36, 52], [50, 18], [64, 52], [82, 32], [88, 76]], c)
			_rounded_rect(ci, 12, 76, 76, 12, 5.0, dark)
			_dot(ci, Vector2(50, 20), 6.5, pale)
			_dot(ci, Vector2(19, 34), 5.5, pale)
			_dot(ci, Vector2(81, 34), 5.5, pale)
			_dot(ci, Vector2(50, 62), 7.0, gold)
			_sparkle(ci, Vector2(84, 14), 8.0, pale)
		"trophy":
			_poly(ci, [[27, 12], [73, 12], [69, 44], [58, 58], [42, 58], [31, 44]], c)
			_poly(ci, [[33, 18], [46, 18], [44, 44], [38, 42]], pale)
			_arc(ci, Vector2(28, 28), 14.0, PI * 0.5, PI * 1.5, c, 6.0)
			_arc(ci, Vector2(72, 28), 14.0, -PI * 0.5, PI * 0.5, c, 6.0)
			_rounded_rect(ci, 45, 58, 10, 20, 3.0, dark)
			_rounded_rect(ci, 28, 78, 44, 11, 5.0, c)
			_sparkle(ci, Vector2(50, 33), 11.0, gold)
		"comet":
			_poly(ci, [[40, 34], [94, 88], [80, 92], [32, 50]], Color(c, 0.28))
			_poly(ci, [[38, 46], [82, 86], [70, 90], [28, 56]], Color(c, 0.42))
			_poly(ci, [[34, 58], [68, 84], [58, 90], [24, 66]], Color(c, 0.25))
			_dot(ci, Vector2(34, 34), 19.0, dark)
			_dot(ci, Vector2(34, 34), 15.5, c)
			_dot(ci, Vector2(29, 29), 6.0, pale)
			_sparkle(ci, Vector2(82, 22), 10.0, pale)
			_sparkle(ci, Vector2(14, 76), 7.0, Color(c, 0.8))
		"plume":
			_poly(ci, [[80, 6], [92, 24], [82, 52], [56, 80], [26, 96], [31, 74], [52, 40], [68, 16]], c)
			_poly(ci, [[80, 6], [92, 24], [78, 44], [70, 26], [74, 14]], pale)
			_poly(ci, [[34, 82], [52, 58], [66, 52], [56, 74], [26, 96]], dark)
			_polyline(ci, [[78, 12], [62, 38], [46, 64], [28, 94]], Color(1, 1, 1, 0.55), 3.5)
			_line(ci, Vector2(54, 48), Vector2(66, 42), Color(1, 1, 1, 0.35), 2.5)
			_line(ci, Vector2(44, 66), Vector2(34, 58), Color(1, 1, 1, 0.35), 2.5)
			_sparkle(ci, Vector2(20, 20), 8.0, gold)
		"graine":
			_line(ci, Vector2(50, 92), Vector2(50, 44), dark, 7.0)
			_poly(ci, [[50, 58], [20, 58], [8, 34], [28, 24], [48, 38]], c)
			_poly(ci, [[50, 46], [56, 20], [80, 8], [92, 30], [78, 54]], light)
			_poly(ci, [[50, 46], [62, 24], [80, 12], [72, 34]], pale)
			_polyline(ci, [[50, 56], [24, 38]], Color(1, 1, 1, 0.34), 2.5)
			_polyline(ci, [[52, 44], [76, 22]], Color(1, 1, 1, 0.4), 2.5)
			_sparkle(ci, Vector2(20, 80), 8.0, gold)
		"oeil":
			_polyline(ci, [[6, 52], [24, 32], [50, 23], [76, 32], [94, 52]], c, 8.0)
			_polyline(ci, [[6, 52], [24, 72], [50, 81], [76, 72], [94, 52]], c, 8.0)
			_dot(ci, Vector2(50, 52), 22.0, Color(c, 0.25))
			_dot(ci, Vector2(50, 52), 16.0, c)
			_dot(ci, Vector2(50, 52), 8.0, Color("#0A1026"))
			_dot(ci, Vector2(45, 47), 4.0, Color(1, 1, 1, 0.9))
			_sparkle(ci, Vector2(84, 22), 9.0, gold)
		"bolt":
			_poly(ci, [[59, 4], [20, 56], [45, 56], [37, 96], [82, 40], [55, 40]], c)
			_poly(ci, [[59, 4], [42, 32], [54, 32], [72, 20]], pale)
		"music":
			_rounded_rect(ci, 35, 22, 8, 52, 4.0, c)
			_rounded_rect(ci, 67, 14, 8, 52, 4.0, c)
			_poly(ci, [[35, 22], [75, 12], [75, 26], [35, 36]], c)
			_dot(ci, Vector2(28, 74), 13.0, c)
			_dot(ci, Vector2(60, 66), 13.0, c)
			_dot(ci, Vector2(24, 70), 4.0, pale)
			_dot(ci, Vector2(56, 62), 4.0, pale)
		"sound":
			_poly(ci, [[8, 38], [26, 38], [50, 16], [50, 84], [26, 62], [8, 62]], c)
			_arc(ci, Vector2(52, 50), 18.0, -1.05, 1.05, c, 7.0)
			_arc(ci, Vector2(52, 50), 34.0, -1.05, 1.05, Color(c, 0.65), 7.0)
		"vibrate":
			_rounded_rect(ci, 35, 14, 30, 72, 8.0, Color(c, 0.6))
			_rounded_rect(ci, 40, 20, 20, 60, 4.0, deep)
			_dot(ci, Vector2(50, 79), 3.5, c)
			_polyline(ci, [[22, 36], [14, 50], [22, 64]], c, 6.0)
			_polyline(ci, [[78, 36], [86, 50], [78, 64]], c, 6.0)
			_polyline(ci, [[10, 42], [4, 50], [10, 58]], Color(c, 0.55), 5.0)
			_polyline(ci, [[90, 42], [96, 50], [90, 58]], Color(c, 0.55), 5.0)
		"reset":
			_arc(ci, Vector2(50, 52), 33.0, -PI * 0.35, PI * 1.15, c, 9.0)
			_poly(ci, [[60, 8], [86, 24], [58, 40]], c)
			_dot(ci, Vector2(50, 52), 8.0, pale)
		"info":
			_arc(ci, Vector2(50, 50), 40.0, 0.0, TAU, c, 8.0)
			_dot(ci, Vector2(50, 29), 6.0, c)
			_line(ci, Vector2(50, 44), Vector2(50, 72), c, 9.0)
		"tap":
			_arc(ci, Vector2(50, 36), 26.0, 0.0, TAU, Color(c, 0.34), 5.0)
			_arc(ci, Vector2(50, 36), 37.0, 0.0, TAU, Color(c, 0.16), 4.0)
			_rounded_rect(ci, 41, 22, 18, 56, 9.0, c)
			_rounded_rect(ci, 33, 62, 38, 26, 10.0, c)
			_rounded_rect(ci, 45, 28, 5, 30, 2.5, pale)
		"hammer":
			_line(ci, Vector2(28, 84), Vector2(64, 42), Color("#3B2A1E"), 13.0)
			_line(ci, Vector2(28, 84), Vector2(64, 42), Color("#C58B4E"), 8.0)
			_poly(ci, [[48, 18], [82, 8], [94, 36], [60, 48]], dark)
			_poly(ci, [[48, 14], [80, 4], [90, 32], [58, 44]], c)
			_poly(ci, [[52, 16], [76, 9], [82, 24], [58, 32]], pale)
			_dot(ci, Vector2(64, 42), 6.0, gold)
		"moon":
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in 25:
				var a := lerpf(0.55, PI * 2.0 - 0.55, float(i) / 24.0)
				outer.append(Vector2(50 + cos(a) * 40.0, 50 + sin(a) * 40.0))
			for i in 25:
				var a := lerpf(PI * 2.0 - 0.55, 0.55, float(i) / 24.0)
				inner.append(Vector2(64 + cos(a) * 32.0, 50 + sin(a) * 34.0))
			ci.draw_colored_polygon(outer, c)
			# Masque la partie interne avec la couleur secondaire (fond de la pastille).
			if sec.a > 0.01:
				ci.draw_colored_polygon(inner, sec)
			_sparkle(ci, Vector2(80, 22), 8.0, pale)
		"drill":
			_rounded_rect(ci, 30, 10, 40, 26, 6.0, dark)
			_rounded_rect(ci, 35, 14, 30, 10, 4.0, pale)
			_rounded_rect(ci, 43, 34, 14, 32, 4.0, c)
			_poly(ci, [[50, 64], [70, 88], [50, 96], [30, 88]], c)
			_poly(ci, [[50, 68], [60, 86], [50, 92]], pale)
			_line(ci, Vector2(28, 26), Vector2(20, 34), gold, 6.0)
			_line(ci, Vector2(72, 26), Vector2(80, 34), gold, 6.0)
			_dot(ci, Vector2(82, 68), 6.0, Color(c, 0.55))
			_sparkle(ci, Vector2(18, 62), 8.0, gold)
		"extractor":
			_rounded_rect(ci, 26, 24, 48, 34, 8.0, c)
			_rounded_rect(ci, 32, 30, 36, 10, 4.0, pale)
			_rounded_rect(ci, 43, 58, 14, 26, 4.0, dark)
			_rounded_rect(ci, 34, 82, 32, 10, 4.0, c)
			_poly(ci, [[50, 70], [62, 84], [50, 92], [38, 84]], gold)
			_line(ci, Vector2(24, 40), Vector2(10, 28), c, 7.0)
			_line(ci, Vector2(76, 40), Vector2(90, 28), c, 7.0)
			_dot(ci, Vector2(50, 40), 5.0, deep)
		"conveyor":
			_rounded_rect(ci, 10, 48, 80, 18, 8.0, dark)
			_rounded_rect(ci, 16, 52, 68, 8, 4.0, c)
			_dot(ci, Vector2(24, 74), 10.0, c)
			_dot(ci, Vector2(76, 74), 10.0, c)
			_dot(ci, Vector2(24, 74), 4.0, deep)
			_dot(ci, Vector2(76, 74), 4.0, deep)
			_poly(ci, [[30, 38], [44, 22], [58, 38]], gold)
			_poly(ci, [[48, 40], [62, 24], [76, 40]], pale)
			_line(ci, Vector2(12, 90), Vector2(88, 90), Color(c, 0.4), 4.0)
		"refinery":
			_poly(ci, [[24, 14], [76, 14], [66, 46], [34, 46]], c)
			_rounded_rect(ci, 32, 46, 36, 34, 6.0, dark)
			_rounded_rect(ci, 40, 52, 20, 22, 4.0, pale)
			_poly(ci, [[50, 52], [58, 64], [50, 74], [42, 64]], gold)
			_rounded_rect(ci, 22, 80, 56, 10, 5.0, c)
			_dot(ci, Vector2(50, 30), 8.0, deep)
			_dot(ci, Vector2(50, 30), 3.5, pale)
			_line(ci, Vector2(80, 18), Vector2(86, 8), Color(c, 0.6), 4.0)
		"drone":
			_dot(ci, Vector2(50, 52), 18.0, c)
			_dot(ci, Vector2(50, 52), 9.0, pale)
			_dot(ci, Vector2(50, 52), 4.0, deep)
			for sx in [-1.0, 1.0]:
				_line(ci, Vector2(50 + sx * 16.0, 42), Vector2(50 + sx * 36.0, 26), dark, 6.0)
				_dot(ci, Vector2(50 + sx * 36.0, 26), 12.0, c)
				_line(ci, Vector2(50 + sx * 36.0, 26), Vector2(50 + sx * 26.0, 12), Color(c, 0.5), 4.0)
			_line(ci, Vector2(50, 70), Vector2(50, 84), dark, 5.0)
			_dot(ci, Vector2(50, 88), 6.0, gold)
			_arc(ci, Vector2(50, 52), 38.0, 0.2, 1.4, Color(c, 0.3), 3.0)
		"reactor":
			_dot(ci, Vector2(50, 50), 34.0, Color(c, 0.18))
			_arc(ci, Vector2(50, 50), 34.0, 0.0, TAU, c, 7.0)
			_dot(ci, Vector2(50, 50), 18.0, dark)
			_dot(ci, Vector2(50, 50), 12.0, gold)
			_sparkle(ci, Vector2(50, 50), 14.0, pale)
			for i in 3:
				var a := float(i) * TAU / 3.0 + 0.5
				_line(ci, Vector2(50 + cos(a) * 24.0, 50 + sin(a) * 24.0), Vector2(50 + cos(a) * 43.0, 50 + sin(a) * 43.0), c, 6.0)
		"core":
			_dot(ci, Vector2(50, 50), 40.0, Color(c, 0.14))
			_poly(ci, [[50, 6], [80, 34], [88, 62], [50, 96], [12, 62], [20, 34]], c)
			_poly(ci, [[50, 6], [80, 34], [50, 50], [20, 34]], pale)
			_poly(ci, [[50, 50], [88, 62], [50, 96]], dark)
			_dot(ci, Vector2(50, 50), 13.0, Color(1, 1, 1, 0.9))
			_sparkle(ci, Vector2(18, 22), 9.0, gold)
			_sparkle(ci, Vector2(84, 80), 7.0, pale)
		"book":
			_poly(ci, [[14, 22], [46, 28], [50, 34], [54, 28], [86, 22], [86, 80], [54, 86], [50, 80], [46, 86], [14, 80]], c)
			_poly(ci, [[20, 28], [44, 33], [44, 76], [20, 72]], pale)
			_poly(ci, [[56, 33], [80, 28], [80, 72], [56, 76]], light)
			_line(ci, Vector2(50, 34), Vector2(50, 82), dark, 4.0)
			for i in 3:
				_line(ci, Vector2(25, 40 + i * 10), Vector2(40, 42 + i * 10), dark, 2.5)
				_line(ci, Vector2(60, 42 + i * 10), Vector2(75, 40 + i * 10), dark, 2.5)
			_sparkle(ci, Vector2(50, 14), 8.0, gold)
		"tech":
			for i in 3:
				var yy := 24.0 + float(i) * 26.0
				_line(ci, Vector2(24, yy), Vector2(76, yy), Color(c, 0.5), 4.0)
			_dot(ci, Vector2(24, 24), 11.0, c)
			_dot(ci, Vector2(76, 50), 11.0, c)
			_dot(ci, Vector2(24, 76), 11.0, c)
			_dot(ci, Vector2(76, 24), 11.0, dark)
			_dot(ci, Vector2(24, 24), 4.0, pale)
			_dot(ci, Vector2(76, 50), 4.0, pale)
			_sparkle(ci, Vector2(84, 78), 8.0, gold)
		"factory":
			_poly(ci, [[14, 88], [14, 46], [36, 58], [36, 40], [58, 54], [58, 32], [86, 32], [86, 88]], c)
			_poly(ci, [[14, 46], [36, 58], [36, 40]], pale)
			_poly(ci, [[36, 40], [58, 54], [58, 32]], pale)
			_rounded_rect(ci, 58, 32, 28, 10, 2.0, pale)
			_rounded_rect(ci, 24, 64, 14, 14, 3.0, deep)
			_rounded_rect(ci, 46, 64, 14, 14, 3.0, deep)
			_rounded_rect(ci, 68, 64, 10, 24, 3.0, deep)
			_rounded_rect(ci, 68, 12, 8, 20, 3.0, dark)
			_dot(ci, Vector2(72, 10), 7.0, Color(c, 0.45))
			_sparkle(ci, Vector2(86, 72), 7.0, gold)
		"depth":
			_poly(ci, [[8, 82], [26, 30], [44, 58], [58, 14], [92, 82]], dark)
			_poly(ci, [[16, 82], [30, 46], [44, 66], [58, 28], [82, 82]], c)
			_poly(ci, [[58, 28], [82, 82], [56, 82]], Color(c, 0.55))
			_polyline(ci, [[50, 52], [50, 72], [62, 82]], pale, 6.0)
			_line(ci, Vector2(50, 52), Vector2(50, 66), pale, 6.0)
			_dot(ci, Vector2(50, 48), 7.0, gold)
			_sparkle(ci, Vector2(80, 26), 8.0, pale)
		"seal":
			_dot(ci, Vector2(50, 46), 32.0, c)
			_dot(ci, Vector2(50, 46), 22.0, dark)
			_sparkle(ci, Vector2(50, 46), 16.0, gold)
			_rounded_rect(ci, 30, 76, 40, 12, 5.0, c)
			_arc(ci, Vector2(50, 46), 38.0, 0.2, 1.3, Color(c, 0.5), 4.0)
			_arc(ci, Vector2(50, 46), 38.0, PI + 0.2, PI + 1.3, Color(c, 0.5), 4.0)
		_:
			_dot(ci, Vector2(50, 50), 30.0, c)
			_dot(ci, Vector2(50, 50), 12.0, pale)
