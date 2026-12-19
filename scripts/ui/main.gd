extends Control
## Scène principale de Block Miner : HUD, onglets, modales, entrées et boucle de jeu.

const HUD_H := UiKit.HUD_HEIGHT
const NAV_H := UiKit.NAV_HEIGHT
## Bande réservée sous la modale pour laisser la place au toast sans le recouvrir.
const TOAST_STRIP_H := 96.0
const ONBOARDING_CARD_H := 164.0
const ONBOARDING_TOP_GAP := 8.0
const ONBOARDING_BOTTOM_GAP := 4.0
## Seuil dérivé du layout Mine (combo + Sentinelle + marge basse) : en dessous, la carte se replie.
const ONBOARDING_MIN_MINE_H := 922.0
const A11Y_GROUP = preload("res://scripts/ui/a11y_group.gd")
const TABS := [
	{"id": "mine", "label": "Mine", "icon": "pickaxe"},
	{"id": "forge", "label": "Forge", "icon": "hammer"},
	{"id": "empire", "label": "Empire", "icon": "factory"},
	{"id": "relics", "label": "Reliques", "icon": "gem"},
	{"id": "stars", "label": "Étoiles", "icon": "star"},
	{"id": "quests", "label": "Défis", "icon": "trophy"},
]

var background: AuroreBackground
var mine_view: MineView
var hud: Control
var panels_root: Control
var nav_bar: PanelContainer
var modal_layer: Control
var toast_backdrop: Panel
var toast_layer: VBoxContainer
var nav_buttons: Array = []

var _current_tab := "mine"
var _modal_open := false
var _modal_kind := ""
var _modal_close_btn: Button
var _offline_info: Dictionary = {}
var _last_biome := -1
var _panel_scroll_pos := 0
var _hud_labels: Dictionary = {}
var _hud_pills: Dictionary = {}
var _hud_cache: Dictionary = {}
var _tiers_fp := -1
var _hud_timer := 0.0
var _pending_aurore_tier := 0
var _empire_subtab := "machines"
var _relics_subtab := "relics"
var _stars_subtab := "renaissance"
var _quests_subtab := "today"
var _assisted_prompted := false
var _biome_name_label: Label
var _ritual_name_label: Label
var _recommend_label: Label
var _onboarding_card: PanelContainer
var _onboarding_cta_btn: Button
var _onboarding_skip_btn: Button
var _onboarding_active := false
var _onboarding_shown_step := -1
var _onboarding_notified_step := -1
var _recommend_btn: Button
var _ritual_badge: PanelContainer
var _biome_badge: PanelContainer
var _biome_btn: Button
var _ritual_btn: Button
var _settings_btn: Button
var _modal_restore_focus_id := ""
var _hud_margin: MarginContainer
var _nav_margin: MarginContainer
var _hud_scrim: ColorRect
var _hud_height := HUD_H
var _nav_height := NAV_H
var _safe_left := 0.0
var _safe_top := 0.0
var _safe_right := 0.0
var _safe_bottom := 0.0
var _debug_safe_insets: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.make_theme()

	background = AuroreBackground.new()
	add_child(background)
	mine_view = MineView.new()
	add_child(mine_view)

	# HUD avant les panneaux : l'ordre de l'arbre est l'ordre de lecture des lecteurs d'écran.
	# Le z_index conserve le rendu d'origine (HUD sur les panneaux, modale puis toasts au-dessus).
	_build_hud()
	hud.set_script(A11Y_GROUP)
	hud.z_index = 1

	panels_root = Control.new()
	panels_root.set_script(A11Y_GROUP)
	panels_root.anchor_left = 0.0
	panels_root.anchor_right = 1.0
	panels_root.anchor_top = 0.0
	panels_root.anchor_bottom = 1.0
	panels_root.offset_left = 0.0
	panels_root.offset_right = 0.0
	panels_root.offset_top = _hud_height
	panels_root.offset_bottom = -_nav_height
	panels_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panels_root)

	_build_nav()

	modal_layer = Control.new()
	modal_layer.anchor_left = 0.0
	modal_layer.anchor_right = 1.0
	modal_layer.anchor_top = 0.0
	modal_layer.anchor_bottom = 1.0
	modal_layer.offset_left = 0.0
	modal_layer.offset_right = 0.0
	modal_layer.offset_top = 0.0
	modal_layer.offset_bottom = 0.0
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_layer.visible = false
	modal_layer.z_index = 2
	add_child(modal_layer)

	toast_backdrop = Panel.new()
	var backdrop_sb := StyleBoxFlat.new()
	backdrop_sb.bg_color = Color(0.018, 0.035, 0.08, 0.97)
	backdrop_sb.border_width_top = 2
	backdrop_sb.border_color = Color(1, 1, 1, 0.10)
	backdrop_sb.shadow_color = Color(0, 0, 0, 0.35)
	backdrop_sb.shadow_size = 16
	backdrop_sb.shadow_offset = Vector2(0, -6)
	toast_backdrop.add_theme_stylebox_override("panel", backdrop_sb)
	toast_backdrop.anchor_left = 0.0
	toast_backdrop.anchor_right = 1.0
	toast_backdrop.anchor_top = 1.0
	toast_backdrop.anchor_bottom = 1.0
	toast_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_backdrop.z_index = 3
	toast_backdrop.visible = false
	add_child(toast_backdrop)

	toast_layer = VBoxContainer.new()
	toast_layer.anchor_left = 0.5
	toast_layer.anchor_right = 0.5
	toast_layer.anchor_top = 0.0
	toast_layer.anchor_bottom = 0.0
	toast_layer.offset_left = -480.0
	toast_layer.offset_right = 480.0
	toast_layer.offset_top = _hud_height + 10.0
	toast_layer.offset_bottom = _hud_height + 430.0
	toast_layer.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_layer.add_theme_constant_override("separation", 10)
	toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_layer.z_index = 3
	add_child(toast_layer)
	_apply_toast_layout()

	_apply_safe_layout(_compute_safe_insets())
	resized.connect(_on_root_resized)

	Game.state_changed.connect(_on_state_changed)
	Game.daily_changed.connect(_on_daily_changed)
	Game.settings_changed.connect(_on_settings_changed)
	Game.offline_ready.connect(_on_offline_ready)
	Game.assisted_prestige_done.connect(_on_assisted_prestige_done)

	Sfx.apply_settings(Game.state.settings)
	_last_biome = int(Game.state.current_biome)
	background.set_biome(_last_biome, true)
	mine_view.game_state = Game.state
	show_tab("mine")
	call_deferred("_show_startup_note")
	call_deferred("_check_startup_offline")
	call_deferred("_on_root_resized")
	set_process(true)


# ---------------------------------------------------------------------------
# Zones sûres (encoche, barre de gestes)
# ---------------------------------------------------------------------------

func _compute_safe_insets() -> Dictionary:
	if not _debug_safe_insets.is_empty():
		return _debug_safe_insets
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win_size: Vector2i = DisplayServer.window_get_size()
	var vp: Vector2 = get_viewport().get_visible_rect().size
	return _insets_from_safe_rect(safe, win_size, vp)


func _insets_from_safe_rect(safe: Rect2i, win_size: Vector2i, vp: Vector2) -> Dictionary:
	var out := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if win_size.x <= 0 or win_size.y <= 0 or vp.x <= 0.0 or vp.y <= 0.0:
		return out
	if safe.size.x <= 0 or safe.size.y <= 0:
		return out
	var sx: float = vp.x / float(win_size.x)
	var sy: float = vp.y / float(win_size.y)
	# La zone sûre est exprimée en pixels physiques de l'écran.
	out["left"] = clampf(float(safe.position.x) * sx, 0.0, vp.x * 0.25)
	out["top"] = clampf(float(safe.position.y) * sy, 0.0, vp.y * 0.25)
	out["right"] = clampf(float(win_size.x - safe.end.x) * sx, 0.0, vp.x * 0.25)
	out["bottom"] = clampf(float(win_size.y - safe.end.y) * sy, 0.0, vp.y * 0.25)
	return out


func _apply_safe_layout(insets: Dictionary) -> void:
	_safe_left = maxf(0.0, float(insets.get("left", 0.0)))
	_safe_top = maxf(0.0, float(insets.get("top", 0.0)))
	_safe_right = maxf(0.0, float(insets.get("right", 0.0)))
	_safe_bottom = maxf(0.0, float(insets.get("bottom", 0.0)))
	var onboarding_extra_full := ONBOARDING_CARD_H + ONBOARDING_TOP_GAP + ONBOARDING_BOTTOM_GAP
	# Pendant le guide, le bandeau de recommandation est masqué : sa hauteur est rendue à la carte.
	var hud_without_rec := HUD_H - UiKit.TOUCH_MIN
	var available_with_card := 100000.0
	if size.y > 0.0:
		available_with_card = size.y - (_safe_top + hud_without_rec + onboarding_extra_full) - (_safe_bottom + NAV_H)
	var show_onboarding := _onboarding_active and available_with_card >= ONBOARDING_MIN_MINE_H
	var onboarding_extra := onboarding_extra_full if show_onboarding else 0.0
	_hud_height = (hud_without_rec + onboarding_extra) if _onboarding_active else HUD_H
	_hud_height += _safe_top
	_nav_height = NAV_H + _safe_bottom
	if panels_root != null:
		panels_root.offset_left = _safe_left
		panels_root.offset_right = -_safe_right
		panels_root.offset_top = _hud_height
		panels_root.offset_bottom = -_nav_height
	if hud != null:
		hud.offset_bottom = _hud_height
	if _hud_scrim != null:
		_hud_scrim.offset_bottom = _hud_height + 12.0
	if _hud_margin != null:
		_hud_margin.add_theme_constant_override("margin_left", 26 + int(round(_safe_left)))
		_hud_margin.add_theme_constant_override("margin_right", 26 + int(round(_safe_right)))
		_hud_margin.add_theme_constant_override("margin_top", int(round(20.0 + _safe_top)))
	if _onboarding_card != null:
		_onboarding_card.visible = show_onboarding
		var card_top := (HUD_H - UiKit.TOUCH_MIN) + _safe_top + ONBOARDING_TOP_GAP
		_onboarding_card.offset_left = 26.0 + _safe_left
		_onboarding_card.offset_right = -26.0 - _safe_right
		_onboarding_card.offset_top = card_top
		_onboarding_card.offset_bottom = card_top + ONBOARDING_CARD_H
	if _recommend_btn != null:
		# Une seule recommandation à la fois : le guide masque la barre de prochaine étape.
		_recommend_btn.visible = not _onboarding_active
	if nav_bar != null:
		nav_bar.offset_top = -_nav_height
		nav_bar.offset_bottom = 0.0
	if _nav_margin != null:
		_nav_margin.add_theme_constant_override("margin_left", 16 + int(round(_safe_left)))
		_nav_margin.add_theme_constant_override("margin_right", 16 + int(round(_safe_right)))
		_nav_margin.add_theme_constant_override("margin_bottom", int(round(18.0 + _safe_bottom)))
	_apply_toast_layout()
	if background != null:
		background.hud_height = _hud_height
		background.nav_height = _nav_height
		background.refresh_geometry()
	if mine_view != null:
		mine_view.hud_height = _hud_height
		mine_view.nav_height = _nav_height
	if _modal_open and modal_layer != null and modal_layer.visible:
		_rebuild_modal()


