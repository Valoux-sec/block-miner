class_name CrystalBlock
extends Control
## Cristal facetté dessiné en vectoriel : fissures progressives, éclats, aura et animation d'apparition.

var biome_idx := 0
var kind := "normal"
var cycle := 0
var hp_frac := 1.0
var time := 0.0
var appear_t := 1.0
var hit_flash := 0.0
var hit_shake := 0.0
var fortune_tier := 1
var relic_glints := 0
var relic_colors: Array = []
var _verts: PackedVector2Array = PackedVector2Array()
var _cracks: Array = []
var _radius := 150.0

# Caches de palette et de géométrie dérivée.
var _pal_biome := -1
var _pal_kind := ""
var _accent := Color.WHITE
var _accent2 := Color.WHITE
var _glow := Color.WHITE
var _deep := Color.WHITE
var _outline := Color.WHITE
var _is_boss := false
var _is_golden := false
var _core_col := Color.WHITE
# Facettes précalculées : triangles et couleurs par sommet, prêts pour un seul appel de dessin.
var _facet_pts := PackedVector2Array()
var _facet_idx := PackedInt32Array()
var _facet_vcols := PackedColorArray()
var _uv_empty := PackedVector2Array()
var _diamond_buf := PackedVector2Array()
var _sparkle_buf := PackedVector2Array()
var _inner := PackedVector2Array()
var _inner_closed := PackedVector2Array()
var _verts_closed := PackedVector2Array()
var _shadow_pts := PackedVector2Array()
var _idle_draw_wait := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(560, 560)
	size = custom_minimum_size
	_diamond_buf.resize(4)
	_sparkle_buf.resize(8)
	set_process(true)


func set_block(p_biome: int, p_kind: String, p_cycle: int) -> void:
	biome_idx = clampi(p_biome, 0, GameData.BIOMES.size() - 1)
	kind = p_kind
	cycle = p_cycle
	appear_t = 0.0
	hp_frac = 1.0
	hit_flash = 0.0
	hit_shake = 0.0
	_build_geometry()


func set_hp(frac: float) -> void:
	hp_frac = clampf(frac, 0.0, 1.0)


func set_visual_effects(p_fortune_tier: int, p_relic_glints: int, p_relic_colors: Array) -> void:
	fortune_tier = clampi(p_fortune_tier, 1, VisualTiers.MAX_TIER)
	relic_glints = clampi(p_relic_glints, 0, 10)
	relic_colors = p_relic_colors.duplicate()


func hit(strong: bool = false) -> void:
	hit_flash = 1.0 if not strong else 1.35
	hit_shake = 1.0 if not strong else 1.6
	_idle_draw_wait = 0.0
	queue_redraw()


func _hash01(seed: int) -> float:
	return fposmod(sin(float(seed) * 12.9898 + 78.233) * 43758.5453, 1.0)


