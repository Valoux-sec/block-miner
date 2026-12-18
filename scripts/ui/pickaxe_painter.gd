class_name PickaxePainter
extends RefCounted
## Dessin vectoriel de la pioche évolutive : géométrie précalculée par palier, matériaux,
## ailes, joyaux et effets (halo, orbites, traînée, impact, critique).
## Le dessin s'effectue dans le CanvasItem fourni, sans nœud supplémentaire ni allocation par trame.

const TIER_COUNT := VisualTiers.MAX_TIER

var _mats: Array = []
var _head_outer := PackedVector2Array()
var _head_inner := PackedVector2Array()
var _head_shine := PackedVector2Array()
var _head_shade := PackedVector2Array()
var _rim := PackedVector2Array()
# Géométrie précalculée des ornements (manche, ailes, joyaux, couronne).
var _grip := PackedVector2Array()
var _lash := PackedVector2Array()
var _collar := PackedVector2Array()
var _engrave := PackedVector2Array()
var _wing2 := PackedVector2Array()
var _wing2_trim := PackedVector2Array()
var _sunburst := PackedVector2Array()
var _wing4 := PackedVector2Array()
var _wing4_trim := PackedVector2Array()
var _wing5 := PackedVector2Array()
var _wing5_trim := PackedVector2Array()
var _crown_pos := PackedVector2Array()
var _jewel := PackedVector2Array()
var _jewel_line := PackedVector2Array()
var _gem3 := PackedVector2Array()
var _gem3_inner := PackedVector2Array()
var _gem3_line := PackedVector2Array()
# Tampon réutilisé pour les étoiles/étincelles : aucune allocation par trame.
var _star_buf := PackedVector2Array()


func _init() -> void:
	_build()


