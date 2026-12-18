class_name AuroreBackground
extends Control
## Décor vectoriel HD : ciel d'aurore animé, cristaux géants, reliefs et poussières lumineuses.
## Le dessin est réparti en calques : rayons de Ruée, décor fixe (gardé en cache tant que la
## palette, l'énergie ou la géométrie ne changent pas) et particules animées. Les poussières et
## les étoiles sont regroupées en un appel MultiMesh par groupe, les éclats et les rayons en un
## tableau de triangles, les traits antialiasés en une multiligne. Le shader du ciel, opaque, est
## dessiné dessous : les calques vectoriels (reliefs, cristaux, poussières, rayons) restent visibles.

const SHADER = preload("res://assets/shaders/aurora_bg.gdshader")
const DISC_SEGMENTS := 64
const GOLD_COUNT := 16
const CONST_GROUPS := 2
const CONST_STARS := 4
const CROWN_RAYS := 14
const RAY_COUNT := 16
const SAT_COUNT := 3
# Redessin des poussières : ~22 Hz (au lieu de 30 Hz), assez fluide pour une dérive lente.
const FX_REDRAW_INTERVAL := 0.045


class _BgLayer extends Control:
	## Calque de dessin : appelle la fonction de peinture du décor sur son propre CanvasItem.
	var paint: Callable

	func _draw() -> void:
		paint.call(self)


var biome_idx := 0
var hud_height := UiKit.HUD_HEIGHT
var nav_height := UiKit.NAV_HEIGHT
var target_energy := 0.0
var energy := 0.0
var aurore_tier := 1
var fortune_tier := 1
var _aurore_smooth := 1.0
var _fortune_smooth := 1.0
var _target_aurore := 1.0
var _target_fortune := 1.0
var _time := 0.0
var _animating := true
var _redraw_wait := 0.0
var _palette_moving := false
var _shader_dirty := true
var _shader_rect: ColorRect
var _mat: ShaderMaterial
var _rays_layer: _BgLayer
var _static_layer: _BgLayer
var _fx_layer: _BgLayer
var _fade_layer: _BgLayer
var _rays_drawn := false
var _static_dirty := false
var _motes: Array = []
var _gold_motes: Array = []
var _cur := {
	"bg_top": Color("#061226"), "bg_bottom": Color("#102B45"), "primary": Color("#5FF3E0"),
	"secondary": Color("#FFD36A"), "glow": Color("#3EC7FF"), "ground": Color("#040914"), "deep": Color("#0B1B33")
}
var _target := _cur.duplicate()

# Géométrie précalculée (taille d'écran).
var _geo_w := 0.0
var _geo_h := 0.0
var _geo_hud := -1.0
var _geo_nav := -1.0
var _u := 1.0
var _block_y := 0.0
var _ridges: Array = []
var _top_polys: Array = []
var _spires: Array = []
var _hanging: Array = []
var _shard_specs: Array = []
var _constellations: Array = []
var _palette_cache: Dictionary = {}

# Dessin regroupé : disque unitaire à 64 côtés (même géométrie que draw_circle) en MultiMesh,
# tableaux de triangles pour les éclats et rayons, tampons réutilisés sans allocation par trame.
var _disc_mesh: ArrayMesh
var _motes_mm: MultiMesh
var _gold_mm: MultiMesh
var _star_mms: Array = []
var _motes_buf := PackedFloat32Array()
var _gold_buf := PackedFloat32Array()
# Tampon réutilisé pour chaque groupe d'étoiles (affecter MultiMesh.buffer copie les valeurs).
var _star_buf := PackedFloat32Array()
var _mote_src := PackedInt32Array()
var _mote_rmul := PackedFloat32Array()
var _mote_amul := PackedFloat32Array()
var _ray_pts := PackedVector2Array()
var _ray_cols := PackedColorArray()
var _ray_idx := PackedInt32Array()
var _shard_pts := PackedVector2Array()
var _shard_cols := PackedColorArray()
var _shard_idx := PackedInt32Array()
var _const_line_pts: Array = []
var _const_line_cols := PackedColorArray()
var _crown_pts := PackedVector2Array()
var _crown_cols := PackedColorArray()
var _fade_pts := PackedVector2Array()
var _uv_empty := PackedVector2Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_batch_resources()
	_build_motes()
	_build_layers()
	_apply_palette()
	resized.connect(refresh_geometry)
	set_process(true)


