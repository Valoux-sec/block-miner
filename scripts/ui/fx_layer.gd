class_name FxLayer
extends Control
## Particules vectorielles, éclats, ondes de choc, faisceaux et nombres flottants.
## Le traitement et le redessin sont suspendus dès qu'aucun effet n'est actif.
## Le dessin est regroupé sans allocation par trame : les éclats, les traînées
## d'étincelles (géométrie antialiasée exacte de draw_line) et les anneaux (géométrie
## antialiasée exacte de draw_arc) tiennent dans des tableaux de triangles réutilisés,
## les têtes d'étincelles et les nœuds des faisceaux dans des MultiMesh de disques.
## Les textes gardent leur tracé natif.

const FONT_NUM = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const FONT_BOLD = preload("res://assets/fonts/Barlow-Bold.ttf")
const MAX_PARTICLES := 120
const MAX_RINGS := 18
const MAX_TEXTS := 24
const MAX_BEAMS := 12
const DISC_SEGMENTS := 64
const FEATHER_SIZE := 1.25
## Un trait antialiasé = 9 quads (corps, 4 bords et 4 coins), comme draw_line.
const SPARK_QUADS := 9
const MAX_QUADS := MAX_PARTICLES * SPARK_QUADS
## Un anneau = 2 arcs (32 et 24 points), chacun en 3 bandes (corps, bords gauche/droit)
## de 2 sommets par point, comme draw_arc antialiasé. 6 sommets par point au total.
const RING_SEG_OUTER := 32
const RING_SEG_INNER := 24
const RING_VERTS := (RING_SEG_OUTER + RING_SEG_INNER) * 6
const RING_TRIS := (RING_SEG_OUTER * 2 - 2) * 3 + (RING_SEG_INNER * 2 - 2) * 3


class _Particle:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var grav := 0.0
	var life := 0.0
	var max_life := 1.0
	var size := 0.0
	var rot := 0.0
	var spin := 0.0
	var color := Color.WHITE
	var shard := false


class _Ring:
	var pos := Vector2.ZERO
	var color := Color.WHITE
	var max_radius := 0.0
	var life := 0.0
	var max_life := 1.0
	var width := 1.0


class _Text:
	var pos := Vector2.ZERO
	var text := ""
	var color := Color.WHITE
	var size := 0
	var crit := false
	var life := 0.0
	var max_life := 1.0
	var vel := Vector2.ZERO


class _Beam:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var color := Color.WHITE
	var life := 0.0
	var max_life := 1.0


var _particles: Array[_Particle] = []
var _pool: Array[_Particle] = []
var _rings: Array[_Ring] = []
var _texts: Array[_Text] = []
var _beams: Array[_Beam] = []
var _flash_life := 0.0
var _flash_max := 0.35
var _flash_color := Color.WHITE
var _flash_strength := 0.35
var _rng := RandomNumberGenerator.new()

# Ressources et tampons de dessin regroupé, réutilisés à chaque trame.
var _disc_mesh: ArrayMesh
var _spark_mm: MultiMesh
var _beam_mm: MultiMesh
var _spark_buf := PackedFloat32Array()
var _beam_buf := PackedFloat32Array()
var _tri_pts := PackedVector2Array()
var _tri_cols := PackedColorArray()
var _tri_idx := PackedInt32Array()
var _ring_pts := PackedVector2Array()
var _ring_cols := PackedColorArray()
var _ring_idx := PackedInt32Array()
var _ring_tpl_pts: Array[PackedVector2Array] = []
var _ring_tpl_offs: Array[PackedVector2Array] = []
var _uv_empty := PackedVector2Array()
var _bones_empty := PackedInt32Array()
var _weights_empty := PackedFloat32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.seed = 445566
	_build_batch_resources()
	set_process(false)