func _build() -> void:
	_mats = [
		{"dark": Color("#2A1B12"), "mid": Color("#8A5A32"), "hi": Color("#E0B07A"), "wrap": Color("#3B2618"), "outer": Color("#A9793F"), "inner": Color("#E8F0FB"), "trim": Color("#FFE0A0")},
		{"dark": Color("#0F242E"), "mid": Color("#2F5C6B"), "hi": Color("#9AF0EC"), "wrap": Color("#0A1820"), "outer": Color("#275768"), "inner": Color("#C4FAF5"), "trim": Color("#D8FDFF")},
		{"dark": Color("#3B250C"), "mid": Color("#A66C22"), "hi": Color("#FFE79A"), "wrap": Color("#2C1A07"), "outer": Color("#A2651E"), "inner": Color("#FFD36A"), "trim": Color("#FFF2C8")},
		{"dark": Color("#0D1D3D"), "mid": Color("#294E98"), "hi": Color("#A9D6FF"), "wrap": Color("#09162D"), "outer": Color("#1C3D85"), "inner": Color("#D4ECFF"), "trim": Color("#C8ECFF")},
		{"dark": Color("#1B1235"), "mid": Color("#4B3A86"), "hi": Color("#E1D4FF"), "wrap": Color("#120B26"), "outer": Color("#3B2B73"), "inner": Color("#EFE8FF"), "trim": Color("#FFE6A0")},
	]
	_head_outer = PackedVector2Array([
		Vector2(-130, 30), Vector2(-96, -8), Vector2(-46, -28), Vector2(0, -35),
		Vector2(46, -28), Vector2(96, -8), Vector2(130, 30), Vector2(102, 44),
		Vector2(64, 17), Vector2(0, 4), Vector2(-64, 17), Vector2(-102, 44)
	])
	_head_inner = PackedVector2Array([
		Vector2(-114, 26), Vector2(-88, -2), Vector2(-44, -18), Vector2(0, -24),
		Vector2(44, -18), Vector2(88, -2), Vector2(114, 26), Vector2(96, 32),
		Vector2(60, 10), Vector2(0, -2), Vector2(-60, 10), Vector2(-96, 32)
	])
	_head_shine = PackedVector2Array([
		Vector2(-86, -1), Vector2(-44, -16), Vector2(0, -21), Vector2(40, -16),
		Vector2(20, -9), Vector2(-10, -12), Vector2(-48, -4), Vector2(-78, 9)
	])
	_head_shade = PackedVector2Array([
		Vector2(60, 10), Vector2(96, 32), Vector2(114, 26), Vector2(88, -2), Vector2(44, -18), Vector2(20, -9)
	])
	_rim = PackedVector2Array([Vector2(-128, 30), Vector2(-96, -7), Vector2(-46, -27), Vector2(0, -34), Vector2(46, -27), Vector2(96, -7), Vector2(128, 30)])

	# Manche : poignée torsadée, lanière ou virole sous la tête.
	_grip = PackedVector2Array([
		Vector2(-11, 136), Vector2(11, 141), Vector2(-11, 146), Vector2(11, 151), Vector2(-11, 156), Vector2(11, 161),
		Vector2(-11, 166), Vector2(11, 171), Vector2(-11, 176), Vector2(11, 181), Vector2(-11, 186), Vector2(11, 191)
	])
	_lash = PackedVector2Array([
		Vector2(-14, 52), Vector2(14, 57), Vector2(-14, 62), Vector2(14, 67), Vector2(-14, 72), Vector2(14, 77)
	])
	_collar = PackedVector2Array([Vector2(-16, 52), Vector2(16, 52), Vector2(14, 69), Vector2(-14, 69)])
	_engrave = PackedVector2Array([
		Vector2(-88, 0), Vector2(-46, -12), Vector2(0, -17), Vector2(46, -12), Vector2(88, 0)
	])
	# Palier 2 : ailes d'acier sobres et effilées.
	_wing2 = PackedVector2Array([
		Vector2(-90, -8), Vector2(-124, -26), Vector2(-172, -30), Vector2(-190, -10),
		Vector2(-162, 4), Vector2(-140, 20), Vector2(-110, 22), Vector2(-80, 14),
		Vector2(0, 8),
		Vector2(80, 14), Vector2(110, 22), Vector2(140, 20), Vector2(162, 4),
		Vector2(190, -10), Vector2(172, -30), Vector2(124, -26), Vector2(90, -8)
	])
	_wing2_trim = PackedVector2Array([
		Vector2(-140, 20), Vector2(-162, 4), Vector2(-190, -10), Vector2(-172, -30), Vector2(-124, -26), Vector2(-90, -8),
		Vector2(90, -8), Vector2(124, -26), Vector2(172, -30), Vector2(190, -10), Vector2(162, 4), Vector2(140, 20)
	])
	# Palier 3 : soleil rayonnant derrière la tête (7 rayons).
	_sunburst = PackedVector2Array()
	var sun_rays := 7
	for i in sun_rays * 2:
		var sa := -PI * 0.5 + float(i) * PI / float(sun_rays)
		var rad := 96.0 if i % 2 == 0 else 52.0
		_sunburst.append(Vector2(cos(sa) * rad, sin(sa) * rad - 2.0))
	# Palier 4 : ailes de cristal à pointes multiples.
	_wing4 = PackedVector2Array([
		Vector2(-94, -6), Vector2(-122, -24), Vector2(-148, -52), Vector2(-136, -22),
		Vector2(-190, -36), Vector2(-154, -6), Vector2(-172, 16), Vector2(-140, 12),
		Vector2(-126, 34), Vector2(-104, 20),
		Vector2(0, 12),
		Vector2(104, 20), Vector2(126, 34), Vector2(140, 12), Vector2(172, 16), Vector2(154, -6),
		Vector2(190, -36), Vector2(136, -22), Vector2(148, -52), Vector2(122, -24), Vector2(94, -6)
	])
	_wing4_trim = PackedVector2Array([
		Vector2(-126, 34), Vector2(-140, 12), Vector2(-172, 16), Vector2(-154, -6), Vector2(-190, -36),
		Vector2(-136, -22), Vector2(-148, -52), Vector2(-122, -24), Vector2(-94, -6),
		Vector2(94, -6), Vector2(122, -24), Vector2(148, -52), Vector2(136, -22), Vector2(190, -36),
		Vector2(154, -6), Vector2(172, 16), Vector2(140, 12), Vector2(126, 34)
	])
	# Palier 5 : grandes ailes célestes en croissant.
	_wing5 = PackedVector2Array([
		Vector2(-90, -6), Vector2(-128, -28), Vector2(-166, -48), Vector2(-206, -46), Vector2(-176, -14),
		Vector2(-188, 12), Vector2(-150, 18), Vector2(-124, 34), Vector2(-104, 20), Vector2(0, 12),
		Vector2(104, 20), Vector2(124, 34), Vector2(150, 18), Vector2(188, 12), Vector2(176, -14),
		Vector2(206, -46), Vector2(166, -48), Vector2(128, -28), Vector2(90, -6)
	])
	_wing5_trim = PackedVector2Array([
		Vector2(-150, 18), Vector2(-188, 12), Vector2(-176, -14), Vector2(-206, -46), Vector2(-166, -48),
		Vector2(-128, -28), Vector2(-92, -8), Vector2(92, -8), Vector2(128, -28), Vector2(166, -48),
		Vector2(206, -46), Vector2(176, -14), Vector2(188, 12), Vector2(150, 18)
	])
	_crown_pos = PackedVector2Array([Vector2(0, -62), Vector2(-44, -50), Vector2(44, -50)])
	_jewel = PackedVector2Array([Vector2(0, 2), Vector2(13, 14), Vector2(0, 28), Vector2(-13, 14)])
	_jewel_line = PackedVector2Array([Vector2(0, 2), Vector2(13, 14), Vector2(0, 28), Vector2(-13, 14), Vector2(0, 2)])
	_gem3 = PackedVector2Array([Vector2(0, 4), Vector2(15, 24), Vector2(0, 44), Vector2(-15, 24)])
	_gem3_inner = PackedVector2Array([Vector2(0, 9), Vector2(10, 24), Vector2(0, 39), Vector2(-10, 24)])
	_gem3_line = PackedVector2Array([Vector2(0, 4), Vector2(15, 24), Vector2(0, 44), Vector2(-15, 24), Vector2(0, 4)])
	_star_buf.resize(8)