func _build_batch_resources() -> void:
	# Disque unitaire : 64 triangles en éventail, comme le tracé natif de draw_circle.
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	pts.append(Vector3.ZERO)
	cols.append(Color.WHITE)
	for i in DISC_SEGMENTS:
		var a := float(i) * TAU / float(DISC_SEGMENTS)
		pts.append(Vector3(cos(a), sin(a), 0.0))
		cols.append(Color.WHITE)
	for i in DISC_SEGMENTS:
		idx.append(0)
		idx.append(1 + i)
		idx.append(1 + (i + 1) % DISC_SEGMENTS)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	_disc_mesh = ArrayMesh.new()
	_disc_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for i in CONST_GROUPS:
		_star_mms.append(_new_disc_multimesh(CONST_STARS * 2))
	_gold_mm = _new_disc_multimesh(GOLD_COUNT * 2)
	_gold_mm.visible_instance_count = 0
	_gold_buf.resize(GOLD_COUNT * 2 * 12)
	_star_buf.resize(CONST_STARS * 2 * 12)
	# Rayons de Ruée : un seul tableau de triangles (3 sommets par rayon).
	_ray_pts.resize(RAY_COUNT * 3)
	_ray_cols.resize(RAY_COUNT * 3)
	_ray_idx.resize(RAY_COUNT * 3)
	for i in RAY_COUNT * 3:
		_ray_idx[i] = i
	# Couronne solaire : une multiligne de 14 traits.
	_crown_pts.resize(CROWN_RAYS * 2)
	_crown_cols.resize(CROWN_RAYS)
	# Constellations : une multiligne de 3 traits par groupe.
	_const_line_cols.resize(CONST_STARS - 1)


