class_name MineView
extends Control
## Scène de minage : cristal, barre de vie, combo, jauge de Ruée, Sentinelle et pioche animée.
## Le dessin de la pioche est délégué à PickaxePainter (module dédié).

const FONT_NUM = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const FONT_BOLD = preload("res://assets/fonts/Barlow-Bold.ttf")
const FONT_SEMI = preload("res://assets/fonts/Barlow-SemiBold.ttf")
const FONT_BODY = preload("res://assets/fonts/Barlow-Medium.ttf")
const HUD_HEIGHT := UiKit.HUD_HEIGHT
const NAV_HEIGHT := UiKit.NAV_HEIGHT


class _MineLayer extends Control:
	## Calque de dessin de MineView : appelle une fonction de peinture sur son CanvasItem.
	var paint: Callable

	func _draw() -> void:
		paint.call(self)


var game_state: Dictionary = {}
var current_time := 0.0
var hud_height := HUD_HEIGHT
var nav_height := NAV_HEIGHT
var block_view: CrystalBlock
var fx: FxLayer
var _weak_label: Label
var _weak_shown := false
var pickaxe: PickaxePainter
var _static_bg_layer: _MineLayer
var _dynamic_layer: _MineLayer
var _static_fg_layer: _MineLayer

var _block_biome := -1
var _block_kind := ""
var _block_cycle := -1
var _block_name := ""
var _block_sig := ""
var _last_event_id := ""
var _hp_shown := 1.0
var _swing_t := 1.0
var _swing_duration := 0.22
var _swing_crit := false
var _shake_power := 0.0
var _combo_pulse := 0.0
var _banner_title := ""
var _banner_sub := ""
var _banner_t := 0.0
var _banner_duration := 2.0
var _banner_color := Color("#FFD36A")
var _banner_queue: Array = []
var _orb_time := 0.0
var _rng := RandomNumberGenerator.new()
var _tiers := {
	"pickaxe": 1, "resonance": 1, "sentinel": 1, "fortune": 1, "aurore": 1,
	"relic_total": 0, "relic_colors": [],
}
var _tier_colors := {
	"pickaxe": Color("#DCE7F8"), "resonance": Color("#FFD36A"),
	"sentinel": Color("#A78BFA"), "fortune": Color("#FFB05C"), "aurore": Color("#5FF3E0"),
}

var _sb_hp_bg: StyleBoxFlat
var _sb_hp_fill: StyleBoxFlat
var _sb_card: StyleBoxFlat
var _sb_sentinel: StyleBoxFlat
var _sb_bar_bg: StyleBoxFlat
var _sb_bar_fill: StyleBoxFlat
var _sb_banner: StyleBoxFlat
var _sb_chip: StyleBoxFlat
var _sb_tut: StyleBoxFlat
var _sb_tut_icon: StyleBoxFlat
var _sb_event: StyleBoxFlat

# Caches de disposition et de palette.
var _palette_biome := -1
var _palette_cache: Dictionary = {}
var _layout_size := Vector2(-1, -1)
var _layout_hud := -1.0
var _layout_nav := -1.0
var _content_cache := Rect2()
var _block_center_cache := Vector2.ZERO
var _block_scale_cache := 1.0
var _combo_cache := Rect2()
var _sentinel_cache := Rect2()
var _orb_cache := Vector2.ZERO
# Caches de textes et de styles dynamiques (évite les formatages et setters par trame).
var _hp_txt_h := -1
var _hp_txt_m := -1
var _hp_txt := ""
var _mult_key := -1
var _mult_txt := ""
var _mult_w := 0.0
var _streak_key := Vector3i(-1, -1, -1)
var _streak_txt := ""
var _pct_key := -1
var _pct_txt := ""
var _pct_w := 0.0
var _fmult_key := -1
var _fmult_txt := ""
var _fmult_w := 0.0
var _fever_left_key := -1
var _fever_left_txt := ""
var _card_border := Color(0, 0, 0, 0)
var _sent_border := Color(0, 0, 0, 0)
var _bar_bg_radius := -1
var _idle_draw_wait := 0.0
var _static_fever := false
var _sent_static_key := Vector3i(-1, -1, -1)
var _static_pulse_active := false
var _had_state := false
# Compteurs de demandes de repeint par calque (vérifient que les calques fixes restent en cache).
var _redraw_static_bg_count := 0
var _redraw_static_fg_count := 0
var _redraw_dynamic_count := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.seed = 13579
	# Ordre de dessin : décor fixe de fond, éléments animés, textes fixes au premier plan,
	# puis le cristal et les effets.
	_static_bg_layer = _add_layer(_paint_static_bg)
	_dynamic_layer = _add_layer(_paint_dynamic)
	_static_fg_layer = _add_layer(_paint_static_fg)
	block_view = CrystalBlock.new()
	add_child(block_view)
	fx = FxLayer.new()
	add_child(fx)
	_weak_label = UiKit.make_label("✦ POINT FAIBLE · ×1,6 ✦", 30, Color("#FFE6A8"), "bold", HORIZONTAL_ALIGNMENT_CENTER)
	_weak_label.custom_minimum_size = Vector2(480.0, 44.0)
	_weak_label.size = Vector2(480.0, 44.0)
	_weak_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_weak_label.add_theme_constant_override("shadow_offset_x", 3)
	_weak_label.add_theme_constant_override("shadow_offset_y", 3)
	_weak_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weak_label.visible = false
	_weak_label.z_index = 4
	add_child(_weak_label)
	_make_styleboxes()
	pickaxe = PickaxePainter.new()
	set_process(true)


func _add_layer(paint: Callable) -> _MineLayer:
	var layer := _MineLayer.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.paint = paint
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer


func _redraw_dynamic() -> void:
	_redraw_dynamic_count += 1
	if _dynamic_layer != null:
		_dynamic_layer.queue_redraw()


func _redraw_static_bg() -> void:
	_redraw_static_bg_count += 1
	if _static_bg_layer != null:
		_static_bg_layer.queue_redraw()


func _redraw_static_fg() -> void:
	_redraw_static_fg_count += 1
	if _static_fg_layer != null:
		_static_fg_layer.queue_redraw()


func _redraw_static() -> void:
	_redraw_static_bg()
	_redraw_static_fg()


func _redraw_all() -> void:
	_redraw_dynamic()
	_redraw_static()