func _apply_toast_layout() -> void:
	## Les toasts restent sous le HUD sur la Mine. Sur les panneaux et les modales, ils
	## s'affichent dans un bandeau opaque au-dessus de la barre d'onglets, pour ne jamais
	## masquer les titres ni laisser du texte de carte visible derrière eux.
	if toast_layer == null:
		return
	if _current_tab != "mine" or _modal_open:
		toast_layer.anchor_top = 1.0
		toast_layer.anchor_bottom = 1.0
		toast_layer.offset_top = -(_nav_height + 12.0 + 380.0)
		toast_layer.offset_bottom = -(_nav_height + 8.0)
		toast_layer.alignment = BoxContainer.ALIGNMENT_END
	else:
		toast_layer.anchor_top = 0.0
		toast_layer.anchor_bottom = 0.0
		toast_layer.offset_top = _hud_height + 10.0
		toast_layer.offset_bottom = _hud_height + 430.0
		toast_layer.alignment = BoxContainer.ALIGNMENT_BEGIN
	_update_toast_backdrop()


func _update_toast_backdrop() -> void:
	if toast_backdrop == null or toast_layer == null:
		return
	var bottom_mode: bool = _current_tab != "mine" or _modal_open
	var count := 0
	var content_h := 0.0
	for child in toast_layer.get_children():
		if child.is_queued_for_deletion():
			continue
		count += 1
		if child is Control:
			content_h += maxf(58.0, (child as Control).get_combined_minimum_size().y)
	if count == 0 or not bottom_mode:
		toast_backdrop.visible = false
		return
	var band_h: float = clampf(content_h + 10.0 * float(maxi(0, count - 1)) + 24.0, 78.0, 340.0)
	toast_backdrop.offset_left = 0.0
	toast_backdrop.offset_right = 0.0
	toast_backdrop.offset_top = -(_nav_height + band_h)
	toast_backdrop.offset_bottom = -_nav_height
	toast_backdrop.visible = true


func _on_root_resized() -> void:
	# La taille logique change avec l'écran : on recalcule les marges sûres.
	_apply_safe_layout(_compute_safe_insets())


func debug_set_safe_insets(left: float, top: float, right: float, bottom: float) -> void:
	_debug_safe_insets = {"left": left, "top": top, "right": right, "bottom": bottom}
	_apply_safe_layout(_compute_safe_insets())


# ---------------------------------------------------------------------------
# Construction du HUD
# ---------------------------------------------------------------------------

func _icon_button(icon_name: String, accessible_name: String, px: float = UiKit.TOUCH_MIN, variant: String = "ghost") -> Button:
	var b := UiKit.make_button("", variant, px, 30, px)
	b.accessibility_name = accessible_name
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	var ic := UiKit.make_icon(icon_name, UiKit.COL_TEXT, px * 0.5)
	var half := px * 0.25
	ic.anchor_left = 0.5
	ic.anchor_right = 0.5
	ic.anchor_top = 0.5
	ic.anchor_bottom = 0.5
	ic.offset_left = -half
	ic.offset_top = -half
	ic.offset_right = half
	ic.offset_bottom = half
	b.add_child(ic)
	return b


func _make_currency_pill(icon_name: String, caption: String, color: Color, key: String) -> PanelContainer:
	var p := UiKit.make_panel(UiKit.box(Color(0.03, 0.055, 0.125, 0.88), 26, Color(color, 0.32), 2, 16, 10, true, 10))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := UiKit.make_row(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(row)
	var ic := UiKit.make_icon(icon_name, color, 42)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var v := UiKit.make_col(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UiKit.make_label(caption, 24, UiKit.COL_MUTED, "bold"))
	var val := UiKit.make_label("0", 44, color.lightened(0.2), "num")
	v.add_child(val)
	_hud_labels[key] = val
	_hud_pills[key] = p
	return p


func _make_recommend_button() -> Button:
	## Cible tactile 48 dp, visuel en bandeau fin centré pour rester discret dans le HUD.
	var b := UiKit.make_button("", "ghost", 0.0, 24, UiKit.TOUCH_MIN)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.accessibility_name = "Recommandation"
	b.set_meta("a11y_live", true)
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, UiKit.box(Color(0, 0, 0, 0), 22, Color(0, 0, 0, 0), 0, 0, 0))
	b.add_theme_stylebox_override("focus", UiKit.box(Color(0, 0, 0, 0), 22, Color(1, 1, 1, 0.55), 3, 0, 0))
	var outer := UiKit.make_margin(0, 34, 0, 34)
	outer.anchor_left = 0.0
	outer.anchor_right = 1.0
	outer.anchor_top = 0.0
	outer.anchor_bottom = 1.0
	outer.offset_left = 0.0
	outer.offset_right = 0.0
	outer.offset_top = 0.0
	outer.offset_bottom = 0.0
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(outer)
	var capsule := PanelContainer.new()
	capsule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capsule.add_theme_stylebox_override("panel", UiKit.box(Color(1, 1, 1, 0.055), 22, Color(1, 1, 1, 0.13), 2, 0, 0, false))
	outer.add_child(capsule)
	var m := UiKit.make_margin(16, 0, 14, 0)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capsule.add_child(m)
	var row := UiKit.make_row(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(row)
	var lbl := UiKit.make_label("", 24, UiKit.COL_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.clip_text = true
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)
	var arrow := UiKit.make_label("→", 26, UiKit.COL_GOLD_SOFT, "bold")
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(arrow)
	_recommend_label = lbl
	b.pressed.connect(_on_recommend_pressed)
	return b


func _make_hud_badge(button: Button) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", UiKit.box(UiKit.COL_CORAL, 11, Color(1, 1, 1, 0.85), 2, 0, 0))
	badge.custom_minimum_size = Vector2(22, 22)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.anchor_top = 0.0
	badge.anchor_bottom = 0.0
	badge.offset_left = -30.0
	badge.offset_right = -8.0
	badge.offset_top = 8.0
	badge.offset_bottom = 30.0
	badge.visible = false
	button.add_child(badge)
	return badge


func _make_hud_action(icon_name: String, caption: String, color: Color) -> Array:
	var b := UiKit.make_button("", "ghost", 0.0, 30, UiKit.TOUCH_MIN)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	var m := UiKit.make_margin(16, 6, 14, 6)
	m.anchor_left = 0.0
	m.anchor_right = 1.0
	m.anchor_top = 0.0
	m.anchor_bottom = 1.0
	m.offset_left = 0.0
	m.offset_right = 0.0
	m.offset_top = 0.0
	m.offset_bottom = 0.0
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var row := UiKit.make_row(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_child(row)
	var ic := UiKit.make_icon(icon_name, color, 36)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var v := UiKit.make_col(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UiKit.make_label(caption, 24, UiKit.COL_MUTED, "bold"))
	var val := UiKit.make_label("—", 31, UiKit.COL_TEXT, "bold")
	val.clip_text = true
	v.add_child(val)
	return [b, val]


func _build_hud() -> void:
	hud = Control.new()
	hud.anchor_left = 0.0
	hud.anchor_right = 1.0
	hud.anchor_top = 0.0
	hud.anchor_bottom = 0.0
	hud.offset_left = 0.0
	hud.offset_right = 0.0
	hud.offset_top = 0.0
	hud.offset_bottom = _hud_height
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)

	_hud_scrim = UiKit.scrim_rect(false, _hud_height + 12.0, 0.95)
	_hud_scrim.anchor_left = 0.0
	_hud_scrim.anchor_right = 1.0
	_hud_scrim.anchor_top = 0.0
	_hud_scrim.anchor_bottom = 0.0
	_hud_scrim.offset_left = 0.0
	_hud_scrim.offset_right = 0.0
	_hud_scrim.offset_top = 0.0
	_hud_scrim.offset_bottom = _hud_height + 12.0
	hud.add_child(_hud_scrim)

	_hud_margin = UiKit.make_margin(26, 20, 26, 0)
	_hud_margin.anchor_left = 0.0
	_hud_margin.anchor_right = 1.0
	_hud_margin.anchor_top = 0.0
	_hud_margin.anchor_bottom = 1.0
	_hud_margin.offset_left = 0.0
	_hud_margin.offset_right = 0.0
	_hud_margin.offset_top = 0.0
	_hud_margin.offset_bottom = 0.0
	hud.add_child(_hud_margin)
	var v := UiKit.make_col(12)
	_hud_margin.add_child(v)

	# Ligne 1 : marque + réglages.
	var brand := UiKit.make_row(12)
	brand.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(brand)
	var logo := UiKit.make_icon("crystal", UiKit.COL_GOLD, 44)
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.add_child(logo)
	var title := UiKit.make_label(GameData.GAME_TITLE, 38, UiKit.COL_GOLD_SOFT, "display")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_child(title)
	var settings_btn := _icon_button("gear", "Réglages", UiKit.TOUCH_MIN)
	_settings_btn = settings_btn
	_settings_btn.accessibility_description = "Ouvrir les options"
	settings_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	settings_btn.pressed.connect(_on_settings_pressed)
	brand.add_child(settings_btn)

	# Ligne 2 : monnaies.
	var currencies := UiKit.make_row(12)
	v.add_child(currencies)
	currencies.add_child(_make_currency_pill("shard", "ÉCLATS", UiKit.COL_TEAL, "shards"))
	currencies.add_child(_make_currency_pill("crystal", "CRISTAUX", UiKit.COL_VIOLET, "crystals"))
	currencies.add_child(_make_currency_pill("star", "POUSSIÈRE", UiKit.COL_GOLD, "stardust"))

	# Ligne 3 : sanctuaire + rituel.
	var actions := UiKit.make_row(12)
	v.add_child(actions)
	var biome_parts: Array = _make_hud_action("map", "SANCTUAIRE", UiKit.COL_TEAL)
	var biome_btn: Button = biome_parts[0]
	_biome_btn = biome_btn
	_biome_btn.accessibility_name = "Sanctuaire"
	_biome_name_label = biome_parts[1]
	biome_btn.pressed.connect(_on_biome_pressed)
	actions.add_child(biome_btn)

	var ritual_parts: Array = _make_hud_action("gift", "RITUEL DU JOUR", UiKit.COL_GOLD)
	var ritual_btn: Button = ritual_parts[0]
	_ritual_btn = ritual_btn
	_ritual_btn.accessibility_name = "Rituel du jour"
	_ritual_name_label = ritual_parts[1]
	ritual_btn.pressed.connect(_on_ritual_pressed)
	actions.add_child(ritual_btn)

	_biome_badge = _make_hud_badge(biome_btn)
	_ritual_badge = _make_hud_badge(ritual_btn)

	# Ligne 4 : recommandation contextuelle cliquable (une seule à la fois, masquée pendant le guide).
	_recommend_btn = _make_recommend_button()
	v.add_child(_recommend_btn)
	_build_onboarding_card()


# ---------------------------------------------------------------------------
# Navigation
# ---------------------------------------------------------------------------

func _build_nav() -> void:
	nav_bar = PanelContainer.new()
	nav_bar.set_script(A11Y_GROUP)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.022, 0.04, 0.09, 0.95)
	sb.border_width_top = 2
	sb.border_color = Color(1, 1, 1, 0.09)
	sb.shadow_color = Color(0, 0, 0, 0.38)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, -6)
	nav_bar.add_theme_stylebox_override("panel", sb)
	nav_bar.anchor_left = 0.0
	nav_bar.anchor_right = 1.0
	nav_bar.anchor_top = 1.0
	nav_bar.anchor_bottom = 1.0
	nav_bar.offset_left = 0.0
	nav_bar.offset_right = 0.0
	nav_bar.offset_top = -_nav_height
	nav_bar.offset_bottom = 0.0
	nav_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(nav_bar)

	_nav_margin = UiKit.make_margin(16, 14, 16, 18)
	nav_bar.add_child(_nav_margin)
	var row := UiKit.make_row(6)
	_nav_margin.add_child(row)
	for tab in TABS:
		var nb := NavButton.new(String(tab.icon), String(tab.label))
		nb.pressed.connect(_on_tab_pressed.bind(String(tab.id)))
		row.add_child(nb)
		nav_buttons.append(nb)