func _build_geometry() -> void:
	_cracks.clear()
	var r := 148.0
	if kind == "boss":
		r = 162.0
	elif kind == "golden":
		r = 146.0
	_radius = r
	var lean := (_hash01(cycle * 7 + biome_idx * 13) - 0.5) * r * 0.22
	var verts: Array = []
	if kind == "boss":
		verts = [
			Vector2(lean * 0.2, -r * 1.34), Vector2(r * 0.30 + lean * 0.2, -r * 0.98),
			Vector2(r * 0.66 + lean * 0.3, -r * 1.10), Vector2(r * 0.84, -r * 0.44),
			Vector2(r * 1.06 + lean * 0.1, r * 0.06), Vector2(r * 0.68, r * 0.86),
			Vector2(lean * 0.2, r * 1.12), Vector2(-r * 0.68, r * 0.86),
			Vector2(-r * 1.06 + lean * 0.1, r * 0.06), Vector2(-r * 0.84, -r * 0.44),
			Vector2(-r * 0.66 + lean * 0.3, -r * 1.10), Vector2(-r * 0.30 + lean * 0.2, -r * 0.98)
		]
	else:
		var shoulder := 0.50 + (_hash01(cycle * 5 + 3 + biome_idx) - 0.5) * 0.12
		var side_y := 0.02 + (_hash01(cycle * 9 + 1) - 0.5) * r * 0.16
		verts = [
			Vector2(lean, -r * 1.22), Vector2(r * 0.70 + lean * 0.45, -r * shoulder),
			Vector2(r * 0.96 + lean * 0.15, side_y), Vector2(r * 0.60, r * 0.86),
			Vector2(lean * 0.3, r * 1.08), Vector2(-r * 0.60, r * 0.86),
			Vector2(-r * 0.96 + lean * 0.15, side_y), Vector2(-r * 0.70 + lean * 0.45, -r * shoulder)
		]
	_verts = PackedVector2Array(verts)
	# Trois fissures, révélées à mesure que les PV baissent.
	var specs := [
		{"th": 0.70, "a": -0.38, "seed": 11, "n": 5},
		{"th": 0.42, "a": 2.55, "seed": 23, "n": 6},
		{"th": 0.18, "a": 0.85, "seed": 37, "n": 6},
		{"th": 0.08, "a": -2.2, "seed": 51, "n": 5}
	]
	for sp in specs:
		var pts := PackedVector2Array()
		var ang := float(sp.a) + (_hash01(cycle + int(sp.seed)) - 0.5) * 0.35
		var start := Vector2(cos(ang) * r * 1.02, sin(ang) * r * 1.02)
		var end_r := r * 0.18
		var end := Vector2(cos(ang + 0.55) * end_r, sin(ang + 0.55) * end_r - r * 0.06)
		var n := int(sp.n)
		for i in n + 1:
			var k := float(i) / float(n)
			var p := start.lerp(end, k)
			var perp := Vector2(-(end - start).y, (end - start).x).normalized()
			var jitter := (_hash01(cycle * 17 + int(sp.seed) * 31 + i) - 0.5) * r * 0.24 * sin(k * PI)
			pts.append(p + perp * jitter)
		_cracks.append({"th": float(sp.th), "pts": pts})
	# Géométrie dérivée précalculée (évite les allocations par trame).
	var centre := Vector2(0.0, -r * 0.04)
	_inner = PackedVector2Array()
	for v in _verts:
		_inner.append(centre + (v - centre) * 0.40)
	_verts_closed = _closed(_verts)
	_inner_closed = _closed(_inner)
	_shadow_pts = PackedVector2Array()
	for i in 26:
		var ea := float(i) * TAU / 26.0
		_shadow_pts.append(Vector2(cos(ea) * r * 0.96, r * 1.30 + sin(ea) * r * 0.22))
	# Triangles des facettes : [sommet i, sommet suivant, centre], mêmes sommets et même ordre
	# que les polygones d'origine, dessinés en un seul tableau de triangles.
	var nv := _verts.size()
	_facet_pts.resize(nv * 3)
	_facet_idx.resize(nv * 3)
	for i in nv:
		var fo := i * 3
		_facet_pts[fo] = _verts[i]
		_facet_pts[fo + 1] = _verts[(i + 1) % nv]
		_facet_pts[fo + 2] = centre
		_facet_idx[fo] = fo
		_facet_idx[fo + 1] = fo + 1
		_facet_idx[fo + 2] = fo + 2
	_facet_vcols.clear()
	_pal_biome = -1
	_idle_draw_wait = 0.0
	queue_redraw()