func _make_styleboxes() -> void:
	_sb_hp_bg = StyleBoxFlat.new()
	_sb_hp_bg.bg_color = Color(0.025, 0.045, 0.10, 0.88)
	_sb_hp_bg.set_corner_radius_all(18)
	_sb_hp_bg.set_border_width_all(2)
	_sb_hp_bg.border_color = Color(1, 1, 1, 0.14)
	_sb_hp_fill = StyleBoxFlat.new()
	_sb_hp_fill.set_corner_radius_all(16)
	_sb_hp_fill.set_border_width_all(0)
	_sb_card = StyleBoxFlat.new()
	_sb_card.bg_color = Color(0.03, 0.058, 0.125, 0.86)
	_sb_card.set_corner_radius_all(32)
	_sb_card.set_border_width_all(2)
	_sb_card.shadow_color = Color(0, 0, 0, 0.28)
	_sb_card.shadow_size = 16
	_sb_card.shadow_offset = Vector2(0, 8)
	_sb_sentinel = StyleBoxFlat.new()
	_sb_sentinel.bg_color = Color(0.03, 0.058, 0.125, 0.82)
	_sb_sentinel.set_corner_radius_all(30)
	_sb_sentinel.set_border_width_all(2)
	_sb_sentinel.shadow_color = Color(0, 0, 0, 0.22)
	_sb_sentinel.shadow_size = 12
	_sb_sentinel.shadow_offset = Vector2(0, 6)
	_sb_bar_bg = StyleBoxFlat.new()
	_sb_bar_fill = StyleBoxFlat.new()
	_sb_banner = StyleBoxFlat.new()
	_sb_banner.set_corner_radius_all(30)
	_sb_banner.set_border_width_all(2)
	_sb_banner.shadow_color = Color(0, 0, 0, 0.35)
	_sb_banner.shadow_size = 18
	_sb_banner.shadow_offset = Vector2(0, 8)
	_sb_chip = StyleBoxFlat.new()
	_sb_chip.set_corner_radius_all(18)
	_sb_chip.set_border_width_all(2)
	_sb_tut = StyleBoxFlat.new()
	_sb_tut.set_corner_radius_all(30)
	_sb_tut.set_border_width_all(2)
	_sb_tut.bg_color = Color(0.15, 0.12, 0.04, 0.82)
	_sb_tut.border_color = Color(1.0, 0.83, 0.42, 0.62)
	_sb_tut.shadow_color = Color(0, 0, 0, 0.25)
	_sb_tut.shadow_size = 12
	_sb_tut.shadow_offset = Vector2(0, 5)
	_sb_tut_icon = StyleBoxFlat.new()
	_sb_tut_icon.bg_color = Color(1.0, 0.83, 0.42, 0.2)
	_sb_tut_icon.set_corner_radius_all(24)
	_sb_tut_icon.set_border_width_all(2)
	_sb_tut_icon.border_color = Color(1.0, 0.89, 0.6, 0.55)
	_sb_event = StyleBoxFlat.new()
	_sb_event.bg_color = Color(0.035, 0.06, 0.13, 0.90)
	_sb_event.set_corner_radius_all(24)
	_sb_event.set_border_width_all(2)
	_sb_event.border_color = Color(1, 1, 1, 0.25)


# ---------------------------------------------------------------------------
# Repères de disposition (calculés une fois par taille d'écran)
# ---------------------------------------------------------------------------

func _refresh_layout() -> void:
	if _layout_size == size and _layout_hud == hud_height and _layout_nav == nav_height:
		return
	_layout_size = size
	_layout_hud = hud_height
	_layout_nav = nav_height
	var content_h := maxf(700.0, size.y - hud_height - nav_height)
	_content_cache = Rect2(0.0, hud_height, size.x, content_h)
	var metrics: Dictionary = UiKit.mine_metrics(hud_height, content_h)
	var by := float(metrics.block_y)
	var st := float(metrics.sentinel_top)
	_block_center_cache = Vector2(size.x * 0.5, by)
	_block_scale_cache = clampf(size.x / 1080.0, 0.72, 1.45)
	var w: float = minf(840.0, size.x - 80.0)
	_combo_cache = Rect2((size.x - w) * 0.5, by + UiKit.MINE_COMBO_OFFSET, w, UiKit.MINE_COMBO_HEIGHT)
	_sentinel_cache = Rect2((size.x - w) * 0.5, st, w, UiKit.MINE_SENTINEL_HEIGHT)
	_orb_cache = Vector2(_sentinel_cache.position.x + 62.0, st + _sentinel_cache.size.y * 0.5)
	_redraw_all()


func _content_rect() -> Rect2:
	_refresh_layout()
	return _content_cache


func _block_center() -> Vector2:
	_refresh_layout()
	return _block_center_cache


func _block_scale() -> float:
	_refresh_layout()
	return _block_scale_cache


func _combo_rect() -> Rect2:
	_refresh_layout()
	return _combo_cache


func _sentinel_rect() -> Rect2:
	_refresh_layout()
	return _sentinel_cache


func _sentinel_orb_world() -> Vector2:
	_refresh_layout()
	return _orb_cache


func _palette() -> Dictionary:
	var idx := int(game_state.get("current_biome", 0))
	if idx != _palette_biome:
		_palette_biome = idx
		var raw: Dictionary = GameData.biome(idx).colors
		var out := {}
		for key in raw.keys():
			out[key] = Color(String(raw[key]))
		_palette_cache = out
		_redraw_static()
	return _palette_cache


# ---------------------------------------------------------------------------
# Synchronisation avec l'état
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	# La secousse engendrée par une frappe automatique hors onglet s'éteint sans attendre.
	_shake_power = maxf(0.0, _shake_power - delta * 62.0)
	_combo_pulse = maxf(0.0, _combo_pulse - delta * 2.6)
	if not is_visible_in_tree():
		return
	_orb_time += delta
	if game_state.is_empty():
		if _had_state:
			_had_state = false
			_redraw_all()
		return
	if not _had_state:
		_had_state = true
		_redraw_all()
	_sync_block()
	_sync_static_state()
	_update_ui_cache()
	var b: Dictionary = game_state.block
	var frac := clampf(float(b.hp) / maxf(1.0, float(b.max_hp)), 0.0, 1.0)
	block_view.set_hp(frac)
	_hp_shown = lerpf(_hp_shown, frac, clampf(delta * 12.0, 0.0, 1.0))
	if _swing_t < 1.0:
		_swing_t = minf(1.0, _swing_t + delta / _swing_duration)
	_banner_t = maxf(0.0, _banner_t - delta)
	if _banner_t <= 0.0 and not _banner_queue.is_empty():
		var nb: Dictionary = _banner_queue.pop_front()
		show_banner(String(nb.title), String(nb.sub), nb.color, float(nb.duration))
	# Position et secousse du cristal.
	var c := _block_center()
	var sc := _block_scale()
	var sh := Vector2(sin(current_time * 88.0), cos(current_time * 71.0)) * _shake_power
	block_view.scale = Vector2(sc, sc)
	block_view.position = c - Vector2(280.0, 280.0) * sc + sh
	var weak_now: bool = Game.logic.weak_point_active(game_state.block, current_time)
	if weak_now != _weak_shown:
		_weak_shown = weak_now
		if _weak_label != null:
			_weak_label.visible = weak_now
	if weak_now and _weak_label != null:
		_weak_label.modulate = Color(1.0, 1.0, 1.0, 0.65 + 0.35 * sin(current_time * 12.0))
		_weak_label.position = c + Vector2(-240.0, -252.0)
	# 60 images/s pendant les interactions ; animations d'ambiance ralenties à ~30 Hz au repos.
	var fast := _swing_t < 1.0 or _shake_power > 0.0 or _banner_t > 0.0 or fx.is_processing() or _combo_pulse > 0.0 \
		or absf(_hp_shown - frac) > 0.0015 or Game.logic.is_fever(game_state, current_time) \
		or Game.logic.combo_active(game_state, current_time) or weak_now
	if fast:
		_idle_draw_wait = 0.0
		_redraw_dynamic()
	else:
		_idle_draw_wait += delta
		if _idle_draw_wait >= 0.03:
			_idle_draw_wait = 0.0
			_redraw_dynamic()


func _sync_block() -> void:
	if game_state.is_empty() or not game_state.has("block"):
		return
	var b: Dictionary = game_state.block
	var bid := int(b.biome)
	var bkind := String(b.kind)
	var bcycle := int(b.cycle)
	var bname := String(b.get("name", ""))
	var sig := "%d|%s|%d|%s|%d|%d|%s|%s" % [bid, bkind, bcycle, bname, int(b.get("depth", 0)), int(b.get("phase", 0)), str(bool(b.get("legendary", false))), String(b.get("ore_id", ""))]
	if sig != _block_sig:
		var first := _block_biome < 0
		_block_biome = bid
		_block_kind = bkind
		_block_cycle = bcycle
		_block_name = bname
		_block_sig = sig
		block_view.set_block(bid, bkind, bcycle)
		_hp_shown = clampf(float(b.hp) / maxf(1.0, float(b.max_hp)), 0.0, 1.0)
		_redraw_all()
		var pal := _palette()
		if not first:
			var c := _block_center()
			fx.ring(c, pal.primary, 280.0, 0.4, 8.0)
			fx.spark_burst(c, pal.primary, 12, 0.55)
			if bkind == "boss":
				if bool(b.get("legendary", false)):
					show_banner("GARDIEN LÉGENDAIRE", String(b.name), Color("#FFE6A8"), 2.4)
				else:
					show_banner("GARDIEN ÉVEILLÉ", String(b.name), pal.secondary, 2.1)
			elif bkind == "vein":
				show_banner("GRANDE VEINE", String(b.name), pal.secondary, 1.9)
			elif bkind == "ore":
				show_banner("MINERAI RARE", String(b.name), pal.secondary, 1.7)