func _update_nav_states(has_claim: bool, can_stars: bool, can_forge: bool, can_relic: bool, can_empire: bool = false) -> void:
	for i in nav_buttons.size():
		var nb: NavButton = nav_buttons[i]
		var id := String(TABS[i].id)
		var badge := (id == "quests" and has_claim) or (id == "stars" and can_stars) \
			or (id == "forge" and can_forge) or (id == "relics" and can_relic) or (id == "empire" and can_empire)
		nb.set_state(id == _current_tab, badge)


func _update_visibility() -> void:
	panels_root.visible = _current_tab != "mine"
	mine_view.visible = _current_tab == "mine"
	background.set_animating(_current_tab == "mine")


func show_tab(tab_id: String, show_pending: bool = true) -> void:
	if _modal_open:
		return
	if tab_id == _current_tab:
		_update_visibility()
		_refresh_hud(true)
		if tab_id == "mine" and show_pending:
			_show_pending_aurore_banner()
		return
	_current_tab = tab_id
	_panel_scroll_pos = 0
	_rebuild_panel(false)
	_update_visibility()
	_apply_toast_layout()
	_refresh_hud(true)
	if tab_id == "mine" and show_pending:
		_show_pending_aurore_banner()


func _show_pending_aurore_banner() -> void:
	if _pending_aurore_tier <= 0:
		return
	var pt := _pending_aurore_tier
	_pending_aurore_tier = 0
	mine_view.queue_banner("PALIER D'AURORE %d" % pt, VisualTiers.aurore_name(pt), VisualTiers.aurore_color(pt), 2.8)


func _on_tab_pressed(tab_id: String) -> void:
	if _modal_open or tab_id == _current_tab:
		return
	Sfx.play("ui")
	show_tab(tab_id)


func _build_onboarding_card() -> void:
	var card := UiKit.make_panel(UiKit.box(Color(0.045, 0.078, 0.16, 0.97), 28, Color(UiKit.COL_GOLD, 0.55), 2, 18, 10, true, 14), Vector2(0, ONBOARDING_CARD_H))
	card.anchor_left = 0.0
	card.anchor_right = 1.0
	card.anchor_top = 0.0
	card.anchor_bottom = 0.0
	card.offset_left = 26.0
	card.offset_right = -26.0
	card.offset_top = HUD_H + ONBOARDING_TOP_GAP
	card.offset_bottom = HUD_H + ONBOARDING_TOP_GAP + ONBOARDING_CARD_H
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.set_meta("a11y_live", true)
	card.visible = false
	hud.add_child(card)
	_onboarding_card = card


func _rebuild_onboarding_content(step: int) -> void:
	if _onboarding_card == null:
		return
	var logic = Game.logic
	var total: int = logic.onboarding_total()
	if step < 0 or step >= total:
		return
	UiKit.clear_children(_onboarding_card)
	var def: Dictionary = GameData.ONBOARDING_STEPS[step]
	var col := Color(String(def.color))
	var row := UiKit.make_row(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_onboarding_card.add_child(row)
	var badge := UiKit.make_badge(String(def.icon), col, 76.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var mid := UiKit.make_col(4)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mid)
	var head := UiKit.make_row(10)
	mid.add_child(head)
	var eyebrow := UiKit.make_label("ÉTAPE %d SUR %d" % [step + 1, total], 24, col.lightened(0.22), "bold")
	eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(eyebrow)
	var pips := UiKit.make_row(6)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in total:
		var pip := PanelContainer.new()
		pip.custom_minimum_size = Vector2(22.0, 10.0)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pip_col := col if i == step else (UiKit.COL_GREEN if i < step else Color(1, 1, 1, 0.14))
		pip.add_theme_stylebox_override("panel", UiKit.box(pip_col, 5, Color(0, 0, 0, 0), 0, 0, 0))
		pips.add_child(pip)
	head.add_child(pips)
	var title := UiKit.make_label(String(def.title), 34, UiKit.COL_TEXT, "bold")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(title)
	var desc := UiKit.make_label(String(def.desc), 26, UiKit.COL_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true)
	mid.add_child(desc)
	var skip := UiKit.make_button("Passer", "ghost", 132.0, 26, UiKit.TOUCH_MIN)
	skip.accessibility_name = "Passer le guide de démarrage"
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skip.pressed.connect(_on_onboarding_skip)
	row.add_child(skip)
	var cta := UiKit.make_button(String(def.cta), "primary", 250.0, 26, UiKit.TOUCH_MIN)
	cta.accessibility_name = String(def.cta_a11y)
	cta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cta.pressed.connect(_on_onboarding_cta)
	row.add_child(cta)
	_onboarding_cta_btn = cta
	_onboarding_skip_btn = skip


func _refresh_onboarding() -> void:
	if _onboarding_card == null or Game.state.is_empty():
		return
	var logic = Game.logic
	var st: Dictionary = Game.state
	var active: bool = logic.onboarding_active(st)
	var step: int = logic.onboarding_step_index(st)
	var total: int = logic.onboarding_total()
	if active != _onboarding_active:
		_onboarding_active = active
		_onboarding_card.visible = active
		_apply_safe_layout(_compute_safe_insets())
	if _onboarding_notified_step < 0:
		_onboarding_notified_step = step
	elif step > _onboarding_notified_step:
		var old_step := _onboarding_notified_step
		_onboarding_notified_step = step
		if not logic.onboarding_skipped(st):
			if step >= total:
				_toast("Guide terminé : les %d étapes sont validées !" % total, "gold", 4.0)
			elif old_step >= 0 and old_step < total:
				var cur_def: Dictionary = logic.onboarding_step_def(st)
				_toast("Étape validée ! Guide : étape %d sur %d — %s." % [step + 1, total, String(cur_def.get("title", ""))], "teal", 3.6)
	elif step < _onboarding_notified_step:
		_onboarding_notified_step = step
	if not active:
		_onboarding_shown_step = -1
		return
	if step != _onboarding_shown_step or _onboarding_cta_btn == null:
		_onboarding_shown_step = step
		_rebuild_onboarding_content(step)


func _on_onboarding_cta() -> void:
	if not Game.logic.onboarding_active(Game.state):
		return
	var step: int = Game.logic.onboarding_step_index(Game.state)
	var def: Dictionary = Game.logic.onboarding_step_def(Game.state)
	if def.is_empty():
		return
	if step == 0:
		if _current_tab != "mine":
			show_tab("mine")
		_tap()
		return
	var tab := String(def.get("tab", ""))
	if tab == "":
		return
	# Le guide ouvre le sous-onglet utile même si le joueur en avait laissé un autre.
	var guide_sub := ""
	if tab == "empire":
		guide_sub = "machines"
	elif tab == "stars":
		guide_sub = "renaissance"
	if tab != _current_tab:
		Sfx.play("ui")
		if guide_sub != "":
			_apply_recommended_subtab(tab, guide_sub)
		show_tab(tab)
	elif guide_sub != "" and _apply_recommended_subtab(tab, guide_sub):
		Sfx.play("ui")
		_panel_scroll_pos = 0
		_rebuild_panel(false)
	else:
		Sfx.play("ui")
		_toast("Guide : " + String(def.get("desc", "")), "gold", 3.0)


func _on_onboarding_skip() -> void:
	if Game.skip_onboarding():
		Sfx.play("ui")
		_toast("Guide masqué. Réactive-le dans Réglages.", "info", 3.0)
	else:
		Sfx.play("error")


func _on_onboarding_resume() -> void:
	if Game.resume_onboarding():
		Sfx.play("ui")
		if _modal_open:
			close_modal()
		_toast("Guide de démarrage repris.", "info", 3.0)
	else:
		Sfx.play("error")


func _rebuild_panel(keep_scroll: bool = true) -> void:
	if keep_scroll and panels_root.get_child_count() > 0:
		for child in panels_root.get_children():
			if child is ScrollContainer:
				_panel_scroll_pos = int((child as ScrollContainer).scroll_vertical)
				break
	var focused := get_viewport().gui_get_focus_owner()
	var restore_focus_id := ""
	if focused != null and panels_root.is_ancestor_of(focused) and focused.has_meta("focus_id"):
		restore_focus_id = String(focused.get_meta("focus_id"))
	UiKit.clear_children(panels_root)
	if _current_tab == "mine":
		return
	var veil := ColorRect.new()
	veil.color = Color(0.02, 0.035, 0.085, 0.62)
	veil.anchor_left = 0.0
	veil.anchor_right = 1.0
	veil.anchor_top = 0.0
	veil.anchor_bottom = 1.0
	veil.offset_left = 0.0
	veil.offset_right = 0.0
	veil.offset_top = 0.0
	veil.offset_bottom = 0.0
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panels_root.add_child(veil)
	var panel: Control = null
	match _current_tab:
		"forge":
			panel = PanelBuilders.build_forge(Game.state, _on_buy_upgrade)
		"empire":
			if not PanelBuilders._has_subtab(PanelBuilders.empire_subtabs(Game.state), _empire_subtab):
				_empire_subtab = "machines"
			panel = PanelBuilders.build_empire(Game.state, _empire_subtab, _on_buy_machine, _on_buy_tech, _on_switch_empire_subtab, _on_buy_eternal, _on_machine_mode, _on_install_module, _on_refine, _on_buy_eternal_spec, _on_respec_eternal_specs)
		"relics":
			panel = PanelBuilders.build_relics(Game.state, _on_refine_relic, _on_switch_relics_subtab, _relics_subtab)
		"stars":
			panel = PanelBuilders.build_stars(Game.state, _on_buy_constellation, _on_prestige_pressed, _on_buy_seal, _on_buy_stardust_well, _on_assisted_toggle, _on_assisted_threshold, _on_assisted_confirm, _on_choose_doctrine, _stars_subtab, _on_switch_stars_subtab)
		"quests":
			if not PanelBuilders._has_subtab(PanelBuilders.quests_subtabs(Game.state), _quests_subtab):
				_quests_subtab = "today"
			panel = PanelBuilders.build_quests(Game.state, _on_claim_quest, _on_claim_blessing, _on_claim_achievement, Game.today(), Game.yesterday(), _on_claim_milestone, _on_claim_challenge, _on_expedition_open, _on_start_eternal_challenge, _on_claim_eternal_challenge, _on_abandon_eternal_challenge, _on_set_active_contract, _on_claim_contract, _quests_subtab, _on_switch_quests_subtab)
	if panel != null:
		panels_root.add_child(panel)
		if panel is ScrollContainer:
			(panel as ScrollContainer).set_deferred("scroll_vertical", _panel_scroll_pos)
		if restore_focus_id != "":
			call_deferred("_restore_panel_focus", restore_focus_id)


func _restore_panel_focus(focus_id: String) -> void:
	if _modal_open or _current_tab == "mine" or panels_root == null:
		return
	var found := _find_focus_control(panels_root, focus_id)
	if found != null:
		found.grab_focus()


# ---------------------------------------------------------------------------
# Boucle et entrées
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if Game.state.is_empty():
		return
	var now: float = Game.now()
	var st: Dictionary = Game.state
	var events: Array = []
	if Game.logic.needs_tick(st):
		events = Game.tick(delta)
	elif float(st.get("fever_end", 0.0)) > 0.0 and now >= float(st.fever_end):
		st.fever_end = 0.0
	mine_view.game_state = st
	mine_view.current_time = now
	if not events.is_empty():
		var hints: Array = []
		for ev in events:
			mine_view.play_auto(ev)
			if bool(ev.get("broke", false)):
				Sfx.play("shatter", 0.9, -4.0)
				if String(ev.get("kind", "")) == "boss":
					Sfx.play("boss_defeat", 1.0, -3.0)
			if bool(ev.get("fever_started", false)):
				Sfx.play("fever")
			if String(ev.get("relic_drop", "")) != "":
				Sfx.play("relic")
				var rd: Dictionary = GameData.relic(String(ev.relic_drop))
				_toast("Relique trouvée : " + String(rd.get("name", "Relique")), "gold")
			if bool(ev.get("boss_spawned", false)):
				Sfx.play("boss_spawn", 0.95, -4.0)
			_announce_events(ev)
			var ev_hints: Array = ev.get("hints", [])
			hints.append_array(ev_hints)
		if not hints.is_empty():
			_show_hints(hints)
	var biome := int(st.current_biome)
	if biome != _last_biome:
		_last_biome = biome
		background.set_biome(biome)
	background.set_energy(1.0 if Game.logic.is_fever(st, now) else 0.0)
	_hud_timer += delta
	if not events.is_empty() or _hud_timer >= 0.1:
		_hud_timer = 0.0
		_refresh_hud()
	_update_assisted_prestige()


func _update_assisted_prestige() -> void:
	if Game.state.is_empty():
		return
	var st: Dictionary = Game.state
	if not Game.logic.assisted_prestige_ready(st):
		_assisted_prompted = false
		return
	if _modal_open:
		return
	if not Game.logic.assisted_prestige_confirm(st):
		Game.check_assisted_prestige()
		return
	if _assisted_prompted:
		return
	_assisted_prompted = true
	_open_modal("prestige_assist_confirm")


func _is_in_mine_area(pos: Vector2) -> bool:
	return pos.y > _hud_height and pos.y < size.y - _nav_height


func _unhandled_input(event: InputEvent) -> void:
	if _modal_open:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()
		return
	if _current_tab != "mine":
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _is_in_mine_area(st.position):
			_tap()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _is_in_mine_area(mb.position):
			_tap()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.keycode == KEY_SPACE or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER):
			_tap()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _modal_open:
			close_modal()
		elif _current_tab != "mine":
			show_tab("mine")
		else:
			Game.persist()
			get_tree().quit()