func _build_batch_resources() -> void:
	# Disque unitaire à 64 côtés : même géométrie que draw_circle (éventail de 64 triangles).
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
	_spark_mm = _new_disc_multimesh(MAX_PARTICLES)
	_beam_mm = _new_disc_multimesh(MAX_BEAMS * 2)
	_spark_buf.resize(MAX_PARTICLES * 12)
	_beam_buf.resize(MAX_BEAMS * 2 * 12)
	# Un quad = 2 triangles (0,1,2) et (0,2,3), comme les primitives de draw_line.
	_tri_pts.resize(MAX_QUADS * 4)
	_tri_cols.resize(MAX_QUADS * 4)
	_tri_idx.resize(MAX_QUADS * 6)
	for q in MAX_QUADS:
		var b := q * 4
		var o := q * 6
		_tri_idx[o] = b
		_tri_idx[o + 1] = b + 1
		_tri_idx[o + 2] = b + 2
		_tri_idx[o + 3] = b
		_tri_idx[o + 4] = b + 2
		_tri_idx[o + 5] = b + 3
	_build_ring_buffers()


func _build_ring_buffers() -> void:
	# Géométrie des arcs : points unitaires et directions de miter, calculés une fois.
	for n in [RING_SEG_OUTER, RING_SEG_INNER]:
		var count: int = n
		var pts := PackedVector2Array()
		pts.resize(count)
		for i in count:
			var theta := (float(i) / float(count - 1)) * TAU
			pts[i] = Vector2(cos(theta), sin(theta))
		var dirs := PackedVector2Array()
		dirs.resize(count - 1)
		for i in count - 1:
			var d := (pts[i + 1] - pts[i]).normalized()
			dirs[i] = d
		var first_dir := dirs[0]
		var last_dir := dirs[count - 2]
		var offs := PackedVector2Array()
		offs.resize(count)
		for i in count:
			var seg_dir: Vector2
			var prev_dir: Vector2
			if i == count - 1:
				seg_dir = last_dir
				prev_dir = first_dir
			elif i == 0:
				seg_dir = first_dir
				prev_dir = last_dir
			else:
				seg_dir = dirs[i]
				prev_dir = dirs[i - 1]
			offs[i] = _polyline_offset_clamped(seg_dir, prev_dir)
		_ring_tpl_pts.append(pts)
		_ring_tpl_offs.append(offs)
	# Un emplacement par anneau actif : listes d'indices fixes pour tous les anneaux.
	_ring_pts.resize(MAX_RINGS * RING_VERTS)
	_ring_cols.resize(MAX_RINGS * RING_VERTS)
	_ring_idx.resize(MAX_RINGS * RING_TRIS * 3)
	var w := 0
	for slot in MAX_RINGS:
		var slot_base := slot * RING_VERTS
		var b := slot_base
		for arc in 2:
			var count: int = RING_SEG_OUTER if arc == 0 else RING_SEG_INNER
			var strip_len := count * 2
			for strip in 3:
				var sbase := b + strip * strip_len
				for k in strip_len - 2:
					_ring_idx[w] = sbase + k
					_ring_idx[w + 1] = sbase + k + 1
					_ring_idx[w + 2] = sbase + k + 2
					w += 3
			b += strip_len * 3


## Largeur réduite pour compenser la bande d'antialiasing (identique au moteur).
static func _aa_width(width: float) -> float:
	if width > 0.0:
		if width <= 2.5 + 0.00001:
			return width * 0.5
		elif width <= 5.0 + 0.00001:
			return remap(width, 2.5, 5.0, width * 0.5, width - 0.625)
		return width - 0.625
	return width


## Direction de miter bornée entre deux segments, comme canvas_item_add_polyline.
static func _polyline_offset_clamped(seg_dir: Vector2, prev_dir: Vector2) -> Vector2:
	var bisector := (prev_dir * seg_dir.length() - seg_dir * prev_dir.length()).normalized()
	var angle := atan2(bisector.cross(prev_dir), bisector.dot(prev_dir))
	var sin_angle := sin(angle)
	var length := 1.0
	if not is_zero_approx(sin_angle) and not seg_dir.is_equal_approx(prev_dir):
		length = clampf(1.0 / sin_angle, -3.0, 3.0)
	else:
		bisector = seg_dir.orthogonal()
	if bisector.is_zero_approx():
		bisector = seg_dir.orthogonal()
	return bisector * length