func _new_disc_multimesh(instances: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.mesh = _disc_mesh
	mm.instance_count = instances
	return mm


func _build_motes() -> void:
	_motes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77123
	for i in 30:
		_motes.append({
			"x": rng.randf_range(0.03, 0.97), "y": rng.randf_range(0.1, 0.95),
			"speed": rng.randf_range(0.012, 0.04), "drift": rng.randf_range(0.004, 0.018),
			"phase": rng.randf_range(0.0, TAU), "size": rng.randf_range(3.0, 8.5),
			"alt": rng.randf() > 0.55, "twinkle": rng.randf_range(0.8, 2.2)
		})
	_gold_motes.clear()
	var grng := RandomNumberGenerator.new()
	grng.seed = 99231
	for i in GOLD_COUNT:
		var gx := grng.randf_range(0.06, 0.94)
		_gold_motes.append({
			"x": gx, "y": grng.randf_range(0.06, 0.94),
			"speed": grng.randf_range(0.018, 0.052), "drift": grng.randf_range(0.006, 0.02),
			"phase": grng.randf_range(0.0, TAU), "size": grng.randf_range(3.5, 7.5),
			"twinkle": grng.randf_range(1.0, 2.6), "cut": 1.0
		})
	for g in _gold_motes:
		g.cut = _hash01(int(float(g.x) * 997.0), 17)
	# Instances de disques pour les poussières : cœur puis halo, dans l'ordre de dessin.
	_mote_src.clear()
	_mote_rmul.clear()
	_mote_amul.clear()
	for i in _motes.size():
		var m: Dictionary = _motes[i]
		_mote_src.append(i)
		_mote_rmul.append(1.0)
		_mote_amul.append(1.0)
		if bool(m.alt):
			_mote_src.append(i)
			_mote_rmul.append(2.6)
			_mote_amul.append(0.14)
	_motes_mm = _new_disc_multimesh(_mote_src.size())
	_motes_buf.resize(_mote_src.size() * 12)


func _build_layers() -> void:
	# Le shader du ciel est opaque : il est ajouté en premier pour rester sous les calques
	# vectoriels, qui seraient sinon entièrement masqués.
	_shader_rect = ColorRect.new()
	_shader_rect.color = Color.WHITE
	_shader_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_shader_rect.material = _mat
	add_child(_shader_rect)
	_shader_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rays_layer = _add_layer(_paint_rays)
	_static_layer = _add_layer(_paint_static)
	_fx_layer = _add_layer(_paint_dynamic)
	_fade_layer = _add_layer(_paint_fade)


func _add_layer(paint: Callable) -> _BgLayer:
	var layer := _BgLayer.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.paint = paint
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer


func _dirty_layers(immediate: bool = true) -> void:
	## Repeint tout de suite les calques (changement ponctuel ou animation arrêtée). Pendant un
	## changement progressif (palette, énergie, palier), les calques attendent le prochain
	## créneau de redessin des poussières (FX_REDRAW_INTERVAL) pour ne pas multiplier les
	## repeintures.
	if immediate or not is_processing():
		if _rays_layer != null:
			_rays_layer.queue_redraw()
		if _fx_layer != null:
			_fx_layer.queue_redraw()
		if _static_layer != null:
			_static_dirty = false
			_static_layer.queue_redraw()
		if _fade_layer != null:
			_fade_layer.queue_redraw()
	else:
		_static_dirty = true


func _palette(idx: int) -> Dictionary:
	if _palette_cache.has(idx):
		return _palette_cache[idx]
	var raw: Dictionary = GameData.biome(idx).colors
	var out := {}
	for key in raw.keys():
		out[key] = Color(String(raw[key]))
	_palette_cache[idx] = out
	return out


func set_biome(idx: int, instant: bool = false) -> void:
	biome_idx = clampi(idx, 0, GameData.BIOMES.size() - 1)
	_target = _palette(biome_idx)
	if instant:
		_cur = _target.duplicate()
	_palette_moving = not instant
	_shader_dirty = true
	if instant or not _animating:
		_apply_palette()


func set_energy(value: float) -> void:
	var v := clampf(value, 0.0, 1.0)
	if is_equal_approx(v, target_energy):
		return
	target_energy = v


func set_visual_tiers(p_aurore: int, p_fortune: int, instant: bool = false) -> void:
	var na := clampi(p_aurore, 1, VisualTiers.MAX_TIER)
	var nf := clampi(p_fortune, 1, VisualTiers.MAX_TIER)
	if na == aurore_tier and nf == fortune_tier and not instant:
		return
	aurore_tier = na
	fortune_tier = nf
	_target_aurore = float(aurore_tier)
	_target_fortune = float(fortune_tier)
	if instant:
		_aurore_smooth = _target_aurore
		_fortune_smooth = _target_fortune
	_shader_dirty = true
	if instant or not _animating:
		_apply_palette()


func _set_animated_layers_visible(on: bool) -> void:
	if _rays_layer != null:
		_rays_layer.visible = on
	if _fx_layer != null:
		_fx_layer.visible = on


func set_animating(active: bool) -> void:
	## Hors onglet Mine : le script s'arrête, le temps du shader reste figé et les calques
	## animés (rayons, poussières, décor d'aurore, poussière dorée) sont masqués. Le décor
	## fixe et le voile de bas restent visibles.
	if _animating == active:
		return
	_animating = active
	if active:
		_set_animated_layers_visible(true)
		_redraw_wait = 0.0
		set_process(true)
		_dirty_layers()
	else:
		set_process(false)
		_set_animated_layers_visible(false)
		# Applique et repeint l'état courant avant de geler : une transition de palette ou de
		# palier en cours ne laisse pas le décor fixe en retard sur le shader.
		_apply_palette()


func _apply_palette(immediate: bool = true) -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("color_top", _cur.bg_top)
	_mat.set_shader_parameter("color_bottom", _cur.bg_bottom)
	_mat.set_shader_parameter("accent_a", _cur.primary)
	_mat.set_shader_parameter("accent_b", _cur.secondary)
	_mat.set_shader_parameter("energy", energy)
	_mat.set_shader_parameter("tier", clampf(_aurore_smooth - 1.0, 0.0, 4.0))
	_mat.set_shader_parameter("shader_time", _time)
	_shader_dirty = false
	_dirty_layers(immediate)


func _process(delta: float) -> void:
	_time += delta
	if _mat != null:
		_mat.set_shader_parameter("shader_time", _time)
	var dirty := false
	if not is_equal_approx(energy, target_energy):
		energy = lerpf(energy, target_energy, clampf(delta * 4.0, 0.0, 1.0))
		if absf(energy - target_energy) < 0.001:
			energy = target_energy
		dirty = true
	if not is_equal_approx(_aurore_smooth, _target_aurore):
		_aurore_smooth = lerpf(_aurore_smooth, _target_aurore, clampf(delta * 2.2, 0.0, 1.0))
		if absf(_aurore_smooth - _target_aurore) < 0.001:
			_aurore_smooth = _target_aurore
		dirty = true
	if not is_equal_approx(_fortune_smooth, _target_fortune):
		_fortune_smooth = lerpf(_fortune_smooth, _target_fortune, clampf(delta * 2.2, 0.0, 1.0))
		if absf(_fortune_smooth - _target_fortune) < 0.001:
			_fortune_smooth = _target_fortune
		dirty = true
	if _palette_moving:
		var k := clampf(delta * 4.5, 0.0, 1.5)
		var still := true
		for key in _cur.keys():
			var c: Color = _cur[key]
			var t: Color = _target[key]
			c = c.lerp(t, minf(k, 1.0))
			if absf(c.r - t.r) > 0.0015 or absf(c.g - t.g) > 0.0015 or absf(c.b - t.b) > 0.0015:
				still = false
			else:
				c = t
			_cur[key] = c
		if still:
			_palette_moving = false
		dirty = true
	if dirty or _shader_dirty:
		_apply_palette(false)
	for m in _motes:
		m.y -= float(m.speed) * delta
		m.x += sin(_time * 0.35 + float(m.phase)) * float(m.drift) * delta
		if float(m.y) < -0.03:
			m.y = 1.03
			m.x = fposmod(float(m.x) + 0.37, 1.0)
		if float(m.x) < -0.02:
			m.x = 1.02
		elif float(m.x) > 1.02:
			m.x = -0.02
	for g in _gold_motes:
		g.y -= float(g.speed) * delta
		g.x += sin(_time * 0.42 + float(g.phase)) * float(g.drift) * delta
		if float(g.y) < -0.03:
			g.y = 1.03
			g.x = fposmod(float(g.x) + 0.41, 1.0)
		if float(g.x) < -0.02:
			g.x = 1.02
		elif float(g.x) > 1.02:
			g.x = -0.02
	# Les particules (dérive lente) se redessinent à ~22 Hz ; le décor fixe reste en cache
	# et le shader du ciel reste à 60+.
	_redraw_wait += delta
	if _redraw_wait >= FX_REDRAW_INTERVAL:
		_redraw_wait -= FX_REDRAW_INTERVAL
		_fx_layer.queue_redraw()
		if _static_dirty:
			_static_dirty = false
			_static_layer.queue_redraw()
			_fade_layer.queue_redraw()
		if energy > 0.015 or _rays_drawn:
			_rays_layer.queue_redraw()


func _hash01(i: int, salt: int) -> float:
	return fposmod(sin(float(i * 131 + salt * 311)) * 43758.5453, 1.0)


func _ridge_points(w: float, h: float, base_y: float, amp: float, step: float, salt: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(Vector2(-60.0, h + 60.0))
	var n := int(ceil((w + 120.0) / step))
	for i in n + 1:
		var x := -60.0 + float(i) * step
		var a := _hash01(i, salt)
		var b := _hash01(i / 2, salt + 5)
		var peak := lerpf(-0.35, 1.0, a) * amp + b * amp * 0.4
		var y := base_y - peak
		pts.append(Vector2(x, y))
	pts.append(Vector2(w + 60.0, h + 60.0))
	return pts


func _make_spire(base: Vector2, w: float, h: float, lean: float, alpha: float, front: bool) -> Dictionary:
	var tip := base + Vector2(lean, -h)
	var l_sh := base + Vector2(-w * 0.42, -h * 0.68)
	var r_sh := base + Vector2(w * 0.42, -h * 0.68)
	var l_base := base + Vector2(-w * 0.5, 0.0)
	var r_base := base + Vector2(w * 0.5, 0.0)
	var mid := base + Vector2(lean * 0.25, -h * 0.5)
	return {
		"base": base, "w": w, "h": h, "alpha": alpha, "front": front,
		"glow_pos": base + Vector2(0.0, -h * 0.18), "glow_r": w * 0.85,
		"body": PackedVector2Array([l_base, l_sh, tip, r_sh, r_base]),
		"left": PackedVector2Array([l_base, l_sh, tip, mid]),
		"right": PackedVector2Array([r_base, r_sh, tip, mid]),
		"outline": PackedVector2Array([l_base, l_sh, tip, r_sh, r_base]),
		"tip": tip, "mid": mid, "l_sh": l_sh,
		"glint_pos": tip + Vector2(0.0, h * 0.035), "glint_r": maxf(3.0, w * 0.035)
	}


func _make_hanging(base: Vector2, w: float, h: float, alpha: float) -> Dictionary:
	var tip := base + Vector2(w * 0.08, h)
	return {
		"alpha": alpha,
		"body": PackedVector2Array([
			base + Vector2(-w * 0.5, 0), base + Vector2(w * 0.5, 0),
			tip + Vector2(w * 0.35, -h * 0.2), tip, tip + Vector2(-w * 0.38, -h * 0.22)
		]),
		"hl": PackedVector2Array([base + Vector2(-w * 0.5, 0), base + Vector2(0, 0), tip]),
		"edge": PackedVector2Array([base + Vector2(-w * 0.5, 0), tip, base + Vector2(w * 0.5, 0)])
	}


func _rebuild_geometry(w: float, h: float) -> void:
	_geo_w = w
	_geo_h = h
	_geo_hud = hud_height
	_geo_nav = nav_height
	_u = w / 1080.0
	_block_y = _compute_block_y(h)
	_ridges = [
		_ridge_points(w, h, h * 0.74, h * 0.085, w * 0.11, 3),
		_ridge_points(w, h, h * 0.83, h * 0.075, w * 0.09, 11),
		_ridge_points(w, h, h * 0.93, h * 0.03, w * 0.075, 23),
	]
	_top_polys = [
		PackedVector2Array([
			Vector2(0, 0), Vector2(w * 0.42, 0), Vector2(w * 0.34, h * 0.055),
			Vector2(w * 0.27, h * 0.035), Vector2(w * 0.21, h * 0.085),
			Vector2(w * 0.14, h * 0.06), Vector2(w * 0.07, h * 0.12), Vector2(0, h * 0.10)
		]),
		PackedVector2Array([
			Vector2(w, 0), Vector2(w * 0.58, 0), Vector2(w * 0.65, h * 0.05),
			Vector2(w * 0.72, h * 0.032), Vector2(w * 0.79, h * 0.08),
			Vector2(w * 0.86, h * 0.055), Vector2(w * 0.93, h * 0.115), Vector2(w, h * 0.095)
		]),
	]
	_spires = [
		_make_spire(Vector2(w * 0.33, h * 0.80), w * 0.055, h * 0.14, w * 0.012, 0.34, false),
		_make_spire(Vector2(w * 0.67, h * 0.82), w * 0.065, h * 0.16, -w * 0.012, 0.32, false),
		_make_spire(Vector2(w * 0.055, h * 0.77), w * 0.17, h * 0.40, w * 0.045, 0.62, true),
		_make_spire(Vector2(w * 0.155, h * 0.87), w * 0.13, h * 0.29, -w * 0.03, 0.74, true),
		_make_spire(Vector2(w * 0.26, h * 0.94), w * 0.075, h * 0.16, w * 0.02, 0.58, true),
		_make_spire(Vector2(w * 0.945, h * 0.78), w * 0.18, h * 0.42, -w * 0.05, 0.64, true),
		_make_spire(Vector2(w * 0.845, h * 0.88), w * 0.135, h * 0.31, w * 0.035, 0.76, true),
		_make_spire(Vector2(w * 0.735, h * 0.945), w * 0.08, h * 0.17, -w * 0.02, 0.58, true),
	]
	_hanging = [
		_make_hanging(Vector2(w * 0.09, h * 0.105), w * 0.035, h * 0.065, 0.46),
		_make_hanging(Vector2(w * 0.25, h * 0.052), w * 0.028, h * 0.047, 0.4),
		_make_hanging(Vector2(w * 0.88, h * 0.10), w * 0.037, h * 0.07, 0.44),
		_make_hanging(Vector2(w * 0.73, h * 0.048), w * 0.028, h * 0.046, 0.38),
	]
	# Éclats flottants du palier d'aurore (positions fixes).
	var cx := w * 0.5
	var cy := _block_y
	_shard_specs.clear()
	for i in 7:
		var bx := w * (0.08 + 0.84 * _hash01(i, 41))
		var by := h * (0.13 + 0.6 * _hash01(i, 43))
		if absf(bx - cx) < 210.0 * _u and absf(by - cy) < 250.0 * _u:
			continue
		_shard_specs.append({
			"bx": bx, "by": by, "s": (8.0 + 9.0 * _hash01(i, 47)) * _u,
			"alt": i % 2 != 0, "phase": float(i)
		})
	_constellations.clear()
	for group_i in CONST_GROUPS:
		var ox := w * (0.12 if group_i == 0 else 0.66)
		var oy := h * (0.15 if group_i == 0 else 0.2)
		var pts: Array[Vector2] = []
		for j in CONST_STARS:
			pts.append(Vector2(
				ox + (float(j) * 46.0 + 28.0 * sin(float(j) * 2.1 + float(group_i))) * _u,
				oy + (float(j % 2) * 42.0 + 14.0 * cos(float(j) * 1.3 + float(group_i) * 2.0)) * _u
			))
		_constellations.append(pts)
	# Tampons de dessin groupé : éclats (2 triangles par losange), constellations, voile bas.
	_const_line_pts.clear()
	for group_i in _constellations.size():
		var cpts: Array = _constellations[group_i]
		var lp := PackedVector2Array()
		for j in cpts.size() - 1:
			lp.append(cpts[j])
			lp.append(cpts[j + 1])
		_const_line_pts.append(lp)
	var n_shards := _shard_specs.size()
	_shard_pts.resize(n_shards * 4)
	_shard_cols.resize(n_shards * 4)
	_shard_idx = PackedInt32Array()
	for i in n_shards:
		var b := i * 4
		_shard_idx.append(b)
		_shard_idx.append(b + 1)
		_shard_idx.append(b + 2)
		_shard_idx.append(b)
		_shard_idx.append(b + 2)
		_shard_idx.append(b + 3)
	_fade_pts = PackedVector2Array([Vector2(0, h * 0.86), Vector2(w, h * 0.86), Vector2(w, h), Vector2(0, h)])


func _ensure_geometry() -> void:
	if _geo_w != size.x or _geo_h != size.y or not is_equal_approx(_geo_hud, hud_height) or not is_equal_approx(_geo_nav, nav_height):
		_rebuild_geometry(size.x, size.y)


func _paint_spire(ci: CanvasItem, sp: Dictionary, accent: Color, deep: Color, glow_color: Color) -> void:
	var alpha: float = sp.alpha
	var front: bool = sp.front
	ci.draw_circle(sp.glow_pos, float(sp.glow_r), Color(glow_color, 0.055 * (1.0 + energy)))
	var body_col := accent.lerp(deep, 0.38 if front else 0.52)
	body_col.a = alpha
	ci.draw_colored_polygon(sp.body, body_col)
	var left_col := accent.lightened(0.34)
	left_col.a = alpha * 0.72
	ci.draw_colored_polygon(sp.left, left_col)
	var right_col := deep.darkened(0.18)
	right_col.a = minf(1.0, alpha * 1.15)
	ci.draw_colored_polygon(sp.right, right_col)
	var line_col := accent.lightened(0.55)
	line_col.a = minf(1.0, alpha + 0.16)
	ci.draw_polyline(sp.outline, line_col, 3.0 if front else 2.0, true)
	ci.draw_line(sp.tip, sp.mid, Color(1, 1, 1, 0.24 * alpha), 2.5, true)
	ci.draw_line(sp.l_sh, sp.mid, Color(1, 1, 1, 0.14 * alpha), 2.0, true)
	ci.draw_circle(sp.glint_pos, float(sp.glint_r), Color(1, 1, 1, 0.45 * alpha))


func _paint_hanging(ci: CanvasItem, hc: Dictionary, accent: Color, deep: Color) -> void:
	var alpha: float = hc.alpha
	var col := accent.lerp(deep, 0.42)
	col.a = alpha
	ci.draw_colored_polygon(hc.body, col)
	var hl := accent.lightened(0.4)
	hl.a = alpha * 0.6
	ci.draw_colored_polygon(hc.hl, hl)
	var edge := accent.lightened(0.55)
	edge.a = minf(1.0, alpha + 0.15)
	ci.draw_polyline(hc.edge, edge, 2.0, true)


func _paint_rays(ci: CanvasItem) -> void:
	## Rayons tournants de la Ruée : un seul tableau de 16 triangles.
	if energy <= 0.015:
		_rays_drawn = false
		return
	_ensure_geometry()
	var w := size.x
	var h := size.y
	var cx := w * 0.5
	var cy := _block_y
	var c_primary: Color = _cur.primary
	var c_secondary: Color = _cur.secondary
	var base_a := _time * 0.16
	var pts := _ray_pts
	var cols := _ray_cols
	for i in RAY_COUNT:
		var a := base_a + float(i) * TAU / float(RAY_COUNT)
		var half := 0.045 + 0.025 * sin(_time * 0.8 + float(i) * 1.7)
		var length := h * (0.56 + 0.1 * sin(_time * 0.5 + float(i) * 2.3))
		var col := c_secondary if i % 2 == 0 else c_primary
		col.a = (0.06 + 0.035 * sin(_time * 0.9 + float(i))) * energy
		var o := i * 3
		pts[o + 0] = Vector2(cx, cy)
		pts[o + 1] = Vector2(cx + cos(a - half) * length, cy + sin(a - half) * length * 0.92)
		pts[o + 2] = Vector2(cx + cos(a + half) * length, cy + sin(a + half) * length * 0.92)
		cols[o + 0] = col
		cols[o + 1] = col
		cols[o + 2] = col
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _ray_idx, pts, cols, _uv_empty)
	_rays_drawn = true


func _paint_static(ci: CanvasItem) -> void:
	## Décor fixe : reliefs, cristaux, voûte et sol. Redessiné seulement quand il change
	## (palette, énergie de Ruée, taille ou zones sûres).
	var w := size.x
	var h := size.y
	if w < 10.0 or h < 10.0:
		return
	_ensure_geometry()
	var c_primary: Color = _cur.primary
	var c_secondary: Color = _cur.secondary
	var c_glow: Color = _cur.glow
	var c_ground: Color = _cur.ground
	var c_deep: Color = _cur.deep

	# Reliefs lointains.
	var far_col := c_deep.lerp(c_primary, 0.08)
	far_col.a = 0.58
	ci.draw_colored_polygon(_ridges[0], far_col)
	var mid_col := c_deep.lerp(c_ground, 0.35)
	mid_col.a = 0.82
	ci.draw_colored_polygon(_ridges[1], mid_col)

	# Petits cristaux lointains.
	_paint_spire(ci, _spires[0], c_primary, c_deep, c_glow)
	_paint_spire(ci, _spires[1], c_secondary, c_deep, c_glow)

	# Falaises et voûte supérieure (derrière le HUD).
	var top_rock := c_ground.lerp(c_deep, 0.3)
	top_rock.a = 0.72
	ci.draw_colored_polygon(_top_polys[0], top_rock)
	ci.draw_colored_polygon(_top_polys[1], top_rock)
	# Petits cristaux suspendus.
	for hc in _hanging:
		_paint_hanging(ci, hc, c_primary if hc == _hanging[0] or hc == _hanging[3] else c_secondary, c_deep)

	# Grands cristaux latéraux (premier plan).
	for i in range(2, 8):
		_paint_spire(ci, _spires[i], c_primary if i == 2 or i == 4 or i == 5 or i == 7 else c_secondary, c_deep, c_glow)

	# Sol rocheux.
	var ground_col := c_ground
	ground_col.a = 0.92
	ci.draw_colored_polygon(_ridges[2], ground_col)


func _paint_motes(ci: CanvasItem, w: float, h: float, c_primary: Color, c_secondary: Color) -> void:
	## Poussières lumineuses : cœurs et halos dans un seul MultiMesh de disques.
	var u := w / 1080.0
	var buf := _motes_buf
	var k := 0
	for i in _mote_src.size():
		var m: Dictionary = _motes[_mote_src[i]]
		var col := c_secondary if bool(m.alt) else c_primary
		var tw := 0.45 + 0.35 * sin(_time * float(m.twinkle) + float(m.phase))
		col.a = tw * (0.55 + 0.25 * energy) * _mote_amul[i]
		var r := float(m.size) * u * _mote_rmul[i]
		buf[k + 0] = r
		buf[k + 1] = 0.0
		buf[k + 2] = 0.0
		buf[k + 3] = float(m.x) * w
		buf[k + 4] = 0.0
		buf[k + 5] = r
		buf[k + 6] = 0.0
		buf[k + 7] = float(m.y) * h
		buf[k + 8] = col.r
		buf[k + 9] = col.g
		buf[k + 10] = col.b
		buf[k + 11] = col.a
		k += 12
	_motes_mm.buffer = buf
	ci.draw_multimesh(_motes_mm, null)


func _paint_gold(ci: CanvasItem, w: float, h: float) -> void:
	## Poussière dorée du palier de Fortune : un seul MultiMesh (cœur puis halo par grain).
	var f_fortune := clampf(_fortune_smooth - 1.0, 0.0, 4.0)
	if f_fortune <= 0.05:
		_gold_mm.visible_instance_count = 0
		return
	var u := w / 1080.0
	var fk := f_fortune / 4.0
	var gold_col := Color("#FFD36A").lerp(Color("#FFF3C8"), fk)
	var cutoff := 0.28 + 0.72 * fk
	var g_alpha_mul := 0.2 + 0.5 * fk
	var g_size_mul := (0.8 + 0.5 * fk) * u
	var buf := _gold_buf
	var inst := 0
	for g in _gold_motes:
		if float(g.cut) > cutoff:
			continue
		var tw := 0.5 + 0.5 * sin(_time * float(g.twinkle) + float(g.phase))
		var a := g_alpha_mul * (0.45 + 0.55 * tw)
		var gr := float(g.size) * g_size_mul
		var gx := float(g.x) * w
		var gy := float(g.y) * h
		var o := inst * 12
		buf[o + 0] = gr
		buf[o + 5] = gr
		buf[o + 3] = gx
		buf[o + 7] = gy
		buf[o + 8] = gold_col.r
		buf[o + 9] = gold_col.g
		buf[o + 10] = gold_col.b
		buf[o + 11] = a
		inst += 1
		o = inst * 12
		var gr2 := gr * 2.8
		buf[o + 0] = gr2
		buf[o + 5] = gr2
		buf[o + 3] = gx
		buf[o + 7] = gy
		buf[o + 8] = gold_col.r
		buf[o + 9] = gold_col.g
		buf[o + 10] = gold_col.b
		buf[o + 11] = a * 0.14
		inst += 1
	_gold_mm.visible_instance_count = inst
	_gold_mm.buffer = buf
	ci.draw_multimesh(_gold_mm, null)


func _paint_aurore_decor(ci: CanvasItem, w: float, h: float, aurore_f: float, primary: Color, secondary: Color, glow: Color) -> void:
	if aurore_f < 0.05:
		return
	var cx := w * 0.5
	var cy := _block_y
	var u := _u
	# Palier 2 : éclats de lumière flottants dans le ciel (un seul tableau de triangles).
	var shard_k := clampf(aurore_f, 0.0, 1.0)
	var n_shards := _shard_specs.size()
	if n_shards > 0:
		var pts := _shard_pts
		var cols := _shard_cols
		for i in n_shards:
			var sp: Dictionary = _shard_specs[i]
			var by := float(sp.by) + sin(_time * 0.35 + float(sp.phase) * 1.7) * 14.0 * u
			var bx := float(sp.bx)
			var s := float(sp.s)
			var col := secondary if bool(sp.alt) else primary
			col.a = shard_k * (0.26 + 0.18 * sin(_time * 0.7 + float(sp.phase)))
			var o := i * 4
			pts[o + 0] = Vector2(bx, by - s * 1.7)
			pts[o + 1] = Vector2(bx + s, by)
			pts[o + 2] = Vector2(bx, by + s * 1.7)
			pts[o + 3] = Vector2(bx - s, by)
			cols[o + 0] = col
			cols[o + 1] = col
			cols[o + 2] = col
			cols[o + 3] = col
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _shard_idx, pts, cols, _uv_empty)
	if aurore_f < 0.35:
		return
	# Palier 2 : constellations discrètes dans le ciel (une multiligne et un MultiMesh par groupe).
	var const_k := clampf((aurore_f - 0.35) / 0.65, 0.0, 1.0)
	var line_col := Color(glow, 0.2 * const_k)
	var line_cols := _const_line_cols
	for c in line_cols.size():
		line_cols[c] = line_col
	for group_i in _constellations.size():
		var stars: Array = _constellations[group_i]
		ci.draw_multiline_colors(_const_line_pts[group_i], line_cols, 2.0 * u, true)
		var buf := _star_buf
		var k := 0
		for j in CONST_STARS:
			var p: Vector2 = stars[j]
			var tw := 0.6 + 0.4 * sin(_time * 1.2 + float(j) * 1.9 + float(group_i))
			buf[k + 0] = 9.0 * u
			buf[k + 5] = 9.0 * u
			buf[k + 3] = p.x
			buf[k + 7] = p.y
			buf[k + 8] = glow.r
			buf[k + 9] = glow.g
			buf[k + 10] = glow.b
			buf[k + 11] = 0.12 * const_k * tw
			k += 12
			buf[k + 0] = 4.0 * u
			buf[k + 5] = 4.0 * u
			buf[k + 3] = p.x
			buf[k + 7] = p.y
			buf[k + 8] = secondary.r
			buf[k + 9] = secondary.g
			buf[k + 10] = secondary.b
			buf[k + 11] = 0.62 * const_k * tw
			k += 12
		_star_mms[group_i].buffer = buf
		ci.draw_multimesh(_star_mms[group_i], null)
	if aurore_f < 1.35:
		return
	# Palier 3 : halos orbitaux autour du cristal.
	var halo_k := clampf((aurore_f - 1.35) / 0.65, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_time * 0.9)
	var hc := Vector2(cx, cy)
	ci.draw_arc(hc, 318.0 * u, _time * 0.08, _time * 0.08 + TAU * 0.72, 64, Color(primary, (0.14 + 0.06 * pulse) * halo_k), 5.0 * u, true)
	ci.draw_arc(hc, 362.0 * u, -_time * 0.06, -_time * 0.06 + TAU * 0.55, 64, Color(secondary, (0.11 + 0.05 * pulse) * halo_k), 3.0 * u, true)
	if aurore_f < 2.35:
		return
	# Palier 4 : couronne solaire autour du cristal (une seule multiligne de 14 traits).
	var crown_k := clampf((aurore_f - 2.35) / 0.65, 0.0, 1.0)
	if crown_k > 0.01:
		var r0 := 306.0 * u
		var cpts := _crown_pts
		var ccols := _crown_cols
		for i in CROWN_RAYS:
			var a := _time * 0.06 + float(i) * TAU / float(CROWN_RAYS)
			var r1 := (358.0 + 22.0 * sin(_time * 0.8 + float(i) * 1.3)) * u
			var col := secondary if i % 2 == 0 else primary
			col.a = (0.17 + 0.07 * sin(_time * 1.1 + float(i))) * crown_k
			cpts[i * 2 + 0] = Vector2(cx + cos(a) * r0, cy + sin(a) * r0 * 0.96)
			cpts[i * 2 + 1] = Vector2(cx + cos(a) * r1, cy + sin(a) * r1 * 0.96)
			ccols[i] = col
		ci.draw_multiline_colors(cpts, ccols, 6.0 * u, true)
	if aurore_f < 3.35:
		return
	# Palier 5 : satellites lumineux en orbite autour du cristal.
	var sat_k := clampf((aurore_f - 3.35) / 0.65, 0.0, 1.0)
	for i in SAT_COUNT:
		var a := _time * (0.32 + 0.06 * float(i)) + float(i) * TAU / 3.0
		var rr := (300.0 + 20.0 * float(i % 2)) * u
		var col: Color = secondary if i == 0 else (primary if i == 1 else Color("#FFF3C8"))
		var trail := PackedVector2Array()
		for j in 8:
			var ta := a - float(j) * 0.06
			trail.append(Vector2(cx + cos(ta) * rr, cy + sin(ta) * rr * 0.52))
		ci.draw_polyline(trail, Color(col, 0.22 * sat_k), 4.0 * u, true)
		var p := Vector2(cx + cos(a) * rr, cy + sin(a) * rr * 0.52)
		ci.draw_circle(p, 13.0 * u, Color(col, 0.16 * sat_k))
		ci.draw_circle(p, 6.0 * u, Color(col, 0.9 * sat_k))