func _tap() -> void:
	if _modal_open or _current_tab != "mine" or Game.state.is_empty():
		return
	var ev: Dictionary = Game.tap_now()
	mine_view.game_state = Game.state
	mine_view.current_time = Game.now()
	mine_view.play_tap(ev)
	var kind := String(ev.get("kind", "normal"))
	if bool(ev.get("crit", false)):
		Sfx.play("crit")
	elif bool(ev.get("weak_point", false)):
		Sfx.play("crit")
		Game.vibrate(14)
	elif kind == "boss":
		Sfx.play("boss_hit")
	else:
		Sfx.play("hit")
	if bool(ev.get("broke", false)):
		Sfx.play("shatter")
		if kind == "boss":
			Sfx.play("boss_defeat")
		Game.vibrate(28 if kind == "boss" else 16)
	else:
		Game.vibrate(10 if bool(ev.get("crit", false)) else 6)
	if bool(ev.get("fever_started", false)):
		Sfx.play("fever")
	if String(ev.get("relic_drop", "")) != "":
		Sfx.play("relic")
		var rd: Dictionary = GameData.relic(String(ev.relic_drop))
		_toast("Relique trouvée : " + String(rd.get("name", "Relique")), "gold")
	elif bool(ev.get("duplicate_relic", false)):
		var cd := int(ev.get("duplicate_crystals", 0))
		_toast("Relique déjà possédée : +%d cristal%s" % [cd, "s" if cd > 1 else ""], "violet")
	if bool(ev.get("boss_spawned", false)):
		Sfx.play("boss_spawn")
	_announce_events(ev)
	var tap_hints: Array = ev.get("hints", [])
	_show_hints(tap_hints)
	_refresh_hud()


func _announce_events(ev: Dictionary) -> void:
	var disc = ev.get("discovery", {})
	if disc is Dictionary and not disc.is_empty():
		var rare := bool(disc.get("rare", false))
		var rw: Dictionary = disc.get("rewards", {})
		_toast(("Minerai rare découvert : " if rare else "Nouveau minerai : ") + String(disc.get("name", "")) + "  •  " + PanelBuilders._reward_text(rw), "gold" if rare else "teal", 3.0)
		if bool(disc.get("completed_depth", false)):
			_toast("Collection complète : " + String(disc.get("depth_name", "Profondeur")), "gold", 3.2)
		if bool(disc.get("completed_biome", false)):
			_toast("Codex du sanctuaire complété !", "gold", 3.4)
	if String(ev.get("boss_phase_name", "")) != "":
		_toast("Phase %d — %s : %s" % [int(ev.get("boss_phase", 2)), String(ev.get("boss_phase_name", "")), String(ev.get("boss_mechanic_desc", ""))], "coral", 3.6)
	if String(ev.get("event_started", "")) != "":
		var edef: Dictionary = GameData.event_def(String(ev.event_started))
		_toast("Événement : %s — %s" % [String(edef.get("name", "")), String(edef.get("desc", ""))], "gold", 3.4)
	if bool(ev.get("legendary", false)):
		_toast("Gardien légendaire vaincu !", "gold", 3.0)


func _cheapest_relic_refine_cost() -> int:
	var best := -1
	for def in GameData.RELICS:
		var cost: int = Game.logic.relic_refine_cost(Game.state, String(def.id))
		if cost >= 0 and (best < 0 or cost < best):
			best = cost
	return best


func _show_hints(hints: Array) -> void:
	for hint in hints:
		match String(hint):
			"forge":
				var forge_cost: int = Game.logic.get_upgrade_cost(Game.state, "pickaxe")
				if forge_cost > 0 and int(Game.state.shards) < forge_cost:
					_toast("Indice : %s éclats pour améliorer ton pic dans la Forge." % GameData.format_number(forge_cost), "gold", 6.0)
				else:
					_toast("Indice : va dans la Forge pour améliorer ton pic.", "gold", 6.0)
			"relic":
				var relic_cost: int = _cheapest_relic_refine_cost()
				if relic_cost > 0 and int(Game.state.crystals) < relic_cost:
					_toast("Indice : %d cristaux pour affiner ta relique dans l'onglet Reliques." % relic_cost, "violet", 6.0)
				else:
					_toast("Indice : affine ta relique dans l'onglet Reliques.", "violet", 6.0)


# ---------------------------------------------------------------------------
# HUD dynamique
# ---------------------------------------------------------------------------

func _refresh_hud(force: bool = false) -> void:
	if Game.state.is_empty():
		return
	var st: Dictionary = Game.state
	var vals := {
		"shards": GameData.format_number(int(st.shards)),
		"crystals": GameData.format_number(int(st.crystals)),
		"stardust": GameData.format_number(int(st.stardust)),
	}
	for k in vals.keys():
		if force or String(_hud_cache.get(k, "")) != String(vals[k]):
			_hud_cache[k] = vals[k]
			var lbl: Label = _hud_labels.get(k, null)
			if lbl != null:
				lbl.text = String(vals[k])
	# Divulgation progressive : une monnaie n'apparaît qu'une fois rencontrée.
	var stats: Dictionary = st.get("stats", {}) if st.get("stats", {}) is Dictionary else {}
	var pill_vis := {
		"crystals": int(st.crystals) > 0 or Game.logic.relics_owned(st) > 0 or int(stats.get("prestiges", 0)) > 0,
		"stardust": int(st.stardust) > 0 or int(stats.get("prestiges", 0)) > 0 or int(stats.get("stardust_earned", 0)) > 0 or int(st.get("stardust_well_level", 0)) > 0,
	}
	for k in pill_vis.keys():
		if force or _hud_cache.get("vis_" + k, null) != pill_vis[k]:
			_hud_cache["vis_" + k] = pill_vis[k]
			var pill: Control = _hud_pills.get(k, null)
			if pill != null:
				pill.visible = bool(pill_vis[k])
	var biome_def := GameData.biome(int(st.current_biome))
	var bname := String(biome_def.name)
	if force or String(_hud_cache.get("biome", "")) != bname:
		_hud_cache["biome"] = bname
		if _biome_name_label != null:
			_biome_name_label.text = bname
	var rec_info: Dictionary = Game.logic.recommended_action_info(st)
	var rec_txt := String(rec_info.get("text", ""))
	if force or String(_hud_cache.get("recommend", "")) != rec_txt:
		_hud_cache["recommend"] = rec_txt
		if _recommend_label != null:
			_recommend_label.text = rec_txt
	if _recommend_btn != null:
		_recommend_btn.accessibility_name = "Recommandation : " + rec_txt
		var rec_modal := String(rec_info.get("modal", ""))
		var rec_tab := String(rec_info.get("tab", ""))
		if rec_modal == "biomes":
			_recommend_btn.accessibility_description = "Ouvrir la carte des sanctuaires"
		elif rec_tab != "" and rec_tab != _current_tab:
			_recommend_btn.accessibility_description = "Aller à l'onglet " + _tab_label(rec_tab)
		else:
			_recommend_btn.accessibility_description = ""
	_refresh_onboarding()
	var preview: Dictionary = Game.logic.blessing_preview(st, Game.today(), Game.yesterday())
	var claimable := bool(preview.claimable)
	var rtxt := "Récompense prête" if claimable else "Revenez demain"
	if force or String(_hud_cache.get("ritual", "")) != rtxt:
		_hud_cache["ritual"] = rtxt
		if _ritual_name_label != null:
			_ritual_name_label.text = rtxt
			_ritual_name_label.add_theme_color_override("font_color", UiKit.COL_GOLD if claimable else UiKit.COL_TEXT)
	if _ritual_badge != null:
		_ritual_badge.visible = claimable
	var has_claim: bool = Game.logic.has_any_claim(st, Game.today(), Game.yesterday())
	var can_stars: bool = Game.logic.can_prestige(st) or Game.logic.can_buy_stardust_well(st)
	var can_forge: bool = Game.logic.can_buy_any_upgrade(st)
	var can_relic: bool = Game.logic.can_refine_any_relic(st)
	var can_unlock: bool = Game.logic.can_unlock_any_biome(st)
	var can_empire: bool = Game.logic.can_buy_any_machine(st) or Game.logic.can_buy_any_tech(st) or Game.logic.can_buy_eternal(st)
	if _biome_badge != null:
		_biome_badge.visible = can_unlock
	if _biome_btn != null:
		_biome_btn.accessibility_name = "Sanctuaire, " + bname
		_biome_btn.accessibility_description = "Nouveau sanctuaire abordable" if can_unlock else ""
	if _ritual_btn != null:
		_ritual_btn.accessibility_description = "Récompense prête" if claimable else "Revenez demain"
	if force or _hud_cache.get("claim", null) != has_claim or _hud_cache.get("can_stars", null) != can_stars \
			or _hud_cache.get("can_forge", null) != can_forge or _hud_cache.get("can_relic", null) != can_relic \
			or _hud_cache.get("can_empire", null) != can_empire:
		_hud_cache["claim"] = has_claim
		_hud_cache["can_stars"] = can_stars
		_hud_cache["can_forge"] = can_forge
		_hud_cache["can_relic"] = can_relic
		_hud_cache["can_empire"] = can_empire
		_update_nav_states(has_claim, can_stars, can_forge, can_relic, can_empire)
	# Paliers visuels (pickaxe, Résonance, Sentinelle, Fortune, Aurore, reliques).
	var tfp := VisualTiers.fingerprint(st)
	if force or tfp != _tiers_fp:
		var first := _tiers_fp == -1
		_tiers_fp = tfp
		var tiers := VisualTiers.tiers_for_state(st)
		mine_view.set_visual_tiers(tiers)
		background.set_visual_tiers(int(tiers.aurore), int(tiers.fortune), first)