func _resolve_palette() -> void:
	if _pal_biome == biome_idx and _pal_kind == kind and not _facet_vcols.is_empty():
		return
	_pal_biome = biome_idx
	_pal_kind = kind
	var palette: Dictionary = GameData.biome(biome_idx).colors
	var accent := Color(String(palette.primary))
	var accent2 := Color(String(palette.secondary))
	var glow := Color(String(palette.glow))
	var deep := Color(String(palette.deep))
	var ground := Color(String(palette.ground))
	var outline := accent.lightened(0.62)
	var is_boss := kind == "boss"
	var is_golden := kind == "golden"
	if is_golden:
		accent = Color("#FFD36A")
		accent2 = Color("#FFB05C")
		glow = Color("#FFD36A")
		deep = Color("#7A4A14")
		outline = Color("#FFF4CC")
	elif is_boss:
		accent = accent.lerp(Color("#FF6B7A"), 0.42)
		accent2 = accent2.lerp(Color("#FF9E7A"), 0.5)
		glow = glow.lerp(Color("#FF7D8A"), 0.45)
		deep = ground.lerp(Color("#2B1035"), 0.55)
		outline = Color("#FFE8EA")
	_accent = accent
	_accent2 = accent2
	_glow = glow
	_deep = deep
	_outline = outline
	_is_boss = is_boss
	_is_golden = is_golden
	_core_col = Color("#FFF6DC") if is_golden else Color(accent2.lerp(Color.WHITE, 0.6), 0.86)
	# Couleurs par sommet des facettes (3 sommets par facette, alpha 0,94 comme avant).
	var n := _verts.size()
	_facet_vcols.clear()
	if n == 8:
		var cols: Array[Color] = [
			accent2.lerp(Color.WHITE, 0.35), accent.lerp(accent2, 0.35), accent.lerp(deep, 0.16),
			accent.lerp(deep, 0.42), accent.lerp(deep, 0.26), accent.lerp(accent2, 0.12),
			accent.lightened(0.18), accent2.lerp(Color.WHITE, 0.46)
		]
		for i in n:
			var fcol: Color = cols[i]
			fcol.a = 0.94
			_facet_vcols.append(fcol)
			_facet_vcols.append(fcol)
			_facet_vcols.append(fcol)
	else:
		for i in n:
			var k := float(i) / float(n)
			var col := accent.lerp(accent2, 0.25 + 0.25 * sin(k * TAU))
			if i % 2 == 0:
				col = col.lightened(0.2)
			else:
				col = col.lerp(deep, 0.26)
			col.a = 0.94
			_facet_vcols.append(col)
			_facet_vcols.append(col)
			_facet_vcols.append(col)


func _process(delta: float) -> void:
	time += delta
	if appear_t < 1.0:
		appear_t = minf(1.0, appear_t + delta / 0.34)
		modulate.a = clampf(appear_t * 2.2, 0.0, 1.0)
	# Les impacts vieillissent aussi hors de l'onglet Mine (sans redessin) :
	# aucun éclat ni secousse en retard n'est rejoué au retour.
	hit_flash = maxf(0.0, hit_flash - delta * 5.2)
	hit_shake = maxf(0.0, hit_shake - delta * 4.6)
	if not is_visible_in_tree():
		return
	# 60 images/s pendant les impacts/apparitions ; scintillement de repos à ~30 Hz.
	if appear_t < 1.0 or hit_flash > 0.0 or hit_shake > 0.0:
		_idle_draw_wait = 0.0
		queue_redraw()
	else:
		_idle_draw_wait += delta
		if _idle_draw_wait >= 0.03:
			_idle_draw_wait = 0.0
			queue_redraw()