func _draw_star(ci: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	## Étoile à 4 branches dessinée depuis un tampon préalloué (même forme que IconDraw._sparkle).
	var q := r * 0.24
	_star_buf[0] = Vector2(center.x, center.y - r)
	_star_buf[1] = Vector2(center.x + q, center.y - q)
	_star_buf[2] = Vector2(center.x + r, center.y)
	_star_buf[3] = Vector2(center.x + q, center.y + q)
	_star_buf[4] = Vector2(center.x, center.y + r)
	_star_buf[5] = Vector2(center.x - q, center.y + q)
	_star_buf[6] = Vector2(center.x - r, center.y)
	_star_buf[7] = Vector2(center.x - q, center.y - q)
	ci.draw_colored_polygon(_star_buf, color)


func draw(ci: CanvasItem, origin: Vector2, shake: Vector2, block_scale: float, pal: Dictionary, tier: int, tier_color: Color, orb_time: float, swing_t: float, swing_crit: bool) -> void:
	## Dessine la pioche du palier `tier` (1 à TIER_COUNT) dans `ci`, ancrée sur `origin` (+ `shake`).
	## `tier_color` est la couleur précalculée du palier (VisualTiers.upgrade_color("pickaxe", tier)).
	## `block_scale` met à l'échelle le pivot et la traînée ; `orb_time` anime le repos et les étincelles ;
	## `swing_t` (0 à 1) et `swing_crit` pilotent la frappe.
	var tk := clampi(tier, 1, TIER_COUNT) - 1
	var pcol := tier_color
	# Léger balancement au repos : la pioche respire au lieu de rester figée.
	var rest_angle := -0.38 + sin(orb_time * 1.15) * 0.016
	var hit_angle := 0.72
	var factor := 0.0
	if swing_t < 1.0:
		var t := swing_t
		if t < 0.32:
			factor = smoothstep(0.0, 0.32, t)
		else:
			factor = 1.0 - smoothstep(0.32, 1.0, t)
	var base_pivot := origin + Vector2(252.0, -245.0 + sin(orb_time * 1.15 + 0.8) * 4.0) + shake
	var hit_pivot := origin + Vector2(104.0, -104.0) + shake
	var pivot := base_pivot.lerp(hit_pivot, factor)
	var angle := lerpf(rest_angle, hit_angle, factor)
	var swing_scale := block_scale * 1.02
	if swing_t < 0.58 and swing_t > 0.0:
		var trail_alpha := (1.0 - swing_t / 0.58) * 0.55
		var a0 := rest_angle + PI * 0.5
		var a1 := angle + PI * 0.5
		if a1 > a0 + 0.02:
			var trail_col: Color = pcol.lerp(pal.secondary as Color, 0.3 if tk < 4 else 0.5)
			var arc_r := 176.0 * swing_scale
			ci.draw_arc(pivot, arc_r, a0, a1, 18, Color(trail_col, trail_alpha), 24.0 if swing_crit else 20.0, true)
			if tk >= 1:
				ci.draw_arc(pivot, arc_r + 14.0 * swing_scale, a0, a1, 18, Color(pcol, trail_alpha * 0.55), 6.0, true)
			ci.draw_arc(pivot, arc_r, a0, a1, 18, Color(1, 1, 1, trail_alpha * 0.55), 5.0, true)
			if tk >= 3:
				ci.draw_arc(pivot, arc_r - 12.0 * swing_scale, a0 + 0.12, a1, 14, Color(pal.secondary as Color, trail_alpha * 0.6), 4.0, true)

	ci.draw_set_transform(pivot, angle, Vector2(swing_scale, swing_scale))
	# Matériaux de la pioche selon le palier visuel (couleurs précalculées).
	var mat: Dictionary = _mats[tk]
	var handle_dark: Color = mat.dark
	var handle_mid: Color = mat.mid
	var handle_hi: Color = mat.hi
	var wrap_col: Color = mat.wrap
	var head_outer_col: Color = mat.outer
	var head_inner_col: Color = mat.inner
	var trim_col: Color = mat.trim
	var pulse := 0.5 + 0.5 * sin(orb_time * 2.0 + float(tk) * 0.7)

	# Halo coloré derrière la pioche (absent au palier de bois).
	if tk >= 1:
		ci.draw_circle(Vector2(0, -4), 70.0 + 6.0 * float(tk), Color(pcol, 0.06 + 0.02 * float(tk) + 0.035 * pulse))

	# Silhouette évolutive : ailes et ornements arrière par palier.
	if tk == 1:
		ci.draw_colored_polygon(_wing2, Color(head_outer_col.lerp(pcol, 0.42), 0.97))
		ci.draw_polyline(_wing2_trim, trim_col, 3.0, true)
	elif tk == 2:
		ci.draw_colored_polygon(_sunburst, Color(pcol, 0.84))
	elif tk == 3:
		ci.draw_colored_polygon(_wing4, Color(head_inner_col.lerp(pcol, 0.5), 0.94))
		ci.draw_polyline(_wing4_trim, trim_col, 2.6, true)
	elif tk == 4:
		ci.draw_colored_polygon(_wing5, Color(head_outer_col.lightened(0.08), 0.94))
		ci.draw_polyline(_wing5_trim, trim_col, 3.0, true)
		ci.draw_arc(Vector2(0, -2), 86.0, -PI * 0.92, -PI * 0.08, 24, Color(trim_col, 0.45 + 0.2 * pulse), 4.0, true)

	# Manche, poignée torsadée et liaison sous la tête.
	ci.draw_line(Vector2(0, 8), Vector2(0, 198), handle_dark, 28.0, true)
	ci.draw_line(Vector2(0, 8), Vector2(0, 198), handle_mid, 20.0, true)
	ci.draw_line(Vector2(-4, 24), Vector2(-4, 184), handle_hi, 7.0, true)
	ci.draw_polyline(_grip, wrap_col, 5.0, true)
	if tk == 0:
		ci.draw_polyline(_lash, wrap_col, 6.0, true)
	else:
		ci.draw_colored_polygon(_collar, head_outer_col.lightened(0.18))
	if tk >= 2:
		ci.draw_line(Vector2(7, 78), Vector2(7, 132), Color(pcol, 0.7), 2.5, true)
	if tk >= 3:
		ci.draw_line(Vector2(-8, 82), Vector2(-8, 126), Color(1, 1, 1, 0.28), 2.0, true)
	# Pommeau (bossage sous la tête) évolutif.
	if tk == 0:
		ci.draw_circle(Vector2(0, 24), 15.0, Color("#FFD36A"))
		ci.draw_circle(Vector2(-4, 20), 5.0, Color(1, 1, 1, 0.55))
	elif tk == 1:
		ci.draw_circle(Vector2(0, 24), 16.0, Color("#1C3D49"))
		ci.draw_arc(Vector2(0, 24), 16.0, 0.0, TAU, 24, trim_col, 4.0, true)
		ci.draw_circle(Vector2(0, 24), 7.0, pcol)
	elif tk == 2:
		ci.draw_circle(Vector2(0, 24), 22.0, Color(pcol, 0.22))
		ci.draw_circle(Vector2(0, 24), 16.0, Color("#A9793F"))
		_draw_star(ci, Vector2(0, 24), 13.0, Color("#FFF3C8"))
	elif tk == 3:
		ci.draw_colored_polygon(_gem3, Color("#1D3A78"))
		ci.draw_colored_polygon(_gem3_inner, pcol.lightened(0.2))
		ci.draw_polyline(_gem3_line, trim_col, 3.0, true)
	else:
		ci.draw_circle(Vector2(0, 24), 23.0, Color(pcol, 0.26))
		_draw_star(ci, Vector2(0, 24), 20.0, Color("#FFF3C8"))
		ci.draw_circle(Vector2(0, 24), 10.0, pcol)

	# Tête de pic (géométrie précalculée).
	ci.draw_colored_polygon(_head_outer, head_outer_col)
	ci.draw_colored_polygon(_head_inner, head_inner_col)
	ci.draw_colored_polygon(_head_shine, Color(1, 1, 1, 0.62 if tk <= 2 else 0.5))
	ci.draw_colored_polygon(_head_shade, Color(0.45, 0.56, 0.78, 0.48))
	if tk >= 1:
		ci.draw_polyline(_engrave, Color(trim_col, 0.5), 2.5, true)
	# Raccords visibles des ailes sur la tête (rivets d'acier, éclats de cristal).
	if tk == 1:
		ci.draw_circle(Vector2(-102, 18), 6.0, trim_col)
		ci.draw_circle(Vector2(102, 18), 6.0, trim_col)
	elif tk == 3:
		_draw_star(ci, Vector2(-100, 16), 11.0, Color("#EAF6FF"))
		_draw_star(ci, Vector2(100, 16), 11.0, Color("#EAF6FF"))
	# Reflet du bord et joyau central.
	ci.draw_polyline(_rim, trim_col, 4.0, true)
	var jewel_col: Color = pcol if tk >= 1 else (pal.primary as Color).lightened(0.15)
	if tk >= 2:
		ci.draw_circle(Vector2(0, 14), 22.0 + 2.0 * float(tk), Color(jewel_col, 0.26))
	ci.draw_colored_polygon(_jewel, jewel_col)
	ci.draw_polyline(_jewel_line, Color(1, 1, 1, 0.45), 2.0, true)
	ci.draw_circle(Vector2(-3, 11), 4.0, Color(1, 1, 1, 0.75))

	# Éclats de joyau et couronne d'étoiles des paliers supérieurs.
	if tk == 2:
		_draw_star(ci, Vector2(0, 14), 15.0 + 3.0 * sin(orb_time * 2.8), Color("#FFF2C8", 0.82))
	elif tk == 3:
		ci.draw_line(Vector2(0, 4), Vector2(0, 26), Color(1, 1, 1, 0.3), 2.0, true)
	elif tk == 4:
		_draw_star(ci, Vector2(0, 14), 20.0 + 4.0 * sin(orb_time * 2.6), Color("#FFF3C8", 0.85))
		for i in 3:
			var cp := _crown_pos[i]
			var cs_base := 21.0 if i == 0 else (13.5 if i == 1 else 15.0)
			var cs := cs_base * (0.78 + 0.22 * sin(orb_time * 2.4 + float(i) * 1.3))
			_draw_star(ci, cp, cs, Color("#FFF3C8" if i != 1 else trim_col, 0.95))

	# Étincelles en orbite autour de la tête (1 à 4 selon le palier).
	var orb_n := mini(tk + 1, 4)
	var orb_col: Color = pcol.lightened(0.32)
	if tk == 2:
		orb_col = Color("#FFE6A8").lerp(pcol, 0.3)
	elif tk == 3:
		orb_col = Color("#D6F0FF")
	elif tk >= 4:
		orb_col = Color("#FFF3C8").lerp(pcol, 0.4)
	for i in orb_n:
		var oa := orb_time * (1.7 + 0.1 * float(tk)) + float(i) * TAU / float(orb_n) + float(tk) * 0.6
		var op := Vector2(cos(oa) * (64.0 + 8.0 * float(tk)), sin(oa) * (30.0 + 4.0 * float(tk)) - 6.0)
		var tw := 0.72 + 0.28 * sin(orb_time * 2.6 + float(i) * 1.7)
		_draw_star(ci, op, (5.5 + 1.7 * float(tk)) * tw, Color(orb_col, 0.94))

	# Éclat d'impact au bout du pic.
	if factor > 0.75:
		var ia := (factor - 0.75) / 0.25
		var spark_col := pcol.lightened(0.4) if tk >= 1 else Color(1, 1, 1)
		_draw_star(ci, Vector2(-128, 28), (20.0 + 4.0 * float(tk)) * ia, Color(spark_col, 0.8 * ia))
		if tk >= 1:
			var right_col: Color = (pal.secondary as Color) if tk >= 3 else pcol
			_draw_star(ci, Vector2(128, 28), (13.0 + 3.0 * float(tk)) * ia, Color(right_col, 0.72 * ia))
		if tk >= 4:
			_draw_star(ci, Vector2(0, 14), 26.0 * ia, Color("#FFF3C8", 0.9 * ia))
		if swing_crit:
			_draw_star(ci, Vector2(0, 14), 30.0 * ia, Color("#FFF8E0", 0.95 * ia))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