# ---------------------------------------------------------------------------
# Signaux du jeu
# ---------------------------------------------------------------------------

func _on_state_changed() -> void:
	_refresh_hud(true)
	if _modal_open:
		if _modal_kind == "biomes" or _modal_kind == "expedition":
			_rebuild_modal()
		return
	if _current_tab != "mine":
		_rebuild_panel()


func _tab_label(tab_id: String) -> String:
	for tab in TABS:
		if String(tab.id) == tab_id:
			return String(tab.label)
	return ""


func _apply_recommended_subtab(tab: String, sub: String) -> bool:
	## Ouvre directement le bon sous-onglet quand la recommandation vise un onglet à sous-menus.
	if sub == "":
		return false
	if tab == "empire" and PanelBuilders._has_subtab(PanelBuilders.empire_subtabs(Game.state), sub) and _empire_subtab != sub:
		_empire_subtab = sub
		return true
	if tab == "stars" and _stars_subtab != sub:
		_stars_subtab = sub
		return true
	if tab == "quests" and PanelBuilders._has_subtab(PanelBuilders.quests_subtabs(Game.state), sub) and _quests_subtab != sub:
		_quests_subtab = sub
		return true
	if tab == "relics" and _relics_subtab != sub:
		_relics_subtab = sub
		return true
	return false


func _on_recommend_pressed() -> void:
	if _modal_open or Game.state.is_empty():
		return
	var info: Dictionary = Game.logic.recommended_action_info(Game.state)
	if String(info.get("modal", "")) == "biomes":
		Sfx.play("ui")
		_open_modal("biomes")
		return
	var tab := String(info.get("tab", ""))
	if tab == "":
		return
	var changed := _apply_recommended_subtab(tab, String(info.get("subtab", "")))
	if tab == _current_tab:
		if changed:
			Sfx.play("ui")
			_panel_scroll_pos = 0
			_rebuild_panel(false)
		else:
			_refresh_hud(true)
		return
	Sfx.play("ui")
	show_tab(tab)


func _on_switch_empire_subtab(subtab: String) -> void:
	if _empire_subtab == subtab:
		return
	if not PanelBuilders._has_subtab(PanelBuilders.empire_subtabs(Game.state), subtab):
		return
	_empire_subtab = subtab
	Sfx.play("ui")
	_panel_scroll_pos = 0
	_rebuild_panel(false)


func _on_switch_stars_subtab(subtab: String) -> void:
	if _stars_subtab == subtab:
		return
	_stars_subtab = subtab
	Sfx.play("ui")
	_panel_scroll_pos = 0
	_rebuild_panel(false)


func _on_switch_quests_subtab(subtab: String) -> void:
	if _quests_subtab == subtab:
		return
	if not PanelBuilders._has_subtab(PanelBuilders.quests_subtabs(Game.state), subtab):
		return
	_quests_subtab = subtab
	Sfx.play("ui")
	_panel_scroll_pos = 0
	_rebuild_panel(false)


func _on_switch_relics_subtab(subtab: String) -> void:
	if _relics_subtab == subtab:
		return
	_relics_subtab = subtab
	Sfx.play("ui")
	_panel_scroll_pos = 0
	_rebuild_panel(false)


func _on_daily_changed() -> void:
	_refresh_hud(true)
	if not _modal_open and _current_tab == "quests":
		_rebuild_panel()


func _on_settings_changed() -> void:
	Sfx.apply_settings(Game.state.settings)
	if _modal_open and _modal_kind == "settings":
		_rebuild_modal()


func _on_offline_ready(info: Dictionary) -> void:
	if int(info.get("shards", 0)) > 0 or int(info.get("research", 0)) > 0 or int(info.get("cores", 0)) > 0:
		Game.consume_offline()
		_open_offline_modal(info)


func _show_startup_note() -> void:
	if Game.load_note != "":
		_toast(Game.load_note, "info")
		Game.load_note = ""


func _check_startup_offline() -> void:
	if not Game.pending_offline.is_empty() and (int(Game.pending_offline.get("shards", 0)) > 0 or int(Game.pending_offline.get("research", 0)) > 0 or int(Game.pending_offline.get("cores", 0)) > 0):
		var info: Dictionary = Game.consume_offline()
		_open_offline_modal(info)


# ---------------------------------------------------------------------------
# Actions de jeu
# ---------------------------------------------------------------------------

func _on_buy_upgrade(id: String) -> void:
	var before_tier := VisualTiers.upgrade_tier(Game.state, id)
	var before_global := VisualTiers.global_tier(Game.state)
	if Game.buy_upgrade(id):
		Game.vibrate(12)
		var after_tier := VisualTiers.upgrade_tier(Game.state, id)
		var after_global := VisualTiers.global_tier(Game.state)
		var leveled := after_tier > before_tier
		Sfx.play("unlock" if leveled else "buy")
		if leveled:
			_toast("Palier %d : %s" % [after_tier, VisualTiers.upgrade_name(id, after_tier)], "teal", 2.8)
		if after_global > before_global:
			Sfx.play("unlock")
			Game.vibrate(24)
			_toast("Palier d'aurore %d : %s" % [after_global, VisualTiers.aurore_name(after_global)], "gold", 3.0)
			if _current_tab == "mine":
				mine_view.show_banner("PALIER D'AURORE %d" % after_global, VisualTiers.aurore_name(after_global), VisualTiers.aurore_color(after_global), 2.8)
			else:
				_pending_aurore_tier = after_global
	else:
		Sfx.play("error")


func _on_refine_relic(id: String) -> void:
	if Game.refine_relic(id):
		Sfx.play("relic")
		Game.vibrate(16)
	else:
		Sfx.play("error")


func _on_buy_constellation(id: String) -> void:
	if Game.buy_constellation(id):
		Sfx.play("buy")
		Game.vibrate(14)
	else:
		Sfx.play("error")


func _on_buy_machine(id: String) -> void:
	if Game.buy_machine(id):
		Sfx.play("buy")
		Game.vibrate(12)
		var def: Dictionary = GameData.machine(id)
		_toast("Installation construite : " + String(def.get("name", "")), "violet")
	else:
		Sfx.play("error")


func _on_buy_tech(id: String) -> void:
	if Game.buy_tech(id):
		Sfx.play("unlock")
		Game.vibrate(16)
		var def: Dictionary = GameData.tech(id)
		_toast("Technologie étudiée : " + String(def.get("name", "")), "teal")
	else:
		Sfx.play("error")


func _on_buy_seal(id: String) -> void:
	if Game.buy_seal(id):
		Sfx.play("unlock")
		Game.vibrate(24)
		var def: Dictionary = GameData.seal(id)
		_toast("Sceau gravé : " + String(def.get("name", "")), "gold")
	else:
		Sfx.play("error")


func _on_buy_stardust_well() -> void:
	if Game.buy_stardust_well():
		Sfx.play("unlock")
		Game.vibrate(22)
		_toast("Puits stellaire niveau %d" % Game.logic.stardust_well_level(Game.state), "gold")
	else:
		Sfx.play("error")


func _on_buy_eternal() -> void:
	if Game.buy_eternal():
		Sfx.play("unlock")
		Game.vibrate(24)
		_toast("Forge primordiale niveau %d" % Game.logic.eternal_level(Game.state), "violet")
	else:
		Sfx.play("error")


func _on_choose_doctrine(id: String) -> void:
	if Game.choose_doctrine(id):
		Sfx.play("ui")
		Game.vibrate(8)
		var def: Dictionary = GameData.doctrine(id)
		var title := String(def.get("name", "Cycle neutre")) if not def.is_empty() else "Cycle neutre"
		var active_now := int(Game.state.get("stats", {}).get("prestiges", 0)) <= 0
		_toast(("Doctrine appliquée : " if active_now else "Doctrine du prochain cycle : ") + title, "gold")
		if _modal_open and (_modal_kind == "prestige_confirm" or _modal_kind == "prestige_assist_confirm"):
			_rebuild_modal()
	else:
		Sfx.play("error")


func _on_machine_mode(id: String) -> void:
	if Game.cycle_machine_mode(id):
		Sfx.play("ui")
		var mdef: Dictionary = GameData.machine(id)
		var mode_def: Dictionary = GameData.machine_mode_def(id, Game.logic.machine_mode(Game.state, id))
		_toast("%s : mode %s" % [String(mdef.get("name", "")), String(mode_def.get("name", ""))], "violet")
	else:
		Sfx.play("error")


func _on_install_module(id: String) -> void:
	if Game.install_module(id):
		Sfx.play("unlock")
		Game.vibrate(18)
		var mdef: Dictionary = GameData.machine(id)
		_toast("Module installé sur %s" % String(mdef.get("name", "")), "teal")
	else:
		Sfx.play("error")


func _on_refine(id: String) -> void:
	var res: Dictionary = Game.refine_recipe(id)
	if bool(res.get("ok", false)):
		Sfx.play("claim")
		Game.vibrate(12)
		var def: Dictionary = GameData.recipe(id)
		_toast("%s : +%s %s" % [String(def.get("name", "")), GameData.format_number(int(res.get("amount", 0))), PanelBuilders._recipe_out_label(String(res.get("out", "")))], "teal")
	else:
		Sfx.play("error")


func _on_buy_eternal_spec(id: String) -> void:
	if Game.buy_eternal_spec(id):
		Sfx.play("unlock")
		Game.vibrate(22)
		var def: Dictionary = GameData.eternal_spec(id)
		_toast("Spécialisation %s niveau %d" % [String(def.get("name", "")), Game.logic.eternal_spec_level(Game.state, id)], "violet")
	else:
		Sfx.play("error")


func _on_respec_eternal_specs() -> void:
	if Game.respec_eternal_specs():
		Sfx.play("ui")
		Game.vibrate(16)
		_toast("Spécialisations éternelles réinitialisées (%d noyaux)" % Game.logic.eternal_respec_cost(Game.state), "info")
	else:
		Sfx.play("error")


func _on_expedition_open() -> void:
	if Game.logic.expeditions_unlocked(Game.state):
		_open_modal("expedition")
	else:
		Sfx.play("error")


func _on_expedition_start(idx: int) -> void:
	if Game.expedition_start(idx):
		Sfx.play("unlock")
		Game.vibrate(16)
		var diff: Dictionary = GameData.expedition_difficulty(idx)
		_toast("Expédition lancée : " + String(diff.get("name", "")), "coral")
	else:
		Sfx.play("error")


func _on_expedition_strike() -> void:
	var res: Dictionary = Game.expedition_strike_now()
	if not bool(res.get("ok", false)):
		Sfx.play("error")
		return
	var crit := bool(res.get("crit", false))
	var weak := bool(res.get("weak_point", false))
	if crit or weak:
		Sfx.play("crit")
	else:
		Sfx.play("hit")
	Game.vibrate(20 if crit or weak else 8)
	if bool(res.get("broke", false)):
		Sfx.play("shatter")
		var loot: Dictionary = res.get("loot", {})
		if bool(res.get("completed", false)):
			Sfx.play("claim")
			Game.vibrate(36)
			close_modal()
			_toast("Expédition terminée ! " + PanelBuilders._exp_reward_summary(loot), "gold", 4.0)
		else:
			_toast("Salle franchie : " + PanelBuilders._exp_reward_summary(loot), "teal", 2.6)


func _on_expedition_buff(idx: int) -> void:
	if Game.expedition_choose_buff(idx):
		Sfx.play("ui")
		Game.vibrate(10)
		_toast("Bonus d'expédition choisi", "gold")
	else:
		Sfx.play("error")


func _on_expedition_abandon() -> void:
	if Game.expedition_abandon():
		Sfx.play("ui")
		_toast("Expédition abandonnée", "info")
	else:
		Sfx.play("error")