## Écrit un arc antialiasé (3 bandes en éventail, géométrie exacte de draw_arc) dans
## les tableaux d'anneaux, à partir des points et directions unitaires précalculés.
func _emit_ring_arc(base: int, center: Vector2, radius: float, width: float, color: Color, tpl_pts: PackedVector2Array, tpl_offs: PackedVector2Array, count: int) -> void:
	var w := _aa_width(width)
	var border_size := FEATHER_SIZE
	if w >= 0.0 and w < 1.0:
		border_size *= w
	var half_w := w * 0.5
	var trans := Color(color, 0.0)
	var mid_base := base + count * 2
	var side_base := base + count * 4
	for i in count:
		var p := center + tpl_pts[i] * radius
		var base_off := tpl_offs[i]
		var edge := base_off * half_w
		var border := base_off * border_size
		var p_out := p + edge
		var p_in := p - edge
		var o := base + i * 2
		_ring_pts[o] = p_out
		_ring_pts[o + 1] = p_in
		_ring_cols[o] = color
		_ring_cols[o + 1] = color
		o = mid_base + i * 2
		_ring_pts[o] = p_out
		_ring_pts[o + 1] = p_out + border
		_ring_cols[o] = color
		_ring_cols[o + 1] = trans
		o = side_base + i * 2
		_ring_pts[o] = p_in
		_ring_pts[o + 1] = p_in - border
		_ring_cols[o] = color
		_ring_cols[o + 1] = trans