func _draw() -> void:
	if _verts.is_empty():
		_build_geometry()
	var c := size * 0.5
	_resolve_palette()
	var accent := _accent
	var accent2 := _accent2
	var glow := _glow
	var deep := _deep
	var outline := _outline
	var is_boss := _is_boss
	var is_golden := _is_golden

	var t := appear_t
	var scale_f := 0.78 + 0.22 * (1.0 - pow(1.0 - t, 3.0)) + 0.055 * sin(t * PI) * (1.0 - t * 0.5)
	var bob := sin(time * 1.55 + float(cycle) * 1.3) * (4.0 if is_boss else 5.5)
	var shake_x := sin(time * 72.0) * hit_shake * 9.0
	draw_set_transform(c + Vector2(shake_x, bob), 0.0, Vector2(scale_f, scale_f))

	# Ombre portée et halo.
	draw_colored_polygon(_shadow_pts, Color(0, 0, 0, 0.38))
	var pulse := 0.5 + 0.5 * sin(time * 1.8)
	draw_circle(Vector2.ZERO, _radius * 1.58, Color(glow, 0.055 + 0.035 * pulse))
	draw_circle(Vector2.ZERO, _radius * 1.18, Color(accent, 0.065 + 0.035 * pulse))

	# Aura dorée et arcs du palier de Fortune.
	var fortune_f := clampf(float(fortune_tier - 1), 0.0, 4.0)
	if fortune_f > 0.05:
		var lucky := Color("#FFD36A").lerp(Color("#FFF3C8"), fortune_f / 4.0)
		var fk := fortune_f / 4.0
		draw_circle(Vector2.ZERO, _radius * (1.42 + 0.06 * fortune_f), Color(lucky, (0.03 + 0.04 * fk) * (0.6 + 0.4 * pulse)))
		if fortune_f >= 0.95:
			var arc_a := 0.2 + 0.14 * fk
			draw_arc(Vector2.ZERO, _radius * 1.36, time * 0.35, time * 0.35 + 2.0, 28, Color(lucky, arc_a), 4.0, true)
			draw_arc(Vector2.ZERO, _radius * 1.36, time * 0.35 + PI, time * 0.35 + PI + 1.3, 20, Color(lucky, arc_a * 0.8), 3.0, true)
		if fortune_f >= 2.9:
			draw_arc(Vector2.ZERO, _radius * 1.52, -time * 0.28, -time * 0.28 + 2.4, 32, Color(lucky, 0.28 + 0.12 * fk), 3.0, true)

	# Éclats de reliques en orbite (un par niveau de relique, 10 max).
	if relic_glints > 0:
		var glint_colors: Array = relic_colors
		for i in relic_glints:
			var a := time * 0.55 + float(i) * TAU / float(relic_glints)
			var gcol: Color = Color("#FFD36A") if glint_colors.is_empty() else glint_colors[i % glint_colors.size()]
			var p := Vector2(cos(a) * _radius * 1.24, sin(a) * _radius * 0.56)
			var gs := 7.5 + 2.0 * sin(time * 2.4 + float(i) * 1.4)
			draw_circle(p, gs * 2.1, Color(gcol, 0.16))
			_draw_diamond(p, gs, gs * 1.5, Color(gcol.lightened(0.2), 0.9))

	# Shards orbitaux du gardien.
	if is_boss:
		for i in 3:
			var a := time * 0.9 + float(i) * TAU / 3.0
			var p := Vector2(cos(a) * _radius * 1.28, sin(a) * _radius * 0.52 - _radius * 0.08)
			var s := 15.0 + 4.0 * sin(time * 2.2 + float(i))
			_draw_diamond(p, s, s * 1.4, Color(accent2, 0.86))

	# Silhouette et facettes.
	var centre := Vector2(0.0, -_radius * 0.04)
	var n := _verts.size()
	draw_colored_polygon(_verts, accent)
	# Facettes précalculées : un seul tableau de triangles, mêmes sommets et couleurs qu'avant.
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _facet_idx, _facet_pts, _facet_vcols, _uv_empty)

	# Table lumineuse interne (polygone précalculé).
	draw_colored_polygon(_inner, Color(accent2.lerp(Color.WHITE, 0.5), 0.20))
	draw_polyline(_inner_closed, Color(1, 1, 1, 0.34), 2.5, true)

	# Éclat central (cœur).
	var core_r := _radius * 0.21
	_draw_sparkle(centre + Vector2(0, -2), core_r, _core_col)
	draw_circle(centre + Vector2(0, -2), core_r * 0.24, Color(1, 1, 1, 0.9))

	# Arêtes.
	draw_polyline(_verts_closed, outline, 4.0, true)
	for i in n:
		if i % 2 == 0:
			draw_line(_verts[i], centre, Color(1, 1, 1, 0.10), 2.0, true)

	# Fissures progressives.
	var damage := 1.0 - hp_frac
	for crack in _cracks:
		if damage >= float(crack.th):
			var pts: PackedVector2Array = crack.pts
			draw_polyline(pts, Color(0.02, 0.03, 0.09, 0.72), 7.5, true)
			draw_polyline(pts, Color(accent2.lightened(0.55), 0.82), 2.4, true)

	# Reflets et scintillements.
	if is_golden:
		for i in 5:
			var a := time * 0.7 + float(i) * 1.31
			var p := Vector2(cos(a) * _radius * (1.02 + 0.18 * sin(a * 2.0)), sin(a * 0.8) * _radius * 0.88)
			var sz := 10.0 + 9.0 * (0.5 + 0.5 * sin(time * 3.0 + float(i) * 2.1))
			_draw_sparkle(p, sz, Color("#FFF3C8"))
	elif is_boss:
		# Runes du gardien.
		draw_arc(Vector2.ZERO, _radius * 1.20, time * 0.4, time * 0.4 + 2.2, 24, Color(accent2, 0.55), 4.0, true)
		draw_arc(Vector2.ZERO, _radius * 1.20, time * 0.4 + PI, time * 0.4 + PI + 2.2, 24, Color(accent2, 0.4), 4.0, true)
	else:
		for i in 3:
			var a := time * 0.5 + float(i) * 2.1 + float(cycle)
			var p := Vector2(cos(a) * _radius * 1.18, sin(a * 1.3) * _radius * 0.95)
			_draw_sparkle(p, 8.0 + 5.0 * sin(time * 2.0 + float(i)), Color(accent2.lightened(0.3), 0.7))
		# Scintillements dorés supplémentaires du palier de Fortune.
		if fortune_f > 0.05:
			var lucky_spark := Color("#FFD36A").lerp(Color("#FFF3C8"), fortune_f / 4.0)
			for i in int(round(fortune_f)) + 1:
				var fa := time * 0.62 + float(i) * TAU / float(int(round(fortune_f)) + 1) + 0.6
				var fp := Vector2(cos(fa) * _radius * (1.30 + 0.05 * fortune_f), sin(fa * 1.2) * _radius * 0.86)
				var fsz := (7.0 + 2.5 * fortune_f) + 5.0 * (0.5 + 0.5 * sin(time * 2.8 + float(i) * 1.9))
				_draw_sparkle(fp, fsz, Color(lucky_spark, 0.55 + 0.1 * fortune_f))

	# Flash d'impact.
	if hit_flash > 0.01:
		draw_colored_polygon(_verts, Color(1, 1, 1, clampf(hit_flash, 0.0, 1.0) * 0.46))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_diamond(center: Vector2, half_w: float, half_h: float, color: Color) -> void:
	## Losange temporaire dessiné depuis un tampon réutilisé (aucune allocation par trame).
	_diamond_buf[0] = Vector2(center.x, center.y - half_h)
	_diamond_buf[1] = Vector2(center.x + half_w, center.y)
	_diamond_buf[2] = Vector2(center.x, center.y + half_h)
	_diamond_buf[3] = Vector2(center.x - half_w, center.y)
	draw_colored_polygon(_diamond_buf, color)


func _draw_sparkle(center: Vector2, r: float, color: Color) -> void:
	## Étoile à 4 branches dessinée depuis un tampon réutilisé (même forme que IconDraw._sparkle).
	var q := r * 0.24
	_sparkle_buf[0] = Vector2(center.x, center.y - r)
	_sparkle_buf[1] = Vector2(center.x + q, center.y - q)
	_sparkle_buf[2] = Vector2(center.x + r, center.y)
	_sparkle_buf[3] = Vector2(center.x + q, center.y + q)
	_sparkle_buf[4] = Vector2(center.x, center.y + r)
	_sparkle_buf[5] = Vector2(center.x - q, center.y + q)
	_sparkle_buf[6] = Vector2(center.x - r, center.y)
	_sparkle_buf[7] = Vector2(center.x - q, center.y - q)
	draw_colored_polygon(_sparkle_buf, color)


func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in p:
		out.append(v)
	if p.size() > 0:
		out.append(p[0])
	return out