func _on_claim_challenge() -> void:
	var res: Dictionary = Game.claim_challenge()
	if bool(res.get("ok", false)):
		Sfx.play("claim")
		Game.vibrate(18)
		_toast("Défi de rendement %d terminé : +%s noyaux, +%s savoir" % [int(res.tier) + 1, GameData.format_number(int(res.cores)), GameData.format_number(int(res.research))], "teal")
	else:
		Sfx.play("error")


func _on_set_active_contract(id: String) -> void:
	if Game.set_active_contract(id):
		Sfx.play("ui")
		Game.vibrate(8)
		var def: Dictionary = GameData.contract(id)
		_toast("Contrat principal : %s" % String(def.get("name", "Contrat")), "gold")
	else:
		Sfx.play("error")


func _on_claim_contract(id: String) -> void:
	var res: Dictionary = Game.claim_contract(id)
	if bool(res.get("ok", false)):
		Sfx.play("claim")
		Game.vibrate(18)
		var def: Dictionary = GameData.contract(id)
		_toast("Contrat réclamé : %s (palier %d) • %s" % [String(def.get("name", "Contrat")), int(res.get("tier", 0)) + 1, PanelBuilders._contract_reward_text(res.get("reward", {}))], "gold", 3.4)
	else:
		Sfx.play("error")


func _on_claim_mastery(biome_idx: int) -> void:
	var res: Dictionary = Game.claim_biome_mastery(biome_idx)
	if bool(res.get("ok", false)):
		Sfx.play("claim")
		Game.vibrate(18)
		var b: Dictionary = GameData.biome(int(res.biome))
		_toast("Maîtrise %s %d/%d : +%d noyaux, +%d cristaux, +%d savoir" % [String(b.short), int(res.tier), GameData.BIOME_MASTERY_MAX_TIER, int(res.cores), int(res.crystals), int(res.research)], "gold")
	else:
		Sfx.play("error")


func _on_start_eternal_challenge(id: String) -> void:
	if Game.start_eternal_challenge(id):
		Sfx.play("unlock")
		Game.vibrate(16)
		var def: Dictionary = GameData.eternal_challenge(id)
		_toast("Défi éternel lancé : %s" % String(def.get("name", "Défi")), "coral")
	else:
		Sfx.play("error")


func _on_claim_eternal_challenge() -> void:
	var res: Dictionary = Game.claim_eternal_challenge()
	if bool(res.get("ok", false)):
		Sfx.play("claim")
		Game.vibrate(18)
		var def: Dictionary = GameData.eternal_challenge(String(res.id))
		_toast("Défi éternel terminé : %s — +%s noyaux, +%s savoir, +%s cristaux" % [String(def.get("name", "Défi")), GameData.format_number(int(res.cores)), GameData.format_number(int(res.research)), GameData.format_number(int(res.crystals))], "coral")
	else:
		Sfx.play("error")


func _on_abandon_eternal_challenge() -> void:
	if Game.abandon_eternal_challenge():
		Sfx.play("ui")
		_toast("Défi éternel abandonné : progression perdue", "info")
	else:
		Sfx.play("error")


func _on_unlock_depth(biome_idx: int, depth_idx: int) -> void:
	if Game.unlock_depth(biome_idx, depth_idx):
		Sfx.play("unlock")
		Game.vibrate(24)
		var b: Dictionary = GameData.biome(biome_idx)
		var dep: Dictionary = GameData.depth_def(biome_idx, depth_idx)
		close_modal()
		show_tab("mine", false)
		mine_view.show_banner("NOUVELLE PROFONDEUR", String(dep.name), Color(String(b.colors.primary)), 2.4)
		_show_pending_aurore_banner()
		_toast("Profondeur débloquée : " + String(dep.name), "teal")
	else:
		Sfx.play("error")


func _on_travel_depth(biome_idx: int, depth_idx: int) -> void:
	if Game.travel_depth(biome_idx, depth_idx):
		Sfx.play("ui")
		var b: Dictionary = GameData.biome(biome_idx)
		var dep: Dictionary = GameData.depth_def(biome_idx, depth_idx)
		close_modal()
		show_tab("mine", false)
		mine_view.show_banner("VOYAGE", "%s · %s" % [String(b.short), String(dep.name)], Color(String(b.colors.primary)), 2.0)
		_show_pending_aurore_banner()
	else:
		Sfx.play("error")


func _on_claim_milestone(id: String) -> void:
	if Game.claim_milestone(id):
		Sfx.play("claim")
		Game.vibrate(18)
		var def: Dictionary = GameData.milestone(id)
		_toast("Chronique : %s • %s" % [String(def.get("name", "")), PanelBuilders._reward_text(def.get("reward", {}))], "gold")
	else:
		Sfx.play("error")


func _on_prestige_pressed() -> void:
	if Game.logic.can_prestige(Game.state):
		_open_modal("prestige_confirm")
	else:
		Sfx.play("error")


func _confirm_prestige() -> void:
	close_modal()
	_pending_aurore_tier = 0
	mine_view.clear_banner_queue()
	var reward: int = Game.prestige()
	if reward > 0:
		Sfx.play("prestige")
		Game.vibrate(45)
		show_tab("mine")
		mine_view.show_banner("RENAISSANCE", "Poussière stellaire +%d" % reward, UiKit.COL_GOLD, 2.8)
		_toast("Nouvelle ère commencée", "gold")
	else:
		Sfx.play("error")


func _on_assisted_toggle() -> void:
	var enabled: bool = Game.logic.assisted_prestige_enabled(Game.state)
	if Game.set_assisted_prestige_enabled(not enabled):
		Sfx.play("ui")
		_toast("Renaissance assistée : %s" % ("désactivée" if enabled else "activée"), "gold" if not enabled else "info")
	else:
		Sfx.play("error")


func _on_assisted_threshold(steps: int) -> void:
	if Game.adjust_assisted_prestige_threshold(steps):
		Sfx.play("ui")
	else:
		Sfx.play("error")


func _on_assisted_confirm() -> void:
	var value: bool = Game.logic.assisted_prestige_confirm(Game.state)
	if Game.set_assisted_prestige_confirm(not value):
		Sfx.play("ui")
	else:
		Sfx.play("error")


func _on_assisted_prestige_later() -> void:
	_assisted_prompted = true
	close_modal()
	_toast("Renaissance assistée reportée : confirme depuis l'onglet Étoiles.", "info")


func _on_assisted_prestige_done(reward: int) -> void:
	if _modal_open and (_modal_kind == "prestige_confirm" or _modal_kind == "prestige_assist_confirm"):
		close_modal()
	_pending_aurore_tier = 0
	mine_view.clear_banner_queue()
	Sfx.play("prestige")
	Game.vibrate(36)
	if _current_tab == "mine":
		mine_view.show_banner("RENAISSANCE ASSISTÉE", "Poussière stellaire +%d" % reward, UiKit.COL_GOLD, 2.6)
	_toast("Renaissance assistée : poussière stellaire +%d" % reward, "gold", 2.8)


func _on_unlock_biome(idx: int) -> void:
	if Game.unlock_biome(idx):
		Sfx.play("unlock")
		Game.vibrate(24)
		var b: Dictionary = GameData.biome(idx)
		close_modal()
		show_tab("mine", false)
		mine_view.show_banner("NOUVEAU SANCTUAIRE", String(b.name), Color(String(b.colors.primary)), 2.4)
		_show_pending_aurore_banner()
		_toast("Sanctuaire débloqué : " + String(b.name), "teal")
	else:
		Sfx.play("error")


func _on_travel_biome(idx: int) -> void:
	if Game.travel_biome(idx):
		Sfx.play("ui")
		var b: Dictionary = GameData.biome(idx)
		close_modal()
		show_tab("mine", false)
		mine_view.show_banner("VOYAGE", String(b.name), Color(String(b.colors.primary)), 2.0)
		_show_pending_aurore_banner()
	else:
		Sfx.play("error")


func _on_claim_quest(index: int) -> void:
	var res: Dictionary = Game.claim_quest(index)
	if bool(res.get("ok", false)):
		Sfx.play("claim")
		Game.vibrate(18)
		var cq := int(res.crystals)
		_toast("Quête terminée : +%s éclats, +%d cristal%s" % [GameData.format_number(int(res.shards)), cq, "s" if cq > 1 else ""], "teal")
	else:
		Sfx.play("error")


func _on_claim_blessing() -> void:
	var res: Dictionary = Game.claim_blessing()
	if bool(res.get("ok", false)):
		Sfx.play("claim")
		Game.vibrate(18)
		var cb := int(res.crystals)
		_toast("Rituel du jour : +%s éclats, +%d cristal%s" % [GameData.format_number(int(res.shards)), cb, "s" if cb > 1 else ""], "gold")
	else:
		Sfx.play("error")


func _on_claim_achievement(id: String) -> void:
	if Game.claim_achievement(id):
		Sfx.play("claim")
		Game.vibrate(18)
		var def: Dictionary = GameData.achievement(id)
		var ca := int(def.get("crystals", 0))
		_toast("Exploit : +%d cristal%s" % [ca, "s" if ca > 1 else ""], "violet")
	else:
		Sfx.play("error")


func _on_setting(key: String, value: bool) -> void:
	Sfx.play("ui")
	Game.set_setting(key, value)


func _on_reset_confirm() -> void:
	close_modal()
	_pending_aurore_tier = 0
	_tiers_fp = -1
	_empire_subtab = "machines"
	_relics_subtab = "relics"
	_stars_subtab = "renaissance"
	_quests_subtab = "today"
	mine_view.clear_banner_queue()
	Game.reset_game()
	Sfx.apply_settings(Game.state.settings)
	_last_biome = 0
	background.set_biome(0, true)
	show_tab("mine")
	_toast("Nouvelle partie commencée", "info")
	Sfx.play("unlock")


# ---------------------------------------------------------------------------
# Modales
# ---------------------------------------------------------------------------

func _on_settings_pressed() -> void:
	_open_modal("settings")


func _on_biome_pressed() -> void:
	_open_modal("biomes")


func _on_ritual_pressed() -> void:
	if _modal_open:
		return
	Sfx.play("ui")
	_quests_subtab = "today"
	show_tab("quests")


func _open_modal(kind: String, play_sound: bool = true) -> void:
	var was_open: bool = _modal_open
	_modal_kind = kind
	_modal_open = true
	if not was_open:
		_set_background_focus_enabled(false)
	modal_layer.visible = true
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_toast_layout()
	_rebuild_modal()
	if play_sound:
		Sfx.play("ui")


func close_modal() -> void:
	if not _modal_open:
		return
	_modal_open = false
	_modal_kind = ""
	_modal_close_btn = null
	modal_layer.visible = false
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.clear_children(modal_layer)
	_apply_toast_layout()
	_set_background_focus_enabled(true)
	if _current_tab != "mine":
		_rebuild_panel()
	_refresh_hud(true)
	call_deferred("_focus_active_nav")


func _focus_active_nav() -> void:
	for i in nav_buttons.size():
		if String(TABS[i].id) == _current_tab:
			var nb: NavButton = nav_buttons[i]
			if is_instance_valid(nb) and nb.is_inside_tree():
				nb.grab_focus()
			return


func _set_background_focus_enabled(enabled: bool) -> void:
	# Hors focus clavier, l'arrière-plan est aussi masqué aux lecteurs d'écran pendant une modale.
	if hud != null and is_instance_valid(hud):
		hud.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if enabled else Control.FOCUS_BEHAVIOR_DISABLED
		hud.set("a11y_hidden", not enabled)
	if nav_bar != null and is_instance_valid(nav_bar):
		nav_bar.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if enabled else Control.FOCUS_BEHAVIOR_DISABLED
		nav_bar.set("a11y_hidden", not enabled)
	if panels_root != null and is_instance_valid(panels_root):
		panels_root.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if enabled else Control.FOCUS_BEHAVIOR_DISABLED
		panels_root.set("a11y_hidden", not enabled)