func _paint_fade(ci: CanvasItem) -> void:
	## Voile de bas de scène pour la lisibilité de la barre de navigation. Calque fixe,
	## conservé quand les calques animés sont masqués hors onglet Mine.
	var w := size.x
	var h := size.y
	if w < 10.0 or h < 10.0:
		return
	_ensure_geometry()
	var c_ground: Color = _cur.ground
	var fade_top := Color(c_ground, 0.0)
	var fade_bottom := Color(c_ground, 0.6)
	ci.draw_polygon(_fade_pts, PackedColorArray([fade_top, fade_top, fade_bottom, fade_bottom]))


func _paint_dynamic(ci: CanvasItem) -> void:
	## Particules animées : poussières, décor d'aurore et poussière dorée.
	var w := size.x
	var h := size.y
	if w < 10.0 or h < 10.0:
		return
	_ensure_geometry()
	var c_primary: Color = _cur.primary
	var c_secondary: Color = _cur.secondary
	var c_glow: Color = _cur.glow

	# Poussières lumineuses.
	_paint_motes(ci, w, h, c_primary, c_secondary)

	# Décor du palier d'aurore : éclats, constellations, halos, couronne et satellites.
	_paint_aurore_decor(ci, w, h, clampf(_aurore_smooth - 1.0, 0.0, 4.0), c_primary, c_secondary, c_glow)

	# Poussière dorée du palier de Fortune.
	_paint_gold(ci, w, h)


func _compute_block_y(h: float) -> float:
	return float(UiKit.mine_metrics(hud_height, h - hud_height - nav_height).block_y)


func refresh_geometry() -> void:
	## Recalcule le décor (cristal, rayons, ornements) quand les zones sûres ou la taille changent.
	if size.x >= 10.0 and size.y >= 10.0:
		_ensure_geometry()
		_dirty_layers()