func _new_disc_multimesh(instances: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.mesh = _disc_mesh
	mm.instance_count = instances
	mm.visible_instance_count = 0
	return mm


func _wake() -> void:
	if not is_processing():
		set_process(true)
	queue_redraw()


func _is_idle() -> bool:
	return _particles.is_empty() and _rings.is_empty() and _texts.is_empty() and _beams.is_empty() and _flash_life <= 0.0


func _trim_particles(count: int) -> void:
	var excess := _particles.size() + count - MAX_PARTICLES
	if excess > 0:
		var n_remove := mini(excess, _particles.size())
		for k in n_remove:
			if _pool.size() < MAX_PARTICLES:
				_pool.append(_particles[k])
		for k in n_remove:
			_particles.pop_front()


func _new_particle() -> _Particle:
	if _pool.is_empty():
		return _Particle.new()
	return _pool.pop_back()


func burst(pos: Vector2, colors: Array, count: int = 26, power: float = 1.0) -> void:
	count = mini(count, MAX_PARTICLES)
	_trim_particles(count)
	for i in count:
		var a := _rng.randf_range(0.0, TAU)
		var speed := _rng.randf_range(260.0, 780.0) * power
		var life := _rng.randf_range(0.55, 1.05)
		var p := _new_particle()
		p.pos = pos + Vector2(_rng.randf_range(-24.0, 24.0), _rng.randf_range(-24.0, 24.0))
		p.vel = Vector2(cos(a) * speed, sin(a) * speed - 150.0 * power)
		p.grav = _rng.randf_range(620.0, 1050.0)
		p.life = life
		p.max_life = life
		p.size = _rng.randf_range(8.0, 20.0) * (0.9 + 0.2 * power)
		p.rot = _rng.randf_range(0.0, TAU)
		p.spin = _rng.randf_range(-9.0, 9.0)
		p.color = colors[_rng.randi_range(0, colors.size() - 1)]
		p.shard = true
		_particles.append(p)
	_wake()


func spark_burst(pos: Vector2, color: Color, count: int = 12, power: float = 0.6) -> void:
	count = mini(count, MAX_PARTICLES)
	_trim_particles(count)
	for i in count:
		var a := _rng.randf_range(0.0, TAU)
		var speed := _rng.randf_range(140.0, 430.0) * power
		var life := _rng.randf_range(0.28, 0.56)
		var p := _new_particle()
		p.pos = pos + Vector2(_rng.randf_range(-12.0, 12.0), _rng.randf_range(-12.0, 12.0))
		p.vel = Vector2(cos(a) * speed, sin(a) * speed - 80.0)
		p.grav = _rng.randf_range(140.0, 360.0)
		p.life = life
		p.max_life = life
		p.size = _rng.randf_range(5.0, 11.0) * (0.8 + 0.3 * power)
		p.rot = 0.0
		p.spin = 0.0
		p.color = color.lerp(Color.WHITE, _rng.randf_range(0.0, 0.45))
		p.shard = false
		_particles.append(p)
	_wake()


func ring(pos: Vector2, color: Color, max_radius: float = 240.0, duration: float = 0.45, width: float = 10.0) -> void:
	if _rings.size() >= MAX_RINGS:
		_rings.pop_front()
	var r := _Ring.new()
	r.pos = pos
	r.color = color
	r.max_radius = max_radius
	r.life = duration
	r.max_life = duration
	r.width = width
	_rings.append(r)
	_wake()


func floating_text(pos: Vector2, text: String, color: Color, font_size: int = 52, crit: bool = false, rise: float = 115.0) -> void:
	if _texts.size() >= MAX_TEXTS:
		_texts.pop_front()
	var t := _Text.new()
	t.pos = pos
	t.text = text
	t.color = color
	t.size = font_size
	t.crit = crit
	t.life = 0.98
	t.max_life = 0.98
	t.vel = Vector2(_rng.randf_range(-34.0, 34.0), -rise)
	_texts.append(t)
	_wake()


func beam(from: Vector2, to: Vector2, color: Color, duration: float = 0.24) -> void:
	if _beams.size() >= MAX_BEAMS:
		_beams.pop_front()
	var b := _Beam.new()
	b.from = from
	b.to = to
	b.color = color
	b.life = duration
	b.max_life = duration
	_beams.append(b)
	_wake()


func flash(color: Color, duration: float = 0.35, strength: float = 0.35) -> void:
	_flash_color = color
	_flash_life = duration
	_flash_max = duration
	_flash_strength = strength
	_wake()


func clear_all() -> void:
	for p in _particles:
		if _pool.size() < MAX_PARTICLES:
			_pool.append(p)
	_particles.clear()
	_rings.clear()
	_texts.clear()
	_beams.clear()
	_flash_life = 0.0
	queue_redraw()
	set_process(false)


func _process(delta: float) -> void:
	# Les effets vieillissent même quand l'onglet Mine est caché (dessin sauté par le moteur),
	# pour qu'aucune rafale ne soit rejouée en bloc au retour sur la Mine.
	var i := 0
	while i < _particles.size():
		var p := _particles[i]
		var life := p.life - delta
		if life <= 0.0:
			var last := _particles[_particles.size() - 1]
			_particles.pop_back()
			if i < _particles.size():
				_particles[i] = last
			if _pool.size() < MAX_PARTICLES:
				_pool.append(p)
			continue
		p.life = life
		var v := p.vel
		v.y += p.grav * delta
		p.vel = v
		p.pos += v * delta
		p.rot += p.spin * delta
		i += 1
	i = 0
	while i < _rings.size():
		var r := _rings[i]
		var rlife := r.life - delta
		if rlife <= 0.0:
			_rings[i] = _rings[_rings.size() - 1]
			_rings.pop_back()
			continue
		r.life = rlife
		i += 1
	i = 0
	while i < _texts.size():
		var t := _texts[i]
		var tlife := t.life - delta
		if tlife <= 0.0:
			_texts[i] = _texts[_texts.size() - 1]
			_texts.pop_back()
			continue
		t.life = tlife
		var tv := t.vel
		tv.y *= maxf(0.0, 1.0 - delta * 2.2)
		tv.x *= maxf(0.0, 1.0 - delta * 1.6)
		t.vel = tv
		t.pos += tv * delta
		i += 1
	i = 0
	while i < _beams.size():
		var b := _beams[i]
		var blife := b.life - delta
		if blife <= 0.0:
			_beams[i] = _beams[_beams.size() - 1]
			_beams.pop_back()
			continue
		b.life = blife
		i += 1
	if _flash_life > 0.0:
		_flash_life = maxf(0.0, _flash_life - delta)
	if _is_idle():
		set_process(false)
	if is_visible_in_tree():
		queue_redraw()


## Ajoute à la suite de triangles la géométrie antialiasée exacte d'un trait de draw_line
## (corps, quatre bandes de feather et quatre coins). Renvoie l'index du quad suivant.
func _emit_aa_line(q: int, from: Vector2, to: Vector2, color: Color, width: float) -> int:
	var w := _aa_width(width)
	var diff := from - to
	var dir := diff.orthogonal().normalized()
	var t := dir * (w * 0.5)
	var begin_left := from + t
	var begin_right := from - t
	var end_left := to + t
	var end_right := to - t
	var border_size := FEATHER_SIZE
	if w >= 0.0 and w < 1.0:
		border_size *= w
	var border := dir * border_size
	var border2 := diff.normalized() * border_size
	var tr := Color(color, 0.0)
	# Corps.
	var vo := q * 4
	_tri_pts[vo] = begin_left
	_tri_pts[vo + 1] = begin_right
	_tri_pts[vo + 2] = end_right
	_tri_pts[vo + 3] = end_left
	_tri_cols[vo] = color
	_tri_cols[vo + 1] = color
	_tri_cols[vo + 2] = color
	_tri_cols[vo + 3] = color
	q += 1
	# Bord gauche.
	vo = q * 4
	_tri_pts[vo] = begin_left
	_tri_pts[vo + 1] = begin_left + border
	_tri_pts[vo + 2] = end_left + border
	_tri_pts[vo + 3] = end_left
	_tri_cols[vo] = color
	_tri_cols[vo + 1] = tr
	_tri_cols[vo + 2] = tr
	_tri_cols[vo + 3] = color
	q += 1
	# Bord droit.
	vo = q * 4
	_tri_pts[vo] = begin_right
	_tri_pts[vo + 1] = begin_right - border
	_tri_pts[vo + 2] = end_right - border
	_tri_pts[vo + 3] = end_right
	_tri_cols[vo] = color
	_tri_cols[vo + 1] = tr
	_tri_cols[vo + 2] = tr
	_tri_cols[vo + 3] = color
	q += 1
	# Bord du début.
	vo = q * 4
	_tri_pts[vo] = begin_left
	_tri_pts[vo + 1] = begin_left + border2
	_tri_pts[vo + 2] = begin_right + border2
	_tri_pts[vo + 3] = begin_right
	_tri_cols[vo] = color
	_tri_cols[vo + 1] = tr
	_tri_cols[vo + 2] = tr
	_tri_cols[vo + 3] = color
	q += 1
	# Bord de la fin.
	vo = q * 4
	_tri_pts[vo] = end_left
	_tri_pts[vo + 1] = end_left - border2
	_tri_pts[vo + 2] = end_right - border2
	_tri_pts[vo + 3] = end_right
	_tri_cols[vo] = color
	_tri_cols[vo + 1] = tr
	_tri_cols[vo + 2] = tr
	_tri_cols[vo + 3] = color
	q += 1
	# Coin début gauche.
	vo = q * 4
	_tri_pts[vo] = begin_left
	_tri_pts[vo + 1] = begin_left + border2
	_tri_pts[vo + 2] = begin_left + border + border2
	_tri_pts[vo + 3] = begin_left + border
	_tri_cols[vo] = color
	_tri_cols[vo + 1] = tr
	_tri_cols[vo + 2] = tr
	_tri_cols[vo + 3] = tr
	q += 1
	# Coin début droit.
	vo = q * 4
	_tri_pts[vo] = begin_right
	_tri_pts[vo + 1] = begin_right + border2
	_tri_pts[vo + 2] = begin_right - border + border2
	_tri_pts[vo + 3] = begin_right - border
	_tri_cols[vo] = color
	_tri_cols[vo + 1] = tr
	_tri_cols[vo + 2] = tr
	_tri_cols[vo + 3] = tr
	q += 1
	# Coin fin gauche.
	vo = q * 4
	_tri_pts[vo] = end_left
	_tri_pts[vo + 1] = end_left - border2
	_tri_pts[vo + 2] = end_left + border - border2
	_tri_pts[vo + 3] = end_left + border
	_tri_cols[vo] = color
	_tri_cols[vo + 1] = tr
	_tri_cols[vo + 2] = tr
	_tri_cols[vo + 3] = tr
	q += 1
	# Coin fin droit.
	vo = q * 4
	_tri_pts[vo] = end_right
	_tri_pts[vo + 1] = end_right - border2
	_tri_pts[vo + 2] = end_right - border - border2
	_tri_pts[vo + 3] = end_right - border
	_tri_cols[vo] = color
	_tri_cols[vo + 1] = tr
	_tri_cols[vo + 2] = tr
	_tri_cols[vo + 3] = tr
	q += 1
	return q


func _draw() -> void:
	# Faisceaux de la Sentinelle : traits natifs (un seul lot), nœuds en MultiMesh.
	var beam_inst := 0
	for b in _beams:
		var a := clampf(b.life / b.max_life, 0.0, 1.0)
		var col := b.color
		draw_line(b.from, b.to, Color(col, a * 0.22), 26.0, true)
		draw_line(b.from, b.to, Color(col.lightened(0.3), a * 0.85), 7.0, true)
		var o := beam_inst * 12
		var radius := 26.0 * (1.0 - a * 0.5)
		var c_to := Color(col, a * 0.55)
		_beam_buf[o] = radius
		_beam_buf[o + 1] = 0.0
		_beam_buf[o + 2] = 0.0
		_beam_buf[o + 3] = b.to.x
		_beam_buf[o + 4] = 0.0
		_beam_buf[o + 5] = radius
		_beam_buf[o + 6] = 0.0
		_beam_buf[o + 7] = b.to.y
		_beam_buf[o + 8] = c_to.r
		_beam_buf[o + 9] = c_to.g
		_beam_buf[o + 10] = c_to.b
		_beam_buf[o + 11] = c_to.a
		beam_inst += 1
		o = beam_inst * 12
		var c_from := Color(col, a * 0.8)
		_beam_buf[o] = 16.0
		_beam_buf[o + 1] = 0.0
		_beam_buf[o + 2] = 0.0
		_beam_buf[o + 3] = b.from.x
		_beam_buf[o + 4] = 0.0
		_beam_buf[o + 5] = 16.0
		_beam_buf[o + 6] = 0.0
		_beam_buf[o + 7] = b.from.y
		_beam_buf[o + 8] = c_from.r
		_beam_buf[o + 9] = c_from.g
		_beam_buf[o + 10] = c_from.b
		_beam_buf[o + 11] = c_from.a
		beam_inst += 1
	if beam_inst > 0:
		_beam_mm.visible_instance_count = beam_inst
		_beam_mm.buffer = _beam_buf
		draw_multimesh(_beam_mm, null)

	# Ondes de choc : un seul tableau de triangles pour tous les anneaux.
	var ring_slots := 0
	for r in _rings:
		var k := 1.0 - clampf(r.life / r.max_life, 0.0, 1.0)
		var radius := r.max_radius * (1.0 - pow(1.0 - k, 2.6))
		# Rayon nul à la naissance : draw_arc ne dessinait rien, on n'émet pas d'arc.
		if radius <= 0.0:
			continue
		var alpha := (1.0 - k) * 0.78
		var slot_base := ring_slots * RING_VERTS
		_emit_ring_arc(slot_base, r.pos, radius, r.width * (1.0 - 0.55 * k), Color(r.color, alpha), _ring_tpl_pts[0], _ring_tpl_offs[0], RING_SEG_OUTER)
		_emit_ring_arc(slot_base + RING_SEG_OUTER * 6, r.pos, radius * 0.93, maxf(1.5, r.width * 0.25), Color(r.color.lightened(0.55), alpha * 0.4), _ring_tpl_pts[1], _ring_tpl_offs[1], RING_SEG_INNER)
		ring_slots += 1
	if ring_slots > 0:
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(), _ring_idx, _ring_pts, _ring_cols,
			_uv_empty, _bones_empty, _weights_empty, RID(), ring_slots * RING_TRIS
		)

	# Éclats et traînées d'étincelles : un seul tableau de triangles par trame.
	var q := 0
	var spark_inst := 0
	for p in _particles:
		var life_k := clampf(p.life / p.max_life, 0.0, 1.0)
		var col := p.color
		var sz := p.size * (0.55 + 0.45 * life_k)
		if p.shard:
			var rot := p.rot
			var dir_x := Vector2(cos(rot), sin(rot))
			var dir_y := Vector2(-dir_x.y, dir_x.x)
			var pos := p.pos
			# Ordre [droite, haut, gauche, bas] : la diagonale droite-gauche est celle de
			# Geometry2D.triangulate_polygon utilisé par draw_polygon.
			var vo := q * 4
			_tri_pts[vo] = pos + dir_x * (sz * 0.72)
			_tri_pts[vo + 1] = pos + dir_y * (-sz * 1.35)
			_tri_pts[vo + 2] = pos + dir_x * (-sz * 0.72)
			_tri_pts[vo + 3] = pos + dir_y * (sz * 1.35)
			var base_a := clampf(life_k * 1.5, 0.0, 1.0)
			_tri_cols[vo] = Color(col.lerp(Color.WHITE, 0.2), base_a)
			_tri_cols[vo + 1] = Color(col.lightened(0.5), clampf(life_k * 1.15, 0.0, 0.9))
			_tri_cols[vo + 2] = Color(col.lerp(Color.BLACK, 0.12), base_a)
			_tri_cols[vo + 3] = Color(col, base_a)
			q += 1
		else:
			var dir := p.vel.normalized()
			q = _emit_aa_line(q, p.pos - dir * sz * 2.2, p.pos, Color(col, life_k * 0.75), sz * 0.55)
			var o := spark_inst * 12
			var rad := sz * 0.42
			var c_head := Color(col.lightened(0.2), clampf(life_k * 1.6, 0.0, 1.0))
			_spark_buf[o] = rad
			_spark_buf[o + 1] = 0.0
			_spark_buf[o + 2] = 0.0
			_spark_buf[o + 3] = p.pos.x
			_spark_buf[o + 4] = 0.0
			_spark_buf[o + 5] = rad
			_spark_buf[o + 6] = 0.0
			_spark_buf[o + 7] = p.pos.y
			_spark_buf[o + 8] = c_head.r
			_spark_buf[o + 9] = c_head.g
			_spark_buf[o + 10] = c_head.b
			_spark_buf[o + 11] = c_head.a
			spark_inst += 1
	if q > 0:
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(), _tri_idx, _tri_pts, _tri_cols,
			_uv_empty, _bones_empty, _weights_empty, RID(), q * 2
		)
	if spark_inst > 0:
		_spark_mm.visible_instance_count = spark_inst
		_spark_mm.buffer = _spark_buf
		draw_multimesh(_spark_mm, null)

	# Nombres flottants.
	for t in _texts:
		var life_k := clampf(t.life / t.max_life, 0.0, 1.0)
		var elapsed := 1.0 - life_k
		var pop := 1.0 + 0.22 * sin(clampf(elapsed * 6.0, 0.0, 1.0) * PI)
		var fsize := t.size
		if t.crit:
			fsize = int(round(fsize * 1.16))
		var col := t.color
		col.a = clampf(life_k * 2.4, 0.0, 1.0)
		var font: Font = FONT_BOLD if t.crit else FONT_NUM
		draw_set_transform(t.pos, 0.0, Vector2(pop, pop))
		draw_string_outline(font, Vector2(-320, 0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 640, fsize, 14, Color(0.02, 0.035, 0.09, 0.88 * col.a))
		draw_string(font, Vector2(-320, 0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 640, fsize, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Flash plein écran.
	if _flash_life > 0.0:
		var alpha := (_flash_life / _flash_max) * _flash_strength
		draw_rect(Rect2(Vector2.ZERO, size), Color(_flash_color, alpha))