func _collect_modal_buttons(node: Node, out: Array) -> void:
	for child in node.get_children():
		if child is BaseButton:
			var b := child as BaseButton
			if not b.disabled and b.focus_mode != Control.FOCUS_NONE and b.is_visible_in_tree():
				out.append(b)
		_collect_modal_buttons(child, out)


func _trap_modal_focus() -> void:
	if modal_layer == null:
		return
	var buttons: Array = []
	_collect_modal_buttons(modal_layer, buttons)
	var count := buttons.size()
	if count == 0:
		return
	for i in count:
		var b: BaseButton = buttons[i]
		var next_btn: BaseButton = buttons[(i + 1) % count]
		var prev_btn: BaseButton = buttons[(i - 1 + count) % count]
		b.focus_next = b.get_path_to(next_btn)
		b.focus_previous = b.get_path_to(prev_btn)


func _find_focus_control(node: Node, focus_id: String) -> Control:
	if node is Control and node.has_meta("focus_id") and String(node.get_meta("focus_id")) == focus_id:
		var c := node as Control
		var disabled: bool = c is BaseButton and (c as BaseButton).disabled
		if c.focus_mode != Control.FOCUS_NONE and not disabled and c.is_visible_in_tree():
			return c
	for child in node.get_children():
		var found := _find_focus_control(child, focus_id)
		if found != null:
			return found
	return null


func _setup_modal_focus() -> void:
	if not _modal_open:
		return
	_trap_modal_focus()
	var target: Control = _modal_close_btn
	if _modal_restore_focus_id != "":
		var found := _find_focus_control(modal_layer, _modal_restore_focus_id)
		if found != null:
			target = found
	_modal_restore_focus_id = ""
	if target != null and is_instance_valid(target) and target.is_inside_tree():
		target.grab_focus()


func _on_scrim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close_modal()
	elif event is InputEventScreenTouch:
		if (event as InputEventScreenTouch).pressed:
			close_modal()


func _modal_header(eyebrow: String, title: String, accent: Color) -> HBoxContainer:
	var row := UiKit.make_row(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var v := UiKit.make_col(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UiKit.make_label(eyebrow, 26, accent, "bold"))
	v.add_child(UiKit.make_label(title, 40, UiKit.COL_TEXT, "display", HORIZONTAL_ALIGNMENT_LEFT, true))
	var close_btn := _icon_button("close", "Fermer", UiKit.TOUCH_MIN)
	close_btn.accessibility_description = "Fermer la fenêtre"
	close_btn.set_meta("focus_id", "close")
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_modal)
	row.add_child(close_btn)
	_modal_close_btn = close_btn
	return row