func _sync_static_state() -> void:
	## Repeint les textes fixes seulement quand la Ruée ou l'état de la Sentinelle change.
	if game_state.is_empty():
		return
	var logic = Game.logic
	var fever_now: bool = logic.is_fever(game_state, current_time)
	if fever_now != _static_fever:
		_static_fever = fever_now
		_redraw_static_fg()
	var sent_active: bool = logic.automation_active(game_state)
	var auto_levels: int = logic.upgrade_level(game_state, "sentinel") + logic.machines_total(game_state)
	var skey := Vector3i(
		1 if sent_active else 0,
		auto_levels if sent_active else 0,
		int(round(logic.offline_sps(game_state))) if sent_active else 0
	)
	if skey != _sent_static_key:
		_sent_static_key = skey
		_redraw_static_fg()


func _update_ui_cache() -> void:
	## Met à jour les textes/valeurs peu fréquents et ne repeint le calque fixe que s'ils changent.
	if game_state.is_empty() or not game_state.has("block"):
		return
	var logic = Game.logic
	var b: Dictionary = game_state.block
	var hp_cur := int(ceil(float(b.hp)))
	var hp_max := int(round(float(b.max_hp)))
	if hp_cur != _hp_txt_h or hp_max != _hp_txt_m:
		_hp_txt_h = hp_cur
		_hp_txt_m = hp_max
		_hp_txt = "%s / %s" % [GameData.format_number(hp_cur), GameData.format_number(hp_max)]
		_redraw_static_fg()
	var combo_on: bool = logic.combo_active(game_state, current_time)
	var combo_mult: float = logic.combo_multiplier(game_state, current_time) if combo_on else 1.0
	var mkey := int(round(combo_mult * 100.0))
	if mkey != _mult_key:
		_mult_key = mkey
		_mult_txt = "×" + GameData.format_decimal(combo_mult, 2)
		_mult_w = FONT_NUM.get_string_size(_mult_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 68).x
		_redraw_dynamic()
		_redraw_static_fg()
	var streak := int(game_state.combo) if combo_on else 0
	var streak_max: int = logic.combo_max(game_state)
	var skey := Vector3i(streak, streak_max, 1 if combo_on else 0)
	if skey != _streak_key:
		_streak_key = skey
		_streak_txt = ("%d / %d coups" % [streak, streak_max]) if combo_on else "Enchaîne les coups"
		_redraw_static_fg()
	var pkey := int(round(clampf(float(game_state.fever_meter) / 100.0, 0.0, 1.0) * 100.0))
	if pkey != _pct_key:
		_pct_key = pkey
		_pct_txt = "%d %%" % pkey
		_pct_w = FONT_NUM.get_string_size(_pct_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		_redraw_static_fg()
	var pulse_active: bool = combo_on and clampf(_combo_pulse, 0.0, 1.8) > 0.01
	if pulse_active != _static_pulse_active:
		_static_pulse_active = pulse_active
		_redraw_dynamic()
		_redraw_static_fg()


func set_visual_tiers(tiers: Dictionary) -> void:
	for id in VisualTiers.UPGRADE_IDS:
		var tier := clampi(int(tiers.get(id, 1)), 1, VisualTiers.MAX_TIER)
		_tiers[id] = tier
		_tier_colors[id] = VisualTiers.upgrade_color(id, tier)
	var aurore := clampi(int(tiers.get("aurore", 1)), 1, VisualTiers.MAX_TIER)
	_tiers["aurore"] = aurore
	_tier_colors["aurore"] = VisualTiers.aurore_color(aurore)
	_tiers["relic_total"] = clampi(int(tiers.get("relic_total", 0)), 0, 10)
	_tiers["relic_colors"] = (tiers.get("relic_colors", []) as Array).duplicate()
	if block_view != null:
		var fortune_tier := int(_tiers["fortune"])
		block_view.set_visual_effects(fortune_tier, int(_tiers["relic_total"]), tiers.get("relic_colors", []))
	_redraw_all()


func visual_tier(id: String) -> int:
	return int(_tiers.get(id, 1))


func _tier_color(id: String) -> Color:
	return _tier_colors.get(id, Color.WHITE)


func show_banner(title: String, sub: String, color: Color, duration: float = 2.0) -> void:
	_idle_draw_wait = 0.0
	_redraw_dynamic()
	_banner_title = title
	_banner_sub = sub
	_banner_color = color
	_banner_t = duration
	_banner_duration = duration


func queue_banner(title: String, sub: String, color: Color, duration: float = 2.0) -> void:
	if _banner_t > 0.05 and _banner_title != "":
		_banner_queue.append({"title": title, "sub": sub, "color": color, "duration": duration})
	else:
		show_banner(title, sub, color, duration)


func clear_banner_queue() -> void:
	_banner_queue.clear()


# ---------------------------------------------------------------------------
# Effets déclenchés par les actions
# ---------------------------------------------------------------------------

## Paramètres des effets de combo ("rise" : montée, "max" : maximum atteint,
## "hold" : maximum maintenu) selon le palier de Résonance (1 à 5).
## Chaque palier renforce rayons, éclats, texte, flash et secousse.
static func combo_fx_params(kind: String, tier: int) -> Dictionary:
	var t := clampi(tier, 1, VisualTiers.MAX_TIER)
	var s := t - 1
	var k := float(s)
	match kind:
		"rise":
			return {
				"rings": 1 + (1 if s >= 1 else 0),
				"radius": 80.0 + 16.0 * k,
				"width": 3.6 + 0.8 * k,
				"duration": 0.3 + 0.02 * k,
				"echo_radius": 142.0 + 24.0 * k,
				"echo_width": 2.0 + 0.45 * k,
				"echo_duration": 0.42 + 0.02 * k,
				"sparks": 2 + 2 * s,
				"spark_power": 0.45 + 0.06 * k,
				"pulse": 0.7 + 0.12 * k,
				"text_size": 34 + 2 * s,
				"rise": 84.0,
			}
		"hold":
			return {
				"radius": 118.0 + 24.0 * k,
				"width": 4.0 + 1.1 * k,
				"duration": 0.3 + 0.02 * k,
				"sparks": 3 + 2 * s,
				"spark_power": 0.5 + 0.06 * k,
				"pulse": 0.6 + 0.08 * k,
			}
		"max":
			return {
				"rings": 1 + int(float(s) * 0.5),
				"radius": 300.0 + 46.0 * k,
				"width": 10.0 + 1.5 * k,
				"duration": 0.52 + 0.03 * k,
				"ring_step": 92.0,
				"ring_width_decay": 1.6,
				"ring_duration_step": 0.07,
				"sparks": 10 + 4 * s,
				"spark_power": 0.7 + 0.08 * k,
				"pulse": 1.2 + 0.15 * k,
				"text_size": 50 + 4 * s,
				"rise": 108.0,
				"burst": 8 + 4 * s,
				"burst_power": 0.85 + 0.07 * k,
				"flash": 0.08 + 0.03 * k,
				"flash_time": 0.3 + 0.03 * k,
				"shake": 8.0 + 3.0 * k,
			}
	return {}


func play_tap(ev: Dictionary) -> void:
	if game_state.is_empty():
		return
	_idle_draw_wait = 0.0
	_redraw_dynamic()
	var pal := _palette()
	var c := _block_center()
	var impact := c + Vector2(_rng.randf_range(24.0, 120.0), _rng.randf_range(-92.0, 76.0))
	_swing_t = 0.0
	_swing_duration = 0.2
	_swing_crit = bool(ev.get("crit", false))
	var crit := _swing_crit
	var accent: Color = pal.primary
	var secondary: Color = pal.secondary
	block_view.hit(crit)
	_shake_power = maxf(_shake_power, 17.0 if crit else 8.0)
	fx.ring(impact, secondary if crit else accent, 165.0 if crit else 122.0, 0.3, 8.0 if crit else 6.0)
	fx.spark_burst(impact, secondary if crit else accent, 15 if crit else 8, 0.9 if crit else 0.55)
	var dmg_text := str(int(round(float(ev.get("damage", 0.0)))))
	if crit:
		fx.floating_text(impact + Vector2(0, -30), "CRITIQUE  -" + dmg_text, secondary.lightened(0.25), 58, true, 128.0)
	else:
		fx.floating_text(impact + Vector2(0, -24), "-" + dmg_text, Color("#F7F4EC"), 52, false, 108.0)
	_play_combo_fx(ev)
	if bool(ev.get("broke", false)):
		_play_break(ev, c)
	if bool(ev.get("fever_started", false)):
		play_fever_start()
	_update_ui_cache()


func play_auto(ev: Dictionary) -> void:
	if game_state.is_empty():
		return
	_idle_draw_wait = 0.0
	_redraw_dynamic()
	var pal := _palette()
	var c := _block_center()
	var impact := c + Vector2(_rng.randf_range(-90.0, 90.0), _rng.randf_range(-84.0, 80.0))
	fx.beam(_sentinel_orb_world(), impact, pal.primary.lightened(0.25), 0.24)
	fx.spark_burst(impact, pal.primary, 7, 0.45)
	fx.ring(impact, pal.primary, 96.0, 0.28, 5.0)
	block_view.hit(false)
	_shake_power = maxf(_shake_power, 5.0)
	fx.floating_text(impact + Vector2(0, -18), "-" + str(int(round(float(ev.get("damage", 0.0))))), Color(0.82, 0.92, 1.0), 42, false, 88.0)
	if bool(ev.get("broke", false)):
		_play_break(ev, c)
	if bool(ev.get("fever_started", false)):
		play_fever_start()
	_update_ui_cache()


func _play_combo_fx(ev: Dictionary) -> void:
	var raised := bool(ev.get("combo_raised", false))
	var maxed := bool(ev.get("combo_maxed", false))
	if not raised and not maxed:
		return
	var tier := int(_tiers.get("resonance", 1))
	var rcol := _tier_color("resonance")
	var pal := _palette()
	var cr := _combo_rect()
	var anchor := Vector2(cr.position.x + 96.0, cr.position.y + cr.size.y * 0.5)
	var center := cr.get_center()
	if raised and maxed:
		# Maximum atteint : grandes ondes, gerbe d'éclats, texte, flash et secousse.
		var p := combo_fx_params("max", tier)
		_combo_pulse = maxf(_combo_pulse, float(p.pulse))
		var n_rings := int(p.rings)
		for i in n_rings:
			var rr := float(p.radius) + float(p.ring_step) * float(i)
			var rw := maxf(3.0, float(p.width) - float(p.ring_width_decay) * float(i))
			var rd := float(p.duration) + float(p.ring_duration_step) * float(i)
			fx.ring(center, rcol if i % 2 == 0 else rcol.lightened(0.35), rr, rd, rw)
		var colors := [rcol, rcol.lightened(0.35), pal.secondary, Color(1, 1, 1)]
		fx.burst(center, colors, int(p.burst), float(p.burst_power))
		fx.spark_burst(center, rcol.lightened(0.25), int(p.sparks), float(p.spark_power))
		fx.flash(rcol, float(p.flash_time), float(p.flash))
		fx.floating_text(Vector2(size.x * 0.5, cr.position.y - 78.0), "COMBO MAX", rcol.lightened(0.3), int(p.text_size), true, float(p.rise))
		_shake_power = maxf(_shake_power, float(p.shake))
	elif raised:
		# Montée de combo : anneau autour du multiplicateur, étincelles et jalon tous les 5 coups.
		var p := combo_fx_params("rise", tier)
		_combo_pulse = maxf(_combo_pulse, float(p.pulse))
		fx.ring(anchor, rcol, float(p.radius), float(p.duration), float(p.width))
		if int(p.rings) >= 2:
			fx.ring(anchor, rcol.lightened(0.35), float(p.echo_radius), float(p.echo_duration), float(p.echo_width))
		fx.spark_burst(anchor, rcol, int(p.sparks), float(p.spark_power))
		var combo_now := int(ev.get("combo", 0))
		if combo_now > 0 and combo_now % 5 == 0:
			fx.floating_text(Vector2(size.x * 0.5, cr.position.y - 78.0), "COMBO %d" % combo_now, rcol.lightened(0.3), int(p.text_size), false, float(p.rise))
	else:
		# Maximum maintenu : écho discret à chaque coup réussi.
		var p := combo_fx_params("hold", tier)
		_combo_pulse = maxf(_combo_pulse, float(p.pulse))
		fx.ring(anchor, rcol, float(p.radius), float(p.duration), float(p.width))
		fx.spark_burst(anchor, rcol, int(p.sparks), float(p.spark_power))


func _play_break(ev: Dictionary, origin: Vector2) -> void:
	var pal := _palette()
	var b_idx := int(ev.get("biome", game_state.get("current_biome", 0)))
	var raw: Dictionary = GameData.biome(b_idx).colors
	var b_primary := Color(String(raw.primary))
	var b_secondary := Color(String(raw.secondary))
	var b_glow := Color(String(raw.glow))
	var kind := String(ev.get("kind", "normal"))
	var is_boss := kind == "boss"
	var is_golden := kind == "golden"
	var colors := [b_primary, b_secondary, b_glow, b_primary.lightened(0.45), Color(1, 0.98, 0.9)]
	fx.burst(origin, colors, 44 if is_boss else 30, 1.38 if is_boss else 1.0)
	fx.ring(origin, b_secondary if (is_boss or is_golden) else b_primary, 500.0 if is_boss else 320.0, 0.58 if is_boss else 0.44, 18.0 if is_boss else 10.0)
	fx.spark_burst(origin, b_secondary, 22 if is_boss else 12, 1.05 if is_boss else 0.7)
	if is_boss:
		fx.flash(b_secondary, 0.52, 0.38)
		_shake_power = maxf(_shake_power, 28.0)
		if bool(ev.get("legendary", false)):
			show_banner("LÉGENDE TERRASSÉE", String(ev.get("block_name", "")), Color("#FFE6A8"), 2.4)
		else:
			show_banner("GARDIEN VAINCU", String(ev.get("block_name", "")), b_secondary, 2.0)
	elif kind == "vein":
		fx.flash(Color("#FFD36A"), 0.3, 0.24)
		_shake_power = maxf(_shake_power, 12.0)
	elif kind == "ore":
		fx.flash(Color("#FFB86B"), 0.22, 0.20)
		_shake_power = maxf(_shake_power, 9.0)
	elif is_golden:
		fx.flash(Color("#FFD36A"), 0.32, 0.26)
		_shake_power = maxf(_shake_power, 14.0)
	else:
		_shake_power = maxf(_shake_power, 7.0)

	var shards_gained := int(ev.get("shards_gained", 0))
	var crystal_gained := int(ev.get("crystals_gained", 0))
	var cores_gained := int(ev.get("cores_gained", 0))
	var research_gained := int(ev.get("research_gained", 0))
	fx.floating_text(origin + Vector2(0, -86), "+" + GameData.format_number(shards_gained) + " éclats", b_secondary.lightened(0.28), 66 if is_boss else 58, true, 142.0)
	if crystal_gained > 0:
		fx.floating_text(origin + Vector2(0, -20), "+" + str(crystal_gained) + (" cristal" if crystal_gained == 1 else " cristaux"), Color("#D4C6FF"), 46, false, 118.0)
	if cores_gained > 0:
		fx.floating_text(origin + Vector2(120, -150), "+" + str(cores_gained) + (" noyau" if cores_gained == 1 else " noyaux"), Color("#C5B4FF"), 42, false, 108.0)
	if research_gained > 0:
		fx.floating_text(origin + Vector2(-120, -150), "+" + str(research_gained) + " savoir", Color("#8AF0FF"), 40, false, 104.0)
	var disc = ev.get("discovery", {})
	if disc is Dictionary and not disc.is_empty():
		var dcol := Color("#FFE6A8") if bool(disc.get("rare", false)) else Color("#8AF0FF")
		var label := "MINERAI RARE DÉCOUVERT" if bool(disc.get("rare", false)) else "NOUVELLE DÉCOUVERTE"
		show_banner(label, String(disc.get("name", "")), dcol, 2.2)
		if bool(disc.get("completed_depth", false)):
			queue_banner("COLLECTION COMPLÈTE", String(disc.get("depth_name", "Profondeur")), Color("#71F5B4"), 2.0)
	if String(ev.get("event_started", "")) != "":
		var edef := GameData.event_def(String(ev.event_started))
		show_banner("ÉVÉNEMENT MINIER", String(edef.get("name", "")), Color(String(edef.get("color", "#5FF3E0"))), 1.8)
	if String(ev.get("relic_drop", "")) != "":
		var relic_def: Dictionary = GameData.relic(String(ev.relic_drop))
		var relic_name := String(relic_def.get("name", "Relique"))
		show_banner("RELIQUE TROUVÉE", relic_name, Color("#FFD36A"), 2.3)
		fx.ring(origin, Color("#FFD36A"), 620.0, 0.75, 16.0)
		fx.spark_burst(origin, Color("#FFE6A8"), 30, 1.2)


func play_fever_start() -> void:
	if game_state.is_empty():
		return
	var pal := _palette()
	var c := _block_center()
	var mult: float = Game.logic.fever_multiplier(game_state)
	var dur: int = int(round(Game.logic.fever_duration(game_state)))
	fx.flash(pal.secondary, 0.48, 0.30)
	fx.ring(c, pal.secondary, 640.0, 0.72, 18.0)
	fx.ring(c, pal.primary, 470.0, 0.56, 10.0)
	fx.burst(c, [pal.secondary, pal.primary, Color(1, 1, 1)], 28, 1.22)
	_shake_power = maxf(_shake_power, 16.0)
	show_banner("RUÉE D'AURORE", "×%s éclats pendant %d s" % [GameData.format_decimal(mult, 2), dur], pal.secondary, 2.0)


# ---------------------------------------------------------------------------
# Dessin
# ---------------------------------------------------------------------------

func _draw_text_center(ci: CanvasItem, font: Font, text: String, cx: float, baseline: float, fsize: int, color: Color, outline: int = 0, outline_color: Color = Color(0.02, 0.04, 0.1, 0.9)) -> void:
	if outline > 0 and color.a > 0.01:
		var oc := outline_color
		oc.a *= color.a
		ci.draw_string_outline(font, Vector2(cx - 520.0, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, 1040.0, fsize, outline, oc)
	ci.draw_string(font, Vector2(cx - 520.0, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, 1040.0, fsize, color)


func _draw_text_left(ci: CanvasItem, font: Font, text: String, x: float, baseline: float, fsize: int, color: Color, width: float = -1.0) -> void:
	ci.draw_string(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, width, fsize, color)


func _draw_bar(ci: CanvasItem, rect: Rect2, fraction: float, fill_col: Color, bg_col: Color) -> void:
	var h := rect.size.y
	var radius := int(h * 0.5)
	if radius != _bar_bg_radius:
		_bar_bg_radius = radius
		_sb_bar_bg.set_corner_radius_all(radius)
		_sb_bar_bg.set_border_width_all(0)
		_sb_bar_fill.set_corner_radius_all(radius)
	if _sb_bar_bg.bg_color != bg_col:
		_sb_bar_bg.bg_color = bg_col
	ci.draw_style_box(_sb_bar_bg, rect)
	fraction = clampf(fraction, 0.0, 1.0)
	if fraction > 0.002:
		var fw: float = maxf(float(h), rect.size.x * fraction)
		fw = minf(fw, rect.size.x)
		if _sb_bar_fill.bg_color != fill_col:
			_sb_bar_fill.bg_color = fill_col
		ci.draw_style_box(_sb_bar_fill, Rect2(rect.position.x, rect.position.y, fw, h))
		var hi_w: float = maxf(0.0, fw - 22.0)
		if hi_w > 4.0:
			ci.draw_line(Vector2(rect.position.x + 11.0, rect.position.y + h * 0.28), Vector2(rect.position.x + 11.0 + hi_w, rect.position.y + h * 0.28), Color(1, 1, 1, 0.28), maxf(2.0, h * 0.13), true)


func _draw_sentinel_orb(ci: CanvasItem, pos: Vector2, pal: Dictionary, active: bool) -> void:
	if not active:
		IconDraw.draw_icon(ci, "lock", Rect2(pos - Vector2(30, 30), Vector2(60, 60)), Color(0.55, 0.62, 0.78, 0.75))
		return
	var sk := int(_tiers.get("sentinel", 1)) - 1
	var scol := _tier_color("sentinel")
	var pulse := 0.5 + 0.5 * sin(_orb_time * 2.2)
	var outer := 35.0 + 2.0 * float(sk)
	ci.draw_circle(pos, 40.0 + 1.0 * float(sk), Color(scol, 0.10 + 0.05 * pulse))
	if sk >= 2:
		ci.draw_arc(pos, 39.0 + 1.5 * float(sk), -_orb_time * 0.8, -_orb_time * 0.8 + TAU * 0.68, 28, Color(scol, 0.35 + 0.15 * pulse), 3.0, true)
	ci.draw_arc(pos, outer, _orb_time * 1.4, _orb_time * 1.4 + 2.0, 22, Color(scol, 0.9), 5.0, true)
	ci.draw_arc(pos, outer, _orb_time * 1.4 + PI, _orb_time * 1.4 + PI + 1.3, 18, Color(pal.secondary.lerp(scol, 0.45), 0.76), 4.0, true)
	if sk >= 1:
		for i in sk:
			var sa := _orb_time * (1.7 + 0.15 * float(sk)) + float(i) * TAU / float(sk)
			var sp := pos + Vector2(cos(sa), sin(sa) * 0.55) * (outer + 5.0)
			ci.draw_circle(sp, 3.5 + 0.8 * float(sk), Color(scol.lightened(0.35), 0.95))
	ci.draw_circle(pos, 22.0, Color(scol.darkened(0.3), 1.0))
	ci.draw_circle(pos, 17.0, Color(scol.lightened(0.18), 1.0))
	ci.draw_circle(pos + Vector2(-6, -6), 7.0, Color(1, 1, 1, 0.72))
	ci.draw_circle(pos + Vector2(8, 7), 4.0, Color(pal.secondary, 0.9))
	if sk >= 3:
		for i in 3:
			var ca := -PI * 0.5 + (float(i) - 1.0) * 0.55
			var cp := pos + Vector2(cos(ca), sin(ca)) * (22.0 + 2.0 * float(sk - 3))
			ci.draw_circle(cp, 9.0, Color(scol, 0.22))
			ci.draw_circle(cp, 3.5, Color("#FFF3C8", 0.95))


func _paint_static_bg(ci: CanvasItem) -> void:
	## Décor fixe de fond : nom du filon, étiquette et fond de la barre de vie.
	## Ce calque n'est repeint que si le filon, la palette ou la disposition changent.
	if game_state.is_empty() or block_view == null:
		return
	var w := size.x
	var pal := _palette()
	var c := _block_center()
	var block: Dictionary = game_state.block
	var kind := String(block.kind)
	var is_boss := kind == "boss"
	var is_golden := kind == "golden"

	# Nom du filon et étiquette (type, profondeur, phase, légendaire).
	var depth_idx := int(block.get("depth", 0))
	var dep := GameData.depth_def(int(block.biome), depth_idx)
	var legendary := bool(block.get("legendary", false))
	var title_col := Color("#F7F4EC")
	if is_boss:
		title_col = Color("#FFE6A8") if legendary else pal.secondary.lightened(0.25)
	elif is_golden:
		title_col = Color("#FFE08F")
	elif kind == "vein":
		title_col = Color("#FFD36A")
	elif kind == "ore":
		title_col = Color("#FFB86B")
	_draw_text_center(ci, FONT_BOLD, String(block.name), w * 0.5, c.y - 252.0, 48, title_col, 12, Color(0.02, 0.04, 0.1, 0.9))
	var chip_text := ""
	var chip_col: Color = pal.primary
	if is_boss:
		var phases := maxi(1, int(block.get("phases", 1)))
		var phase := clampi(int(block.get("phase", 0)), 0, phases - 1)
		if legendary:
			chip_col = Color("#FFE6A8")
			chip_text = "GARDIEN LÉGENDAIRE"
			if phases > 1:
				chip_text += " · PHASE %d/%d" % [phase + 1, phases]
		else:
			chip_col = Color("#FF8E9A")
			chip_text = "GARDIEN" if phases <= 1 else "GARDIEN · PHASE %d/%d" % [phase + 1, phases]
	elif kind == "vein":
		chip_col = Color("#FFD36A")
		chip_text = "GRANDE VEINE"
	elif kind == "ore":
		chip_col = Color("#FFB86B")
		chip_text = "MINERAI RARE"
	elif is_golden:
		chip_col = Color("#FFD36A")
		chip_text = "FILON DORÉ"
	if depth_idx > 0:
		var dp := "PROFONDEUR %d · %s" % [depth_idx, String(dep.short).to_upper()]
		if chip_text == "":
			chip_text = dp
			chip_col = pal.primary
		elif not is_boss:
			chip_text += " · " + dp
	if chip_text != "":
		var chip_font_size := 26 if chip_text.length() > 24 else 28
		var chip_w: float = minf(w - 48.0, float(chip_text.length()) * (float(chip_font_size) * 0.62) + 48.0)
		var chip_rect := Rect2(w * 0.5 - chip_w * 0.5, c.y - 328.0, chip_w, 46.0)
		_sb_chip.bg_color = Color(chip_col, 0.16)
		_sb_chip.border_color = Color(chip_col, 0.6)
		ci.draw_style_box(_sb_chip, chip_rect)
		_draw_text_center(ci, FONT_BOLD, chip_text, w * 0.5, chip_rect.position.y + 33.0, chip_font_size, chip_col.lightened(0.3))

	# Fond de la barre de vie (le remplissage et le texte sont animés).
	var hp_w: float = minf(600.0, w - 120.0)
	var hp_rect := Rect2((w - hp_w) * 0.5, c.y + 222.0, hp_w, 36.0)
	ci.draw_style_box(_sb_hp_bg, hp_rect)


func _paint_static_fg(ci: CanvasItem) -> void:
	## Textes fixes dessinés au-dessus des cartes animées : valeur des PV, libellés de combo,
	## multiplicateur au repos, série, séparateur, jauge et Sentinelle. Ce calque n'est repeint
	## que si les valeurs, paliers, la Ruée, la Sentinelle, la palette ou la disposition changent.
	if game_state.is_empty() or block_view == null:
		return
	var w := size.x
	var pal := _palette()
	var fever := Game.logic.is_fever(game_state, current_time)
	var logic = Game.logic
	var sr_hp_y := _block_center().y + 222.0

	# Valeur des PV (le fond et le remplissage sont sur les autres calques).
	_draw_text_center(ci, FONT_NUM, _hp_txt, w * 0.5, sr_hp_y + 29.0, 34, Color(1, 1, 1, 0.96), 9, Color(0.02, 0.04, 0.1, 0.88))

	# Carte Combo : libellé, pips, multiplicateur au repos et série.
	var cr2 := _combo_rect()
	var res_tier := int(_tiers.get("resonance", 1))
	var rcol := _tier_color("resonance")
	var cx := cr2.position.x
	var cy := cr2.position.y
	var combo_on: bool = logic.combo_active(game_state, current_time)
	_draw_text_left(ci, FONT_SEMI, "COMBO", cx + 30.0, cy + 42.0, 28, rcol.lightened(0.15).lerp(Color(0.72, 0.79, 0.92), 0.3))
	for i in VisualTiers.MAX_TIER:
		var pip_c := rcol if i < res_tier else Color(1, 1, 1, 0.14)
		var pc := Vector2(cx + 144.0 + float(i) * 22.0, cy + 33.0)
		if i < res_tier:
			ci.draw_circle(pc, 9.0, Color(rcol, 0.2))
		ci.draw_circle(pc, 5.5, pip_c)
	var mult_col := rcol.lightened(0.28) if combo_on else Color(0.62, 0.7, 0.85)
	if not _static_pulse_active:
		_draw_text_left(ci, FONT_NUM, _mult_txt, cx + 28.0, cy + 110.0, 68, mult_col)
	var streak_col := Color(0.68, 0.75, 0.88)
	if combo_on and int(_streak_key.x) >= int(_streak_key.y):
		streak_col = rcol.lightened(0.28)
	_draw_text_left(ci, FONT_SEMI, _streak_txt, cx + 44.0 + _mult_w, cy + 104.0, 28, streak_col)
	ci.draw_line(Vector2(cx + 404.0, cy + 22.0), Vector2(cx + 404.0, cy + cr2.size.y - 22.0), Color(1, 1, 1, 0.09), 2.0)

	# Jauge de Ruée : libellés et pourcentage fixes (barre et valeurs de Ruée animées).
	var gx := cx + 434.0
	var gw := cr2.size.x - 434.0 - 28.0
	if fever:
		_draw_text_left(ci, FONT_BOLD, "RUÉE D'AURORE", gx, cy + 42.0, 28, pal.secondary.lightened(0.25))
	else:
		_draw_text_left(ci, FONT_BOLD, "JAUGE DE RUÉE", gx, cy + 42.0, 28, Color(0.72, 0.79, 0.92))
		_draw_text_left(ci, FONT_NUM, _pct_txt, gx + gw - _pct_w, cy + 43.0, 34, pal.primary.lightened(0.2))
		_draw_text_left(ci, FONT_SEMI, "Remplis la jauge en frappant", gx, cy + 118.0, 28, Color(0.68, 0.75, 0.88))

	# Carte Sentinelle / Empire : textes fixes (l'orbe et l'anneau sont animés).
	var sr := _sentinel_rect()
	var sent_active: bool = logic.sentinel_active(game_state)
	var auto_active: bool = logic.automation_active(game_state)
	var scol := _tier_color("sentinel")
	var stx := sr.position.x + 118.0
	var sty := sr.position.y
	var cap_h: int = maxi(1, int(round(float(logic.offline_cap_seconds(game_state)) / 3600.0)))
	if sent_active:
		var sent_lvl: int = logic.upgrade_level(game_state, "sentinel")
		var off_key := int(round(logic.offline_sps(game_state)))
		_draw_text_left(ci, FONT_BOLD, "SENTINELLE  •  Niv. %d" % sent_lvl, stx, sty + 43.0, 29, scol.lightened(0.26))
		_draw_text_left(ci, FONT_SEMI, "%s éclats/s  •  hors-ligne %d h" % [GameData.format_number(off_key), cap_h], stx, sty + 82.0, 28, Color(0.68, 0.76, 0.9))
	elif auto_active:
		var off_key := int(round(logic.offline_sps(game_state)))
		_draw_text_left(ci, FONT_BOLD, "EMPIRE MINIER  •  %d instal." % logic.machines_total(game_state), stx, sty + 43.0, 29, Color("#C5B4FF"))
		_draw_text_left(ci, FONT_SEMI, "%s éclats/s  •  hors-ligne %d h" % [GameData.format_number(off_key), cap_h], stx, sty + 82.0, 28, Color(0.68, 0.76, 0.9))
	else:
		_draw_text_left(ci, FONT_BOLD, "SENTINELLE", stx, sty + 43.0, 29, Color(0.78, 0.83, 0.94))
		_draw_text_left(ci, FONT_SEMI, "Recrute une gardienne dans la Forge", stx, sty + 82.0, 28, Color(0.64, 0.72, 0.87))


func _paint_dynamic(ci: CanvasItem) -> void:
	## Éléments animés : cadre de Ruée, bannière, barre de vie, carte Combo, jauge,
	## tutoriel, orbe et anneau de la Sentinelle, pioche.
	if game_state.is_empty() or block_view == null:
		return
	var w := size.x
	var h := size.y
	var pal := _palette()
	var c := _block_center()
	var block: Dictionary = game_state.block
	var kind := String(block.kind)
	var is_boss := kind == "boss"
	var is_golden := kind == "golden"
	var fever := Game.logic.is_fever(game_state, current_time)
	var logic = Game.logic
	var sh := Vector2(sin(current_time * 88.0), cos(current_time * 71.0)) * _shake_power

	# Cadre lumineux pendant la Ruée.
	if fever:
		var pulse_f := 0.55 + 0.45 * sin(current_time * 7.0)
		var frame_col := Color(pal.secondary, 0.5 + 0.3 * pulse_f)
		var cr := _content_rect()
		var x0 := 18.0
		var x1 := w - 18.0
		var y0 := cr.position.y + 14.0
		var y1 := cr.position.y + cr.size.y - 14.0
		var arm := 46.0
		ci.draw_line(Vector2(x0, y0 + arm), Vector2(x0, y0), frame_col, 6.0, true)
		ci.draw_line(Vector2(x0, y0), Vector2(x0 + arm, y0), frame_col, 6.0, true)
		ci.draw_line(Vector2(x1, y0 + arm), Vector2(x1, y0), frame_col, 6.0, true)
		ci.draw_line(Vector2(x1, y0), Vector2(x1 - arm, y0), frame_col, 6.0, true)
		ci.draw_line(Vector2(x0, y1 - arm), Vector2(x0, y1), frame_col, 6.0, true)
		ci.draw_line(Vector2(x0, y1), Vector2(x0 + arm, y1), frame_col, 6.0, true)
		ci.draw_line(Vector2(x1, y1 - arm), Vector2(x1, y1), frame_col, 6.0, true)
		ci.draw_line(Vector2(x1, y1), Vector2(x1 - arm, y1), frame_col, 6.0, true)

	# Pastille d'événement minier en cours.
	var ev_now: Dictionary = logic.active_event(game_state, current_time)
	if not ev_now.is_empty():
		var ev_col := Color(String(ev_now.get("color", "#5FF3E0")))
		var ev_txt := "%s  ·  %ds" % [String(ev_now.get("name", "Événement")), int(ceil(float(ev_now.get("time_left", 0.0))))]
		var ev_w := minf(w - 40.0, float(ev_txt.length()) * 17.5 + 66.0)
		var ev_y := hud_height + (162.0 if (_banner_t > 0.0 and _banner_title != "") else 20.0)
		var ev_rect := Rect2((w - ev_w) * 0.5, ev_y, ev_w, 54.0)
		_sb_event.bg_color = Color(0.03, 0.055, 0.12, 0.92)
		_sb_event.border_color = Color(ev_col, 0.64)
		ci.draw_style_box(_sb_event, ev_rect)
		var ev_pulse := 0.55 + 0.45 * sin(current_time * 5.0)
		ci.draw_circle(Vector2(ev_rect.position.x + 28.0, ev_rect.position.y + 27.0), 7.0 + 2.0 * ev_pulse, Color(ev_col, 0.85))
		_draw_text_left(ci, FONT_BOLD, ev_txt, ev_rect.position.x + 46.0, ev_rect.position.y + 36.0, 27, ev_col.lightened(0.26), ev_w - 58.0)

	# Bannière événementielle.
	if _banner_t > 0.0 and _banner_title != "":
		var elapsed := _banner_duration - _banner_t
		var alpha := clampf(minf(elapsed / 0.2, _banner_t / 0.4), 0.0, 1.0)
		var title_font := FONT_NUM
		var title_size := 58
		var sub_size := 34
		var tw := title_font.get_string_size(_banner_title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
		var sw := FONT_SEMI.get_string_size(_banner_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size).x if _banner_sub != "" else 0.0
		var bw := maxf(360.0, maxf(tw, sw) + 104.0)
		var bh := 128.0 if _banner_sub != "" else 88.0
		var bx := (w - bw) * 0.5
		var by := hud_height + 28.0
		var pop := 0.92 + 0.08 * smoothstep(0.0, 0.22, elapsed)
		ci.draw_set_transform(Vector2(w * 0.5, by + bh * 0.5), 0.0, Vector2(pop, pop))
		_sb_banner.bg_color = Color(0.028, 0.05, 0.115, 0.90 * alpha)
		_sb_banner.border_color = Color(_banner_color, 0.72 * alpha)
		ci.draw_style_box(_sb_banner, Rect2(-bw * 0.5, -bh * 0.5, bw, bh))
		var title_col := Color(_banner_color.lightened(0.25), alpha)
		if _banner_sub != "":
			ci.draw_string_outline(title_font, Vector2(-bw * 0.5, -10.0), _banner_title, HORIZONTAL_ALIGNMENT_CENTER, bw, title_size, 10, Color(0.02, 0.03, 0.08, 0.7 * alpha))
			ci.draw_string(title_font, Vector2(-bw * 0.5, -10.0), _banner_title, HORIZONTAL_ALIGNMENT_CENTER, bw, title_size, title_col)
			ci.draw_string(FONT_SEMI, Vector2(-bw * 0.5, 36.0), _banner_sub, HORIZONTAL_ALIGNMENT_CENTER, bw, sub_size, Color(0.9, 0.94, 1.0, alpha * 0.92))
		else:
			ci.draw_string(title_font, Vector2(-bw * 0.5, 20.0), _banner_title, HORIZONTAL_ALIGNMENT_CENTER, bw, title_size, title_col)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Barre de vie : remplissage et reflet (le fond et le texte sont sur le calque fixe).
	var hp_w: float = minf(600.0, w - 120.0)
	var hp_rect := Rect2((w - hp_w) * 0.5, c.y + 222.0, hp_w, 36.0)
	var fill_col: Color = pal.primary
	if fever:
		fill_col = pal.secondary
	elif is_boss:
		fill_col = Color("#FF7D8A")
	elif is_golden:
		fill_col = Color("#FFD36A")
	var fw := maxf(36.0, hp_rect.size.x * clampf(_hp_shown, 0.0, 1.0))
	if _sb_hp_fill.bg_color != fill_col:
		_sb_hp_fill.bg_color = fill_col
	ci.draw_style_box(_sb_hp_fill, Rect2(hp_rect.position.x, hp_rect.position.y, fw, hp_rect.size.y))
	ci.draw_line(hp_rect.position + Vector2(18.0, 10.0), hp_rect.position + Vector2(fw - 18.0, 10.0), Color(1, 1, 1, 0.32), 4.0, true)

	# Carte Combo + jauge de Ruée (fond, halos, valeurs et barres animés).
	var cr2 := _combo_rect()
	var res_tier := int(_tiers.get("resonance", 1))
	var res_sk := res_tier - 1
	var rcol := _tier_color("resonance")
	var combo_on: bool = logic.combo_active(game_state, current_time)
	var pulse_k := clampf(_combo_pulse, 0.0, 1.8) if combo_on else 0.0
	var card_border := Color(pal.secondary, 0.42) if fever else Color(rcol.lerp(pal.primary, 0.28), 0.28 + 0.04 * float(res_sk))
	if pulse_k > 0.0:
		card_border = card_border.lerp(Color(rcol.lightened(0.2), 0.85), clampf(pulse_k * (0.2 + 0.05 * float(res_sk)), 0.0, 0.8))
	if _card_border != card_border:
		_card_border = card_border
		_sb_card.border_color = card_border
	ci.draw_style_box(_sb_card, cr2)
	var cx := cr2.position.x
	var cy := cr2.position.y
	var mcx := cx + 28.0 + _mult_w * 0.5
	var mcy := cy + 92.0
	# Halo de puissance derrière le multiplicateur (paliers 2 à 5) et impulsion de combo.
	if res_sk >= 1:
		var pulse_r := 0.5 + 0.5 * sin(_orb_time * (2.1 + 0.25 * float(res_sk)))
		var glow_a := (0.07 + 0.03 * float(res_sk)) * (1.0 if combo_on else 0.45) * (0.65 + 0.35 * pulse_r) + 0.09 * pulse_k
		ci.draw_circle(Vector2(cx + 92.0, cy + 64.0), 36.0 + 3.0 * float(res_sk) + 4.0 * pulse_r + 10.0 * pulse_k, Color(rcol, glow_a))
	if pulse_k > 0.01:
		ci.draw_circle(Vector2(mcx, mcy), (66.0 + 26.0 * pulse_k) * (0.85 + 0.05 * float(res_sk)), Color(rcol, 0.1 * pulse_k + 0.02 * float(res_sk) * pulse_k))
	# Ondes d'écho du palier de Résonance.
	for i in res_sk:
		var ph := fposmod(_orb_time * 0.9 + float(i) * 0.24, 1.0)
		var wx := cx + 258.0 + float(i) * 26.0 + ph * 5.0
		var wh := 9.0 + 3.5 * float(i)
		var wa := (0.42 + 0.22 * (1.0 if combo_on else 0.0)) * (0.45 + 0.55 * sin(_orb_time * 2.2 + float(i) * 0.8))
		ci.draw_arc(Vector2(wx, cy + 34.0), wh + 8.0, -0.85, 0.85, 12, Color(rcol, clampf(wa, 0.0, 1.0)), 3.0, true)
	var mult_col := rcol.lightened(0.28) if combo_on else Color(0.62, 0.7, 0.85)
	if pulse_k > 0.01:
		# Impulsion du multiplicateur : grossissement bref à chaque montée de combo.
		var pop_s := 1.0 + pulse_k * (0.07 + 0.02 * float(res_sk))
		ci.draw_set_transform(Vector2(mcx, mcy), 0.0, Vector2(pop_s, pop_s))
		_draw_text_left(ci, FONT_NUM, _mult_txt, -_mult_w * 0.5, 18.0, 68, mult_col)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Jauge.
	var gx := cx + 434.0
	var gw := cr2.size.x - 434.0 - 28.0
	var fever_dur: float = logic.fever_duration(game_state)
	var fever_meter := clampf(float(game_state.fever_meter) / 100.0, 0.0, 1.0)
	if fever:
		var left: float = logic.fever_time_left(game_state, current_time)
		var ratio := clampf(left / maxf(1.0, fever_dur), 0.0, 1.0)
		var fmkey := int(round(logic.fever_multiplier(game_state) * 100.0))
		if fmkey != _fmult_key:
			_fmult_key = fmkey
			_fmult_txt = "×" + GameData.format_decimal(logic.fever_multiplier(game_state), 2)
			_fmult_w = FONT_NUM.get_string_size(_fmult_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		_draw_text_left(ci, FONT_NUM, _fmult_txt, gx + gw - _fmult_w, cy + 43.0, 34, pal.secondary.lightened(0.25))
		_draw_bar(ci, Rect2(gx, cy + 58.0, gw, 30.0), ratio, pal.secondary, Color(1, 1, 1, 0.09))
		var lkey := int(round(left * 10.0))
		if lkey != _fever_left_key:
			_fever_left_key = lkey
			_fever_left_txt = "Encore %s s • profite-en !" % GameData.format_decimal(left, 1)
		_draw_text_left(ci, FONT_SEMI, _fever_left_txt, gx, cy + 118.0, 28, Color(0.86, 0.9, 1.0, 0.86))
	else:
		_draw_bar(ci, Rect2(gx, cy + 58.0, gw, 30.0), fever_meter, pal.primary, Color(1, 1, 1, 0.09))

	# Indication de tutoriel.
	if not bool(game_state.get("tutorial_seen", false)):
		var pulse_t := 0.5 + 0.5 * sin(current_time * 4.0)
		var tw := 560.0
		var th := 78.0
		var tx := (w - tw) * 0.5
		var ty := cr2.position.y + cr2.size.y + 36.0
		_sb_tut.bg_color = Color(0.15, 0.12, 0.04, 0.76 + 0.08 * pulse_t)
		_sb_tut.border_color = Color(1.0, 0.83, 0.42, 0.5 + 0.28 * pulse_t)
		ci.draw_style_box(_sb_tut, Rect2(tx, ty, tw, th))
		_sb_tut_icon.bg_color = Color(1.0, 0.83, 0.42, 0.16 + 0.1 * pulse_t)
		ci.draw_style_box(_sb_tut_icon, Rect2(tx + 14.0, ty + 13.0, 52.0, 52.0))
		IconDraw.draw_icon(ci, "tap", Rect2(tx + 21.0, ty + 20.0, 38.0, 38.0), Color("#FFE08F"))
		_draw_text_left(ci, FONT_SEMI, "Touchez le cristal pour frapper", tx + 82.0, ty + 50.0, 33, Color("#FFE9B5"))

	# Carte Sentinelle (bord, orbe et anneau teintés par le palier ; textes sur le calque fixe).
	var sr := _sentinel_rect()
	var sent_active: bool = logic.sentinel_active(game_state)
	var sent_tier := int(_tiers.get("sentinel", 1))
	var scol := _tier_color("sentinel")
	var sent_border := Color(scol, 0.24 + 0.06 * float(sent_tier - 1)) if sent_active else Color(1, 1, 1, 0.08)
	if _sent_border != sent_border:
		_sent_border = sent_border
		_sb_sentinel.border_color = sent_border
	ci.draw_style_box(_sb_sentinel, sr)
	_draw_sentinel_orb(ci, _sentinel_orb_world(), pal, sent_active)
	if sent_active:
		var interval: float = logic.sentinel_interval(game_state)
		var prog := clampf(float(game_state.auto_timer) / maxf(0.01, interval), 0.0, 1.0)
		var ring_c := Vector2(sr.position.x + sr.size.x - 66.0, sr.position.y + sr.size.y * 0.5)
		ci.draw_arc(ring_c, 29.0, 0.0, TAU, 32, Color(1, 1, 1, 0.1), 9.0, true)
		ci.draw_arc(ring_c, 29.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 32, scol.lightened(0.12), 9.0, true)
		ci.draw_circle(ring_c, 18.0, Color(scol, 0.16))
		IconDraw.draw_icon(ci, "sentinel", Rect2(ring_c - Vector2(13, 13), Vector2(26, 26)), scol.lightened(0.28))

	# Pioche évolutive (dessin délégué au module dédié).
	pickaxe.draw(
		ci, c, sh, _block_scale(), pal, int(_tiers.get("pickaxe", 1)), _tier_color("pickaxe"),
		_orb_time, _swing_t, _swing_crit
	)