func _rebuild_modal() -> void:
	var focus_owner := get_viewport().gui_get_focus_owner()
	_modal_restore_focus_id = ""
	if focus_owner != null and modal_layer.is_ancestor_of(focus_owner) and focus_owner.has_meta("focus_id"):
		_modal_restore_focus_id = String(focus_owner.get_meta("focus_id"))
	UiKit.clear_children(modal_layer)
	_modal_close_btn = null
	var scrim := ColorRect.new()
	scrim.color = Color(0.01, 0.02, 0.055, 0.80)
	scrim.anchor_left = 0.0
	scrim.anchor_right = 1.0
	scrim.anchor_top = 0.0
	scrim.anchor_bottom = 1.0
	scrim.offset_left = 0.0
	scrim.offset_right = 0.0
	scrim.offset_top = 0.0
	scrim.offset_bottom = 0.0
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.gui_input.connect(_on_scrim_input)
	modal_layer.add_child(scrim)

	var center := CenterContainer.new()
	center.anchor_left = 0.0
	center.anchor_right = 1.0
	center.anchor_top = 0.0
	center.anchor_bottom = 1.0
	center.offset_left = _safe_left
	center.offset_right = -_safe_right
	center.offset_top = _safe_top
	center.offset_bottom = -(_safe_bottom + TOAST_STRIP_H)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_layer.add_child(center)

	var panel := UiKit.make_panel(UiKit.box(Color(0.035, 0.062, 0.13, 0.985), 36, Color(1, 1, 1, 0.12), 2, 0, 0, true, 28), Vector2(960, 0))
	center.add_child(panel)
	var margin := UiKit.make_margin(40, 32, 40, 34)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)
	var body := UiKit.make_col(18)
	margin.add_child(body)

	match _modal_kind:
		"biomes":
			body.add_child(_modal_header("CARTE CÉLESTE", "Sanctuaires & Profondeurs", UiKit.COL_TEAL))
			body.add_child(UiKit.make_label("Chaque sanctuaire offre un gardien unique et des profondeurs plus dures, plus riches et plus rares. Les blocs blindés résistent aux machines : ton pic reste roi. La maîtrise de chaque sanctuaire est permanente : réclame ses paliers pour des récompenses et un bonus d'éclats et de Savoir.", 30, UiKit.COL_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			var scroll := UiKit.make_scroll()
			scroll.custom_minimum_size = Vector2(0, 980)
			var vs := scroll.get_v_scroll_bar()
			vs.custom_minimum_size.x = 12.0
			var list := PanelBuilders.make_biome_list(Game.state, _on_unlock_biome, _on_travel_biome, _on_unlock_depth, _on_travel_depth, _on_claim_mastery)
			list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(list)
			body.add_child(scroll)
		"settings":
			body.add_child(_modal_header("RÉGLAGES", "Options", UiKit.COL_GOLD))
			var settings: Dictionary = Game.state.settings
			body.add_child(_setting_row("sound", "Effets sonores", "Coups, cristaux, Ruée et récompenses.", "sfx", bool(settings.get("sfx", true)), UiKit.COL_TEAL))
			body.add_child(_setting_row("music", "Musique", "Ambiance céleste en boucle douce.", "music", bool(settings.get("music", true)), UiKit.COL_VIOLET))
			body.add_child(_setting_row("vibrate", "Vibrations", "Retour haptique sur les coups importants.", "vibrations", bool(settings.get("vibrations", true)), UiKit.COL_GOLD))
			body.add_child(_guide_card())
			var reset_btn := UiKit.make_button("Réinitialiser la partie", "danger", 0.0, 34, UiKit.TOUCH_MIN)
			reset_btn.set_meta("focus_id", "reset")
			reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			reset_btn.pressed.connect(_open_modal.bind("reset_confirm"))
			body.add_child(reset_btn)
			body.add_child(UiKit.make_label(GameData.GAME_TITLE + " • jeu original • sauvegarde automatique", 26, UiKit.COL_DIM, "semi", HORIZONTAL_ALIGNMENT_CENTER))
		"prestige_confirm":
			body.add_child(_modal_header("BOUCLE ÉTERNELLE", "Renaître ?", UiKit.COL_GOLD))
			var reward: int = Game.logic.prestige_reward(Game.state)
			var gain_card := UiKit.make_panel(UiKit.card_hi_box(Color(UiKit.COL_GOLD, 0.55), 24, 18))
			var gv := UiKit.make_col(4)
			gain_card.add_child(gv)
			gv.add_child(UiKit.make_label("Récompense", 26, UiKit.COL_MUTED, "bold", HORIZONTAL_ALIGNMENT_CENTER))
			gv.add_child(UiKit.make_label("Poussière stellaire +%d" % reward, 50, UiKit.COL_GOLD_SOFT, "num", HORIZONTAL_ALIGNMENT_CENTER))
			body.add_child(gain_card)
			_append_doctrine_chooser(body)
			body.add_child(UiKit.make_label("Tu conserves : cristaux, reliques, exploits, constellations et poussière stellaire.", 31, UiKit.COL_GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			body.add_child(UiKit.make_label("Tu gardes aussi : machines, technologies, noyaux, savoir, codex, stock de minerais et sceaux. Avec Cartes éternelles, tes profondeurs restent ouvertes.", 29, UiKit.COL_GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			body.add_child(UiKit.make_label("Tu perds : éclats, améliorations, sanctuaires débloqués, profondeurs (sauf sceau) et progression de l'ère.", 31, UiKit.COL_CORAL, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			var row := UiKit.make_row(16)
			body.add_child(row)
			var cancel := UiKit.make_button("Annuler", "secondary", 0.0, 36, UiKit.TOUCH_MIN)
			cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cancel.pressed.connect(close_modal)
			row.add_child(cancel)
			var confirm := UiKit.make_button("Renaître", "primary", 0.0, 36, UiKit.TOUCH_MIN)
			confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			confirm.pressed.connect(_confirm_prestige)
			row.add_child(confirm)
		"prestige_assist_confirm":
			body.add_child(_modal_header("RENAISSANCE ASSISTÉE", "Seuil atteint", UiKit.COL_GOLD))
			var reward: int = Game.logic.prestige_reward(Game.state)
			var gain_card := UiKit.make_panel(UiKit.card_hi_box(Color(UiKit.COL_GOLD, 0.55), 24, 18))
			var gv := UiKit.make_col(4)
			gain_card.add_child(gv)
			gv.add_child(UiKit.make_label("Récompense", 26, UiKit.COL_MUTED, "bold", HORIZONTAL_ALIGNMENT_CENTER))
			gv.add_child(UiKit.make_label("Poussière stellaire +%d" % reward, 50, UiKit.COL_GOLD_SOFT, "num", HORIZONTAL_ALIGNMENT_CENTER))
			body.add_child(gain_card)
			_append_doctrine_chooser(body)
			var pct: int = Game.logic.assisted_prestige_threshold_pct(Game.state)
			var target: int = Game.logic.assisted_prestige_target(Game.state)
			var run: int = int(Game.state.run_shards_earned)
			body.add_child(UiKit.make_label("Ton ère a atteint %d %% du seuil de Renaissance (%s / %s éclats)." % [pct, GameData.format_number(run), GameData.format_number(target)], 30, UiKit.COL_TEXT, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			body.add_child(UiKit.make_label("Tu conserves : cristaux, reliques, exploits, constellations et poussière stellaire. Machines, technologies, noyaux, savoir, codex, stock de minerais et sceaux restent aussi.", 29, UiKit.COL_GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			body.add_child(UiKit.make_label("Tu perds : éclats, améliorations, sanctuaires débloqués, profondeurs (sauf sceau) et progression de l'ère.", 30, UiKit.COL_CORAL, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			var row := UiKit.make_row(16)
			body.add_child(row)
			var later := UiKit.make_button("Plus tard", "secondary", 0.0, 36, UiKit.TOUCH_MIN)
			later.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			later.pressed.connect(_on_assisted_prestige_later)
			row.add_child(later)
			var confirm := UiKit.make_button("Renaître", "primary", 0.0, 36, UiKit.TOUCH_MIN)
			confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			confirm.pressed.connect(_confirm_prestige)
			row.add_child(confirm)
		"expedition":
			body.add_child(_modal_header("EXPÉDITIONS DE LA FAILLE", "Expédition", UiKit.COL_CORAL))
			var scroll := UiKit.make_scroll()
			scroll.custom_minimum_size = Vector2(0, 900)
			var vs := scroll.get_v_scroll_bar()
			vs.custom_minimum_size.x = 12.0
			var list: VBoxContainer = PanelBuilders.build_expedition_content(Game.state, _on_expedition_start, _on_expedition_strike, _on_expedition_buff, _on_expedition_abandon)
			list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(list)
			body.add_child(scroll)
		"reset_confirm":
			body.add_child(_modal_header("RÉINITIALISATION", "Tout effacer ?", UiKit.COL_CORAL))
			body.add_child(UiKit.make_label("Toute ta progression sera supprimée : éclats, cristaux, reliques, constellations, exploits, sanctuaires, profondeurs, empire, technologies, codex et sceaux. Cette action est définitive.", 32, UiKit.COL_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			var row := UiKit.make_row(16)
			body.add_child(row)
			var cancel := UiKit.make_button("Annuler", "secondary", 0.0, 36, UiKit.TOUCH_MIN)
			cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cancel.pressed.connect(close_modal)
			row.add_child(cancel)
			var confirm := UiKit.make_button("Tout effacer", "danger", 0.0, 36, UiKit.TOUCH_MIN)
			confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			confirm.pressed.connect(_on_reset_confirm)
			row.add_child(confirm)
		"offline":
			body.add_child(_modal_header("BUTIN HORS-LIGNE", "Ta mine a veillé", UiKit.COL_VIOLET))
			var info := _offline_info
			var gain := UiKit.make_panel(UiKit.card_hi_box(Color(UiKit.COL_VIOLET, 0.55), 24, 20))
			var gv := UiKit.make_col(4)
			gain.add_child(gv)
			gv.add_child(UiKit.make_label("Éclats récoltés", 26, UiKit.COL_MUTED, "bold", HORIZONTAL_ALIGNMENT_CENTER))
			var gain_row := UiKit.make_row(12)
			gain_row.alignment = BoxContainer.ALIGNMENT_CENTER
			gv.add_child(gain_row)
			gain_row.add_child(UiKit.make_icon("shard", UiKit.COL_TEAL, 48))
			gain_row.add_child(UiKit.make_label("+" + GameData.format_number(int(info.get("shards", 0))), 64, UiKit.COL_TEAL.lightened(0.2), "num"))
			var extra := UiKit.make_row(12)
			extra.alignment = BoxContainer.ALIGNMENT_CENTER
			gv.add_child(extra)
			if int(info.get("research", 0)) > 0:
				extra.add_child(UiKit.make_label("Savoir +%s" % GameData.format_number(int(info.research)), 30, UiKit.COL_TEAL.lightened(0.1), "semi"))
			if int(info.get("cores", 0)) > 0:
				extra.add_child(UiKit.make_label("Noyaux +%s" % GameData.format_number(int(info.cores)), 30, UiKit.COL_VIOLET.lightened(0.2), "semi"))
			body.add_child(gain)
			var secs := int(info.get("seconds", 0))
			var cap_secs := int(info.get("cap_seconds", Game.logic.offline_cap_seconds(Game.state)))
			var cap_h := int(round(float(cap_secs) / 3600.0))
			body.add_child(UiKit.make_label("Pendant %s, ta Sentinelle et tes machines ont produit sans relâche." % GameData.format_duration(secs), 32, UiKit.COL_TEXT, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			body.add_child(UiKit.make_label("Cadence : %s éclats/s  •  Limite : %d h" % [GameData.format_decimal(float(info.get("rate", 0.0)), 2), cap_h], 28, UiKit.COL_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			var bd = info.get("breakdown", {})
			if bd is Dictionary and not (bd as Dictionary).is_empty():
				body.add_child(UiKit.make_label("Détail des éclats : Extracteur +%s  •  Frappes auto +%s" % [GameData.format_number(int(bd.get("shards_extractor", 0))), GameData.format_number(int(bd.get("shards_strikes", 0)))], 27, UiKit.COL_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
				if int(info.get("research", 0)) > 0 or int(bd.get("research_drones", 0)) > 0 or int(bd.get("research_breaks", 0)) > 0:
					body.add_child(UiKit.make_label("Savoir : Drones +%s  •  Fractures +%s" % [GameData.format_number(int(bd.get("research_drones", 0))), GameData.format_number(int(bd.get("research_breaks", 0)))], 27, UiKit.COL_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
				if int(info.get("cores", 0)) > 0 or int(bd.get("cores_refinery", 0)) > 0 or int(bd.get("cores_breaks", 0)) > 0:
					body.add_child(UiKit.make_label("Noyaux : Raffinerie +%s  •  Fractures +%s" % [GameData.format_number(int(bd.get("cores_refinery", 0))), GameData.format_number(int(bd.get("cores_breaks", 0)))], 27, UiKit.COL_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			body.add_child(UiKit.make_label("Les cristaux, reliques, découvertes du Codex, minerais et événements ne sont pas crédités hors-ligne : ils demandent une session active.", 26, UiKit.COL_DIM, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			var ok_btn := UiKit.make_button("Récupérer", "primary", 0.0, 38, UiKit.TOUCH_MIN)
			ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ok_btn.pressed.connect(close_modal)
			body.add_child(ok_btn)
		_:
			body.add_child(_modal_header(GameData.GAME_TITLE.to_upper(), "Information", UiKit.COL_TEAL))
			var ok_btn := UiKit.make_button("Fermer", "primary", 0.0, 36, UiKit.TOUCH_MIN)
			ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ok_btn.pressed.connect(close_modal)
			body.add_child(ok_btn)

	call_deferred("_setup_modal_focus")


func _append_doctrine_chooser(body: VBoxContainer) -> void:
	var logic = Game.logic
	var next_def: Dictionary = logic.next_doctrine_def(Game.state)
	var next_txt := String(next_def.get("name", "Cycle neutre (aucune doctrine)"))
	body.add_child(UiKit.make_label("Doctrine du prochain cycle : %s" % next_txt, 30, UiKit.COL_GOLD_SOFT, "bold", HORIZONTAL_ALIGNMENT_LEFT, true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)
	var next_id := String(Game.state.get("next_doctrine", ""))
	for def in GameData.DOCTRINES:
		var id := String(def.id)
		var b := UiKit.make_button("%s%s" % [String(def.short), " ✓" if next_id == id else ""], "primary" if next_id == id else "secondary", 0.0, 28, UiKit.TOUCH_MIN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.accessibility_name = "Doctrine %s" % String(def.short)
		b.accessibility_description = "Bonus : %s. Contrepartie : %s." % [String(def.bonus), String(def.malus)]
		b.set_meta("focus_id", "modal_doctrine_%s" % id)
		b.disabled = next_id == id
		b.pressed.connect(_on_choose_doctrine.bind(id))
		grid.add_child(b)
	if not next_def.is_empty():
		body.add_child(UiKit.make_label("Bonus : %s" % String(next_def.get("bonus", "")), 26, UiKit.COL_GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		body.add_child(UiKit.make_label("Contrepartie : %s" % String(next_def.get("malus", "")), 26, UiKit.COL_CORAL, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))


func _setting_row(icon_name: String, title: String, desc: String, key: String, value: bool, color: Color) -> PanelContainer:
	var card := UiKit.make_panel(UiKit.card_box(24, 16))
	var row := UiKit.make_row(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)
	var badge := UiKit.make_badge(icon_name, color, 72.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var info := UiKit.make_col(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	info.add_child(UiKit.make_label(title, 36, UiKit.COL_TEXT, "bold"))
	info.add_child(UiKit.make_label(desc, 28, UiKit.COL_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	var btn := UiKit.make_button("Activé" if value else "Désactivé", "primary" if value else "secondary", 190.0, 30, UiKit.TOUCH_MIN)
	btn.accessibility_name = title
	btn.set_meta("focus_id", "setting_" + key)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(_on_setting.bind(key, not value))
	row.add_child(btn)
	return card


func _guide_card() -> PanelContainer:
	var logic = Game.logic
	var st: Dictionary = Game.state
	var total: int = logic.onboarding_total()
	var step: int = logic.onboarding_step_index(st)
	var skipped: bool = logic.onboarding_skipped(st)
	var completed: bool = logic.onboarding_completed(st)
	var card := UiKit.make_panel(UiKit.card_box(24, 18))
	var v := UiKit.make_col(8)
	card.add_child(v)
	v.add_child(UiKit.make_label("Guide de démarrage", 34, UiKit.COL_GOLD_SOFT, "bold"))
	var status := ""
	if completed:
		status = "Terminé : les %d étapes sont validées." % total
	elif skipped:
		status = "Masqué à l'étape %d sur %d." % [step + 1, total]
	else:
		status = "Étape %d sur %d : %s." % [step + 1, total, String(logic.onboarding_step_def(st).get("title", ""))]
	v.add_child(UiKit.make_label(status, 28, UiKit.COL_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	for i in total:
		var def: Dictionary = GameData.ONBOARDING_STEPS[i]
		var done := completed or i < step
		var current := not completed and not skipped and i == step
		var col := Color(String(def.color))
		var row := UiKit.make_row(12)
		var icon_col := UiKit.COL_GREEN if done else (col if current else UiKit.COL_DIM)
		var badge := UiKit.make_badge("check" if done else String(def.icon), icon_col, 50.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var title := UiKit.make_label(String(def.title), 28, UiKit.COL_TEXT if done or current else UiKit.COL_MUTED, "semi")
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title)
		var status_txt := "Validée" if done else ("En cours" if current else ("Masquée" if skipped and i == step else "À venir"))
		var pill := UiKit.make_pill(status_txt, UiKit.COL_GREEN if done else (col if current else UiKit.COL_DIM), 23)
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pill)
		v.add_child(row)
	if skipped and not completed:
		var resume := UiKit.make_button("Reprendre le guide", "secondary", 0.0, 30, UiKit.TOUCH_MIN)
		resume.set_meta("focus_id", "guide_resume")
		resume.accessibility_name = "Reprendre le guide de démarrage"
		resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		resume.pressed.connect(_on_onboarding_resume)
		v.add_child(resume)
	elif not completed:
		v.add_child(UiKit.make_label("Le guide s'affiche en haut de l'écran ou se replie si l'espace manque ; il reste accessible ici.", 26, UiKit.COL_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	return card


func _open_offline_modal(info: Dictionary) -> void:
	_offline_info = info
	_open_modal("offline", false)
	Sfx.play("claim")


# ---------------------------------------------------------------------------
# Toasts
# ---------------------------------------------------------------------------

func _toast(text: String, tone: String = "info", duration: float = 2.4) -> void:
	if toast_layer == null:
		return
	var colors := {
		"gold": UiKit.COL_GOLD, "teal": UiKit.COL_TEAL, "violet": UiKit.COL_VIOLET,
		"coral": UiKit.COL_CORAL, "error": UiKit.COL_CORAL, "info": UiKit.COL_TEAL,
	}
	var col: Color = colors.get(tone, UiKit.COL_TEAL)
	var p := UiKit.make_panel(UiKit.box(Color(0.03, 0.055, 0.12, 0.95), 26, Color(col, 0.55), 2, 26, 14, true, 14))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := UiKit.make_label(text, 32, col.lightened(0.25), "semi", HORIZONTAL_ALIGNMENT_CENTER)
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.add_child(l)
	toast_layer.add_child(p)
	var max_toasts: int = 1 if _modal_open else 3
	while toast_layer.get_child_count() > max_toasts:
		var old := toast_layer.get_child(0)
		toast_layer.remove_child(old)
		old.queue_free()
	_update_toast_backdrop.call_deferred()
	p.modulate.a = 0.0
	# Tween lié au toast : s'il est retiré avant la fin (changement d'écran), il s'arrête avec lui.
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.18)
	tw.tween_interval(duration)
	tw.tween_property(p, "modulate:a", 0.0, 0.35)
	tw.tween_callback(_on_toast_finished.bind(p))


func _on_toast_finished(p) -> void:
	if is_instance_valid(p):
		if p.get_parent() == toast_layer:
			toast_layer.remove_child(p)
		p.queue_free()
	_update_toast_backdrop.call_deferred()


# ---------------------------------------------------------------------------
# Aides de test
# ---------------------------------------------------------------------------

func debug_tap() -> void:
	_tap()
