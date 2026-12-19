class_name PanelBuilders
extends RefCounted
## Construction des panneaux Forge, Reliques, Constellation, Défis et de la carte des sanctuaires.

const C_TEXT := UiKit.COL_TEXT
const C_MUTED := UiKit.COL_MUTED
const C_GOLD := UiKit.COL_GOLD
const C_GOLD_SOFT := UiKit.COL_GOLD_SOFT
const C_TEAL := UiKit.COL_TEAL
const C_VIOLET := UiKit.COL_VIOLET
const C_CORAL := UiKit.COL_CORAL
const C_GREEN := UiKit.COL_GREEN


static func _scroll_root(eyebrow: String, title: String, subtitle: String, accent: Color = UiKit.COL_GOLD) -> Array:
	var scroll := UiKit.make_scroll()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vs := scroll.get_v_scroll_bar()
	vs.custom_minimum_size.x = 12.0
	var margin := UiKit.make_margin(28, 24, 28, 48)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	var v := UiKit.make_col(22)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(v)
	var head := UiKit.make_col(4)
	head.add_child(UiKit.make_label(eyebrow, 26, accent, "bold"))
	head.add_child(UiKit.make_label(title, 58, C_TEXT, "display"))
	head.add_child(UiKit.make_label(subtitle, 32, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(head)
	return [scroll, v]


static func _section_title(text: String, color: Color = C_MUTED) -> Label:
	return UiKit.make_label(text, 28, color, "bold")


static func _mini_stat(label_text: String, value_text: String, color: Color) -> PanelContainer:
	var p := UiKit.make_panel(UiKit.box(Color(0.045, 0.078, 0.16, 0.86), 24, Color(color, 0.24), 2, 18, 14))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UiKit.make_col(2)
	p.add_child(v)
	v.add_child(UiKit.make_label(label_text, 27, C_MUTED, "semi"))
	v.add_child(UiKit.make_label(value_text, 42, color.lightened(0.18), "num"))
	return p


static func _tier_pips(tier: int, color: Color, height: float = 12.0, total: int = VisualTiers.MAX_TIER) -> HBoxContainer:
	var row := UiKit.make_row(6)
	for i in total:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(28.0, height)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var col := color if i < tier else Color(1, 1, 1, 0.12)
		p.add_theme_stylebox_override("panel", UiKit.box(col, int(height * 0.5), Color(0, 0, 0, 0), 0, 0, 0))
		row.add_child(p)
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return row


static func _tip_card(icon_name: String, text: String, color: Color) -> PanelContainer:
	var p := UiKit.make_panel(UiKit.box(Color(0.05, 0.085, 0.17, 0.74), 24, Color(color, 0.24), 2, 22, 18))
	var row := UiKit.make_row(16)
	p.add_child(row)
	var ic := UiKit.make_icon(icon_name, color, 40)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var l := UiKit.make_label(text, 30, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return p


static func _cost_row(icon_name: String, amount_text: String, color: Color, affordable: bool) -> HBoxContainer:
	var row := UiKit.make_row(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var col := color.lightened(0.15) if affordable else C_MUTED
	row.add_child(UiKit.make_icon(icon_name, col, 30))
	var l := UiKit.make_label(amount_text, 36, col, "num")
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return row


static func _subtab_row(options: Array, active: String, on_switch: Callable) -> HBoxContainer:
	var row := UiKit.make_row(10)
	# Taille unique par rangée : un libellé long abaisse toute la rangée à 28 px pour rester lisible.
	var label_size := 32
	for opt in options:
		if String(opt[1]).length() > 12:
			label_size = 28
	for opt in options:
		var oid := String(opt[0])
		var label := String(opt[1])
		var b := UiKit.make_button(label, "primary" if oid == active else "secondary", 0.0, label_size, UiKit.TOUCH_MIN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.accessibility_name = label
		if on_switch.is_valid():
			b.pressed.connect(on_switch.bind(oid))
		row.add_child(b)
	return row


static func _has_subtab(options: Array, id: String) -> bool:
	for opt in options:
		if String(opt[0]) == id:
			return true
	return false


static func empire_subtabs(state: Dictionary) -> Array:
	## Divulgation progressive : l'Atelier n'apparaît qu'avec du minerai, l'Éternité avec l'Éveil de la Faille.
	var options: Array = [["machines", "Installations"], ["techs", "Technologies"]]
	var logic = Game.logic
	if logic.collection_count(state) > 0 or logic.ore_stock_total(state) > 0:
		options.append(["atelier", "Atelier"])
	if logic.eternal_unlocked(state) or logic.eternal_level(state) > 0:
		options.append(["eternity", "Éternité"])
	return options


static func quests_subtabs(state: Dictionary) -> Array:
	## Aujourd'hui et Objectifs sont toujours là ; Activités n'apparaît qu'avec la Faille.
	var options: Array = [["today", "Aujourd'hui"], ["objectives", "Objectifs"]]
	var logic = Game.logic
	if logic.challenges_unlocked(state) or logic.expeditions_unlocked(state):
		options.append(["activities", "Activités"])
	options.append(["profile", "Bilan"])
	return options


# ---------------------------------------------------------------------------
# FORGE
# ---------------------------------------------------------------------------

static func build_forge(state: Dictionary, on_buy: Callable) -> Control:
	var logic = Game.logic
	var parts: Array = _scroll_root("FORGE CÉLESTE", "Forge", "Renforce ton pic, ta cadence et ta chance avec tes éclats.")
	var scroll: ScrollContainer = parts[0]
	var v: VBoxContainer = parts[1]

	var stats := UiKit.make_row(14)
	stats.add_child(_mini_stat("Dégâts du pic", GameData.format_number(int(round(logic.pickaxe_damage(state)))), C_TEAL))
	stats.add_child(_mini_stat("Critique", GameData.format_percent(logic.crit_chance(state)), C_GOLD))
	stats.add_child(_mini_stat("Multiplicateur", "×" + GameData.format_decimal(logic.shards_multiplier(state), 2), C_VIOLET))
	v.add_child(stats)

	# Palier d'aurore : progression visuelle globale.
	var summary: Dictionary = VisualTiers.global_summary(state)
	var a_tier := int(summary.tier)
	var a_col: Color = summary.color
	var a_card := UiKit.make_panel(UiKit.box(Color(0.05, 0.08, 0.165, 0.88), 26, Color(a_col, 0.36), 2, 22, 18))
	var a_col_box := UiKit.make_col(6)
	a_card.add_child(a_col_box)
	var a_head := UiKit.make_row(12)
	a_col_box.add_child(a_head)
	var a_title := UiKit.make_label("PALIER D'AURORE %d / %d" % [a_tier, VisualTiers.MAX_TIER], 28, a_col.lightened(0.22), "bold")
	a_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_head.add_child(a_title)
	a_head.add_child(UiKit.make_pill(String(summary.name), a_col, 26))
	var a_meta := UiKit.make_row(12)
	a_col_box.add_child(a_meta)
	var a_pips := _tier_pips(a_tier, a_col, 12.0)
	a_pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_meta.add_child(a_pips)
	var next_t := int(summary.next_threshold)
	if next_t > 0:
		a_meta.add_child(UiKit.make_label("Niveaux : %d / %d" % [int(summary.total), next_t], 26, C_MUTED, "semi"))
		a_col_box.add_child(UiKit.make_bar(float(int(summary.total) - int(summary.start)), float(maxi(1, next_t - int(summary.start))), a_col, 12.0))
	else:
		a_meta.add_child(UiKit.make_label("Palier max · %d niveaux" % int(summary.total), 26, C_MUTED, "semi"))
		a_col_box.add_child(UiKit.make_bar(1.0, 1.0, a_col, 12.0))
	v.add_child(a_card)

	v.add_child(_section_title("AMÉLIORATIONS"))
	for def in GameData.UPGRADES:
		var id := String(def.id)
		var col := Color(String(def.color))
		var lvl: int = logic.upgrade_level(state, id)
		var cost: int = logic.get_upgrade_cost(state, id)
		var affordable: bool = int(state.shards) >= cost
		var card := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.42), 24, 20) if affordable else UiKit.card_box(24, 20))
		var row := UiKit.make_row(20)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)
		var badge := UiKit.make_badge(String(def.icon), col, 92.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var info := UiKit.make_col(6)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info)
		var head := UiKit.make_row(12)
		info.add_child(head)
		var name_l := UiKit.make_label(String(def.name), 42, C_TEXT, "bold")
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_l)
		head.add_child(UiKit.make_pill("Niv. %d" % lvl, col, 26))
		var u_tier := VisualTiers.tier_for_level(lvl)
		var tcol := VisualTiers.upgrade_color(id, u_tier)
		var tier_row := UiKit.make_row(10)
		tier_row.add_child(_tier_pips(u_tier, tcol, 10.0))
		tier_row.add_child(UiKit.make_label("Palier %d • %s" % [u_tier, VisualTiers.upgrade_name(id, u_tier)], 28, tcol.lightened(0.22), "semi"))
		info.add_child(tier_row)
		if lvl == 0:
			# Description utile à la découverte ; ensuite l'aperçu chiffré suffit.
			info.add_child(UiKit.make_label(String(def.desc), 30, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		info.add_child(UiKit.make_label(_upgrade_preview(state, id), 28, col.lightened(0.24), "semi", HORIZONTAL_ALIGNMENT_LEFT, true))

		var action := UiKit.make_col(8)
		action.custom_minimum_size.x = 224.0
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(action)
		action.add_child(_cost_row("shard", GameData.format_number(cost), C_TEAL, affordable))
		var btn := UiKit.make_button("Améliorer", "primary" if affordable else "secondary", 224.0, 34, UiKit.TOUCH_MIN)
		btn.accessibility_name = String(def.name)
		btn.disabled = not affordable
		btn.pressed.connect(on_buy.bind(id))
		action.add_child(btn)
		v.add_child(card)
	return scroll


static func _upgrade_preview(state: Dictionary, id: String) -> String:
	## Aperçu du niveau suivant calculé par les vraies fonctions de règles (multiplicateurs inclus).
	var logic = Game.logic
	var lvl: int = logic.upgrade_level(state, id)
	var next_state: Dictionary = state.duplicate(true)
	if typeof(next_state.get("upgrades")) != TYPE_DICTIONARY:
		next_state["upgrades"] = {}
	next_state.upgrades[id] = lvl + 1
	match id:
		"pickaxe":
			var now: float = logic.pickaxe_damage(state)
			var nxt: float = logic.pickaxe_damage(next_state)
			return "Dégâts : %s → %s" % [GameData.format_number(int(round(now))), GameData.format_number(int(round(nxt)))]
		"resonance":
			var max_now: int = logic.combo_max(state)
			var max_next: int = logic.combo_max(next_state)
			var win_now: float = logic.combo_window(state)
			var win_next: float = logic.combo_window(next_state)
			return "Combo %d → %d  •  Fenêtre %s → %s s" % [max_now, max_next, GameData.format_decimal(win_now, 2), GameData.format_decimal(win_next, 2)]
		"sentinel":
			if lvl == 0:
				return "Débloque les frappes automatiques et le butin hors-ligne."
			var dmg_now: float = logic.sentinel_damage(state)
			var dmg_next: float = logic.sentinel_damage(next_state)
			var int_now: float = logic.sentinel_interval(state)
			var int_next: float = logic.sentinel_interval(next_state)
			return "Dégâts auto : %s → %s  •  %s → %s s" % [
				GameData.format_decimal(dmg_now, 1), GameData.format_decimal(dmg_next, 1),
				GameData.format_decimal(int_now, 2), GameData.format_decimal(int_next, 2)
			]
		"fortune":
			var now_pct := 12 * lvl
			var next_pct := 12 * (lvl + 1)
			var gold_now: float = logic.golden_chance(state) * 100.0
			var gold_next: float = logic.golden_chance(next_state) * 100.0
			return "+%d → +%d %% éclats  •  Filon doré %s → %s %%" % [now_pct, next_pct, GameData.format_decimal(gold_now, 1), GameData.format_decimal(gold_next, 1)]
	return ""


# ---------------------------------------------------------------------------
# RELIQUES
# ---------------------------------------------------------------------------

static func build_relics(state: Dictionary, on_refine: Callable, on_switch: Callable = Callable(), subtab: String = "relics") -> Control:
	var logic = Game.logic
	var parts: Array = _scroll_root("TRÉSORS DES GARDIENS", "Reliques", "Affine tes reliques avec des cristaux pour renforcer tous tes gains.", C_VIOLET)
	var scroll: ScrollContainer = parts[0]
	var v: VBoxContainer = parts[1]
	v.add_child(_subtab_row([["relics", "Reliques"], ["collection", "Codex"]], subtab, on_switch))
	if subtab == "collection":
		v.add_child(_build_collection(state))
		return scroll

	var owned: int = logic.relics_owned(state)
	var summary := UiKit.make_panel(UiKit.card_box(24, 20))
	var srow := UiKit.make_row(18)
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	summary.add_child(srow)
	var sbadge := UiKit.make_badge("gem", C_GOLD, 84.0)
	sbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	srow.add_child(sbadge)
	var sinfo := UiKit.make_col(8)
	sinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(sinfo)
	sinfo.add_child(UiKit.make_bar(float(owned), float(GameData.RELICS.size()), C_GOLD, 16.0))
	sinfo.add_child(UiKit.make_label("%d / %d reliques découvertes" % [owned, GameData.RELICS.size()], 30, C_TEXT, "bold"))
	var crystals_col := UiKit.make_col(2)
	crystals_col.custom_minimum_size.x = 160.0
	crystals_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	srow.add_child(crystals_col)
	var cl := UiKit.make_label("Cristaux", 27, C_MUTED, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	crystals_col.add_child(cl)
	var crow := UiKit.make_row(8)
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crystals_col.add_child(crow)
	crow.add_child(UiKit.make_icon("crystal", C_VIOLET, 34))
	var cval := UiKit.make_label(GameData.format_number(int(state.crystals)), 40, C_VIOLET.lightened(0.22), "num")
	cval.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crow.add_child(cval)
	v.add_child(summary)

	for def in GameData.RELICS:
		var id := String(def.id)
		var col := Color(String(def.color))
		var lvl: int = logic.relic_level(state, id)
		var is_owned := lvl > 0
		var cost: int = logic.relic_refine_cost(state, id)
		var can_refine := cost > 0 and int(state.crystals) >= cost
		var card := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.42), 24, 20) if can_refine else UiKit.card_box(24, 20))
		var row := UiKit.make_row(20)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)
		var badge := UiKit.make_badge(String(def.icon) if is_owned else "lock", col if is_owned else Color(0.48, 0.55, 0.7), 92.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var info := UiKit.make_col(5)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info)
		var head := UiKit.make_row(12)
		info.add_child(head)
		var name_l := UiKit.make_label(String(def.name), 42, col.lightened(0.25) if is_owned else C_TEXT, "bold")
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_l)
		if is_owned:
			head.add_child(UiKit.make_pill("Niv. %d / %d" % [lvl, GameData.RELIC_MAX_LEVEL], col, 26))
			info.add_child(_tier_pips(lvl, col, 10.0, GameData.RELIC_MAX_LEVEL))
		if is_owned:
			info.add_child(UiKit.make_label(String(def.desc), 29, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			info.add_child(UiKit.make_label("Bonus actuel : " + GameData.relic_bonus_text(id, lvl), 31, col.lightened(0.28), "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			if lvl < GameData.RELIC_MAX_LEVEL:
				info.add_child(UiKit.make_label("Prochain niveau : " + GameData.relic_bonus_text(id, lvl + 1), 28, C_MUTED, "semi"))
			else:
				info.add_child(UiKit.make_label("Niveau maximal atteint", 28, C_GOLD, "semi"))
		else:
			info.add_child(UiKit.make_label("Source : " + String(def.source), 30, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))

		var action := UiKit.make_col(8)
		action.custom_minimum_size.x = 224.0
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(action)
		if is_owned and cost > 0:
			action.add_child(_cost_row("crystal", str(cost), C_VIOLET, can_refine))
			var btn := UiKit.make_button("Affiner", "primary" if can_refine else "secondary", 224.0, 34, UiKit.TOUCH_MIN)
			btn.accessibility_name = String(def.name)
			btn.disabled = not can_refine
			btn.pressed.connect(on_refine.bind(id))
			action.add_child(btn)
		elif is_owned:
			var max_pill := UiKit.make_pill("Niveau max", C_GOLD, 28)
			max_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			action.add_child(max_pill)
		else:
			var lock_pill := UiKit.make_pill("Verrouillée", Color(0.55, 0.62, 0.78), 28)
			lock_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			action.add_child(lock_pill)
		v.add_child(card)
	return scroll


# ---------------------------------------------------------------------------
# CODEX / COLLECTION
# ---------------------------------------------------------------------------

static func _build_collection(state: Dictionary) -> VBoxContainer:
	var logic = Game.logic
	var v := UiKit.make_col(16)
	var found: int = logic.collection_count(state)
	var total: int = logic.collection_total()
	var done: int = logic.collection_completed_count(state)
	var summary := UiKit.make_panel(UiKit.card_box(24, 20))
	var scol := UiKit.make_col(8)
	summary.add_child(scol)
	var head := UiKit.make_row(12)
	scol.add_child(head)
	var title := UiKit.make_label("Codex des minerais", 38, C_TEXT, "bold")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiKit.make_pill("%d / %d" % [found, total], C_TEAL, 28))
	scol.add_child(UiKit.make_bar(float(found), float(maxi(1, total)), C_TEAL, 16.0))
	scol.add_child(UiKit.make_label("%d minerais découverts  •  %d collections de profondeur complètes  •  %d / %d sanctuaires complets" % [found, done, _completed_biomes(state), GameData.BIOMES.size()], 28, C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(summary)
	for b in GameData.BIOMES.size():
		var bdef: Dictionary = GameData.biome(b)
		var bcol := Color(String(bdef.colors.primary))
		var unlocked := bool(state.biomes_unlocked[b])
		var bhead := UiKit.make_row(10)
		var bl := _section_title(String(bdef.name).to_upper(), bcol.lightened(0.15))
		bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bhead.add_child(bl)
		if logic.biome_collection_complete(state, b):
			bhead.add_child(UiKit.make_pill("Complet", C_GREEN, 26))
		v.add_child(bhead)
		if not unlocked:
			v.add_child(UiKit.make_label("Sanctuaire verrouillé : révèle ses minerais en l'explorant.", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			continue
		for d in GameData.depth_count(b):
			var dep: Dictionary = GameData.depth_def(b, d)
			var prog: Dictionary = logic.depth_collection_progress(state, b, d)
			var d_unlocked: bool = logic.depth_unlocked(state, b, d)
			var dcard := UiKit.make_panel(UiKit.card_box(22, 14))
			var dv := UiKit.make_col(8)
			dcard.add_child(dv)
			var dhead := UiKit.make_row(10)
			dv.add_child(dhead)
			var dn := UiKit.make_label("Profondeur %d · %s" % [d, String(dep.name)], 32, bcol.lightened(0.2) if d_unlocked else C_MUTED, "bold")
			dn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dhead.add_child(dn)
			dhead.add_child(UiKit.make_pill("Complète" if bool(prog.complete) else "%d / %d" % [int(prog.found), int(prog.total)], C_GREEN if bool(prog.complete) else bcol, 26))
			if not d_unlocked:
				dv.add_child(UiKit.make_label("Profondeur verrouillée : débloque-la depuis la carte des sanctuaires.", 27, C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			for odef in GameData.ORES:
				if int(odef.biome) != b or int(odef.depth) != d:
					continue
				var oid := String(odef.id)
				var cnt := int(state.collection.get(oid, 0))
				var known := cnt > 0
				var ocol := Color(String(odef.color))
				var orow := UiKit.make_row(12)
				orow.alignment = BoxContainer.ALIGNMENT_CENTER
				var obadge := UiKit.make_badge("crystal" if known else "lock", ocol if known else Color(0.45, 0.52, 0.68), 58.0)
				obadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				orow.add_child(obadge)
				var oinfo := UiKit.make_col(2)
				oinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				orow.add_child(oinfo)
				var oname := UiKit.make_label(String(odef.name) if known else "???", 30, ocol.lightened(0.2) if known else C_MUTED, "bold")
				oinfo.add_child(oname)
				oinfo.add_child(UiKit.make_label(String(odef.desc) if known else "À découvrir dans cette profondeur.", 26, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
				if bool(odef.rare):
					orow.add_child(UiKit.make_pill("RARE", C_GOLD, 24))
				if known:
					orow.add_child(UiKit.make_label("×%s" % GameData.format_number(cnt), 28, C_MUTED, "num"))
				dv.add_child(orow)
			v.add_child(dcard)
	return v


static func _completed_biomes(state: Dictionary) -> int:
	var n := 0
	for b in GameData.BIOMES.size():
		if Game.logic.biome_collection_complete(state, b):
			n += 1
	return n


# ---------------------------------------------------------------------------
# EMPIRE MINIER
# ---------------------------------------------------------------------------

static func _machine_preview(state: Dictionary, id: String) -> String:
	var logic = Game.logic
	match id:
		"drill":
			return "Dégâts : %s toutes les %s s  •  %s DPS" % [GameData.format_decimal(logic.drill_damage(state), 1), GameData.format_decimal(logic.drill_interval(state), 2), GameData.format_decimal(logic.drill_dps(state), 1)]
		"extractor":
			return "%s éclats/s en continu" % GameData.format_decimal(logic.extractor_pps(state), 2)
		"conveyor":
			return "+%d %% d'éclats par fracture  •  +%d %% d'extracteur" % [6 * logic.machine_level(state, "conveyor"), 5 * logic.machine_level(state, "conveyor")]
		"refinery":
			return "%s noyaux/s, même hors-ligne" % GameData.format_decimal(logic.refinery_cps(state), 3)
		"drone":
			return "%s savoir/s en continu" % GameData.format_decimal(logic.drone_rps(state), 2)
		"reactor":
			return "Énergie : %s / %s (efficacité %d %%)" % [GameData.format_decimal(logic.power_demand(state), 1), GameData.format_decimal(logic.power_capacity(state), 1), int(round(logic.power_efficiency(state) * 100.0))]
	return ""


static func build_empire(state: Dictionary, subtab: String, on_machine: Callable, on_tech: Callable, on_switch: Callable, on_eternal: Callable = Callable(), on_machine_mode: Callable = Callable(), on_install_module: Callable = Callable(), on_refine: Callable = Callable(), on_buy_spec: Callable = Callable(), on_respec: Callable = Callable()) -> Control:
	var logic = Game.logic
	var parts: Array = _scroll_root("EMPIRE MINIER", "Empire", "Construis des machines qui produisent même quand tu ne frappes pas.", C_VIOLET)
	var scroll: ScrollContainer = parts[0]
	var v: VBoxContainer = parts[1]
	var stats := UiKit.make_row(12)
	stats.add_child(_mini_stat("Savoir", GameData.format_number(int(state.research)), C_TEAL))
	stats.add_child(_mini_stat("Noyaux", GameData.format_number(int(state.cores)), C_VIOLET))
	stats.add_child(_mini_stat("Énergie", "%s / %s" % [GameData.format_decimal(logic.power_demand(state), 1), GameData.format_decimal(logic.power_capacity(state), 1)], C_GOLD))
	v.add_child(stats)
	var eff := int(round(logic.power_efficiency(state) * 100.0))
	var eff_col := C_GREEN if eff >= 99 else (C_GOLD if eff >= 70 else C_CORAL)
	v.add_child(UiKit.make_label("Efficacité : %d %%  •  hors-ligne : %s éclats/s (max %d h)" % [eff, GameData.format_decimal(logic.offline_sps(state), 2), int(round(float(logic.offline_cap_seconds(state)) / 3600.0))], 28, eff_col if eff < 99 else C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	var subtabs: Array = empire_subtabs(state)
	if not _has_subtab(subtabs, subtab):
		subtab = "machines"
	v.add_child(_subtab_row(subtabs, subtab, on_switch))
	if subtab == "machines":
		v.add_child(_section_title("INSTALLATIONS"))
		for def in GameData.MACHINES:
			var id := String(def.id)
			var col := Color(String(def.color))
			var lvl: int = logic.machine_level(state, id)
			var cost: int = logic.machine_cost(state, id)
			var affordable: bool = int(state.shards) >= cost
			var card := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.42), 24, 18) if affordable else UiKit.card_box(24, 18))
			var row := UiKit.make_row(18)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			card.add_child(row)
			var badge := UiKit.make_badge(String(def.icon), col, 84.0)
			badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(badge)
			var info := UiKit.make_col(4)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(info)
			var head := UiKit.make_row(10)
			info.add_child(head)
			var name_l := UiKit.make_label(String(def.name), 38, C_TEXT, "bold")
			name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			head.add_child(name_l)
			head.add_child(UiKit.make_pill("Niv. %d" % lvl, col, 26))
			if lvl == 0:
				# Description utile à la découverte ; une fois construite, l'aperçu chiffré suffit.
				info.add_child(UiKit.make_label(String(def.desc), 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			info.add_child(UiKit.make_label(_machine_preview(state, id), 28, col.lightened(0.24), "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			var cur_mode_id: String = logic.machine_mode(state, id)
			var cur_mode: Dictionary = GameData.machine_mode_def(id, cur_mode_id)
			if lvl > 0:
				info.add_child(UiKit.make_label("Mode · %s : %s" % [String(cur_mode.get("name", "")), String(cur_mode.get("desc", ""))], 26, col.lightened(0.12), "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			if logic.machine_has_module(state, id):
				info.add_child(UiKit.make_label("Module d'optimisation installé : +15 % rendement, -10 % énergie.", 26, C_GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			var action := UiKit.make_col(6)
			action.custom_minimum_size.x = 214.0
			action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(action)
			action.add_child(_cost_row("shard", GameData.format_number(cost), C_TEAL, affordable))
			var build_label := "Construire" if lvl == 0 else "Améliorer"
			var btn := UiKit.make_button(build_label, "primary" if affordable else "secondary", 214.0, 32, UiKit.TOUCH_MIN)
			btn.accessibility_name = "%s %s" % [build_label, String(def.name)]
			btn.disabled = not affordable
			btn.pressed.connect(on_machine.bind(id))
			action.add_child(btn)
			if lvl > 0:
				var mode_btn := UiKit.make_button("Mode : %s" % String(cur_mode.get("name", "—")), "secondary", 214.0, 28, UiKit.TOUCH_MIN)
				mode_btn.accessibility_name = "Mode de %s" % String(def.name)
				mode_btn.accessibility_description = String(cur_mode.get("desc", ""))
				mode_btn.set_meta("focus_id", "mode_%s" % id)
				if on_machine_mode.is_valid():
					mode_btn.pressed.connect(on_machine_mode.bind(id))
				action.add_child(mode_btn)
			if logic.machine_has_module(state, id):
				var mp := UiKit.make_pill("Module installé", C_GREEN, 26)
				mp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				action.add_child(mp)
			elif lvl > 0 and int(state.get("module_kits", 0)) > 0:
				# Bouton affiché uniquement quand un module est réellement installable.
				var kits := int(state.get("module_kits", 0))
				var mod_btn := UiKit.make_button("Installer module (%d)" % kits, "secondary", 214.0, 28, UiKit.TOUCH_MIN)
				mod_btn.accessibility_name = "Installer un module sur %s" % String(def.name)
				mod_btn.set_meta("focus_id", "module_%s" % id)
				if on_install_module.is_valid():
					mod_btn.pressed.connect(on_install_module.bind(id))
				action.add_child(mod_btn)
			v.add_child(card)
		var bd: Array = logic.power_breakdown(state)
		if not bd.is_empty():
			v.add_child(_section_title("BILAN ÉNERGÉTIQUE"))
			var bcard := UiKit.make_panel(UiKit.card_box(22, 14))
			var bcol := UiKit.make_col(6)
			bcard.add_child(bcol)
			for row in bd:
				var pct := int(round(clampf(float(row.share), 0.0, 9.0) * 100.0))
				var mname := String(GameData.machine_mode_def(String(row.id), String(row.mode)).get("name", String(row.mode)))
				bcol.add_child(UiKit.make_label("%s Niv. %d · %s — %s énergie (%d %% de la capacité)" % [String(row.name), int(row.level), mname, GameData.format_decimal(float(row.demand), 1), pct], 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			var status := "Manque d'énergie : les machines tournent à %d %% de leur puissance." % eff if eff < 99 else "Toutes les machines sont alimentées à 100 %%."
			bcol.add_child(UiKit.make_label(status, 27, eff_col, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			v.add_child(bcard)
			if eff < 99:
				v.add_child(UiKit.make_label("Ajoute des centrales ou choisis le mode Rendement pour relever l'efficacité.", 27, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	elif subtab == "techs":
		for branch in GameData.TECH_BRANCHES:
			var branch_id := String(branch.id)
			var bcol := Color(String(branch.color))
			v.add_child(_section_title(String(branch.name).to_upper(), bcol.lightened(0.15)))
			for def in GameData.TECHS:
				if String(def.branch) != branch_id:
					continue
				var id := String(def.id)
				var lvl: int = logic.tech_level(state, id)
				var max_lvl := int(def.max_level)
				var maxed := lvl >= max_lvl
				var cost: Dictionary = logic.tech_cost_info(state, id)
				var can_buy: bool = logic.can_buy_tech(state, id)
				var lock: String = logic.tech_lock_reason(state, id)
				var card := UiKit.make_panel(UiKit.card_hi_box(Color(bcol, 0.42), 22, 14) if can_buy else UiKit.card_box(22, 14))
				var row := UiKit.make_row(16)
				row.alignment = BoxContainer.ALIGNMENT_CENTER
				card.add_child(row)
				var badge := UiKit.make_badge(String(def.icon), bcol if not maxed else C_GREEN, 68.0)
				badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(badge)
				var info := UiKit.make_col(3)
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(info)
				var head := UiKit.make_row(10)
				info.add_child(head)
				var name_l := UiKit.make_label(String(def.name), 34, C_TEXT, "bold")
				name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				head.add_child(name_l)
				head.add_child(UiKit.make_pill("%d / %d" % [lvl, max_lvl], bcol, 24))
				info.add_child(UiKit.make_label(String(def.desc), 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
				if lock != "":
					info.add_child(UiKit.make_label(lock, 26, C_GOLD_SOFT, "semi"))
				var action := UiKit.make_col(4)
				action.custom_minimum_size.x = 212.0
				action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(action)
				if maxed:
					var mp := UiKit.make_pill("Niveau max", C_GREEN, 26)
					mp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
					action.add_child(mp)
				else:
					var cost_txt := "%s" % GameData.format_number(int(cost.get("research", 0)))
					if int(cost.get("cores", 0)) > 0:
						cost_txt += "  +  %d noyau%s" % [int(cost.cores), "x" if int(cost.cores) > 1 else ""]
					action.add_child(_cost_row("book", cost_txt, C_TEAL, can_buy))
					var btn := UiKit.make_button("Étudier", "primary" if can_buy else "secondary", 212.0, 30, UiKit.TOUCH_MIN)
					btn.accessibility_name = String(def.name)
					btn.disabled = not can_buy
					btn.pressed.connect(on_tech.bind(id))
					action.add_child(btn)
				v.add_child(card)
	elif subtab == "atelier":
		_append_atelier_section(v, state, on_refine)
	elif subtab == "eternity":
		_append_eternity_section(v, state, on_eternal, on_buy_spec, on_respec)
	return scroll


static func _recipe_out_label(out: String) -> String:
	match out:
		"shards": return "éclats"
		"research": return "Savoir"
		"crystal": return "cristal"
		"module": return "kit de module"
		"stardust": return "poussière stellaire"
	return out


static func _append_atelier_section(v: VBoxContainer, state: Dictionary, on_refine: Callable) -> void:
	var logic = Game.logic
	v.add_child(_section_title("STOCK DE MINERAIS", C_TEAL.lightened(0.15)))
	v.add_child(UiKit.make_label("Stock consommé par les recettes : %s minerais. Le Codex garde tes découvertes." % GameData.format_number(logic.ore_stock_total(state)), 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	for row_i in 2:
		var st_row := UiKit.make_row(12)
		v.add_child(st_row)
		for col_i in 3:
			var cat_idx := row_i * 3 + col_i
			if cat_idx >= GameData.ORE_CATEGORIES.size():
				break
			var cat: Dictionary = GameData.ORE_CATEGORIES[cat_idx]
			st_row.add_child(_mini_stat(String(cat.name), GameData.format_number(logic.ore_category_stock(state, String(cat.id))), Color(String(cat.color))))
	v.add_child(UiKit.make_label("Kits de modules disponibles : %d  •  Recettes réalisées : %s" % [int(state.get("module_kits", 0)), GameData.format_number(int(state.get("stats", {}).get("ores_refined", 0)))], 28, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(_section_title("RECETTES DE RAFFINAGE"))
	v.add_child(UiKit.make_label("Transforme tes minerais en ressources utiles. Le stock sert aussi aux modules.", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	for def in GameData.REFINERY_RECIPES:
		var id := String(def.id)
		var col := Color(String(def.color))
		var lock: String = logic.recipe_lock_reason(state, id)
		var can_do: bool = logic.can_refine(state, id)
		var costs: Dictionary = logic.recipe_cost(state, id)
		var out_info: Dictionary = logic.recipe_output_info(state, id)
		var card := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.42), 22, 14) if can_do else UiKit.card_box(22, 14))
		var row := UiKit.make_row(16)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)
		var badge := UiKit.make_badge(String(def.icon), col if lock == "" else Color(0.5, 0.57, 0.72), 68.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var info := UiKit.make_col(3)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info)
		var head := UiKit.make_row(10)
		info.add_child(head)
		var nl := UiKit.make_label(String(def.name), 34, C_TEXT, "bold")
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(nl)
		head.add_child(UiKit.make_pill("Débloquée" if lock == "" else "Verrouillée", C_GREEN if lock == "" else C_MUTED, 24))
		info.add_child(UiKit.make_label(String(def.desc), 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		var cost_parts: Array = []
		for cat in costs.keys():
			var cname := String(cat)
			for cdef in GameData.ORE_CATEGORIES:
				if String(cdef.id) == String(cat):
					cname = String(cdef.name)
					break
			cost_parts.append("%s %d/%d" % [cname, logic.ore_category_stock(state, String(cat)), int(costs[cat])])
		var cost_txt := " • ".join(cost_parts)
		info.add_child(UiKit.make_label(cost_txt, 25, col.lightened(0.18) if can_do else C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		var out_txt := "Produit : +%s %s" % [GameData.format_number(int(out_info.amount)), _recipe_out_label(String(out_info.out))]
		if logic.refine_yield_multiplier(state) > 1.001:
			out_txt += "  (rendement ×%s)" % GameData.format_decimal(logic.refine_yield_multiplier(state), 2)
		info.add_child(UiKit.make_label(out_txt, 27, C_TEAL.lightened(0.12), "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		if lock != "":
			info.add_child(UiKit.make_label(lock, 26, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		var action := UiKit.make_col(4)
		action.custom_minimum_size.x = 204.0
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(action)
		var btn := UiKit.make_button("Raffiner", "primary" if can_do else "secondary", 204.0, 32, UiKit.TOUCH_MIN)
		btn.accessibility_name = "Recette %s" % String(def.name)
		btn.set_meta("focus_id", "refine_%s" % id)
		btn.disabled = not can_do
		if on_refine.is_valid():
			btn.pressed.connect(on_refine.bind(id))
		action.add_child(btn)
		v.add_child(card)


# ---------------------------------------------------------------------------
# CONSTELLATION / RENAISSANCE
# ---------------------------------------------------------------------------

static func _append_doctrines_section(v: VBoxContainer, state: Dictionary, on_doctrine: Callable) -> void:
	var logic = Game.logic
	v.add_child(_section_title("DOCTRINES DE L'EMPIRE", C_GOLD_SOFT))
	v.add_child(UiKit.make_label("La doctrine s'applique pour toute l'ère : choisis-la pour le prochain cycle, ou tout de suite avant ta première Renaissance.", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	var active: Dictionary = logic.active_doctrine(state)
	var next_def: Dictionary = logic.next_doctrine_def(state)
	var active_txt := String(active.get("name", "Cycle neutre (aucune doctrine)"))
	var next_txt := String(next_def.get("name", "Cycle neutre (aucune doctrine)"))
	v.add_child(UiKit.make_label("Active : %s  •  Prochaine Renaissance : %s" % [active_txt, next_txt], 29, C_GOLD.lightened(0.2), "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	var next_id := String(state.get("next_doctrine", ""))
	for def in GameData.DOCTRINES:
		var id := String(def.id)
		var col := Color(String(def.color))
		var selected := next_id == id
		var card := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.5), 24, 16) if selected else UiKit.card_box(24, 16))
		var row := UiKit.make_row(16)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)
		var badge := UiKit.make_badge(String(def.icon), col, 72.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var info := UiKit.make_col(3)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info)
		var head := UiKit.make_row(10)
		info.add_child(head)
		var nl := UiKit.make_label(String(def.name), 34, C_TEXT, "bold")
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(nl)
		head.add_child(UiKit.make_pill("Choisie" if selected else ("Active" if String(state.get("doctrine", "")) == id else "Disponible"), C_GREEN if selected or String(state.get("doctrine", "")) == id else col, 24))
		info.add_child(UiKit.make_label(String(def.desc), 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		info.add_child(UiKit.make_label(String(def.bonus), 27, C_GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		info.add_child(UiKit.make_label(String(def.malus), 26, C_CORAL, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		var action := UiKit.make_col(4)
		action.custom_minimum_size.x = 204.0
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(action)
		var btn := UiKit.make_button("Choisie" if selected else "Choisir", "primary" if selected else "secondary", 204.0, 32, UiKit.TOUCH_MIN)
		btn.accessibility_name = "Doctrine %s" % String(def.short)
		btn.accessibility_description = "Bonus : %s. Contrepartie : %s." % [String(def.bonus), String(def.malus)]
		btn.set_meta("focus_id", "doctrine_%s" % id)
		btn.disabled = selected
		if on_doctrine.is_valid():
			btn.pressed.connect(on_doctrine.bind(id))
		action.add_child(btn)
		v.add_child(card)
	if next_id != "":
		var none_btn := UiKit.make_button("Revenir au cycle neutre", "secondary", 0.0, 28, UiKit.TOUCH_MIN)
		none_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none_btn.accessibility_name = "Aucune doctrine"
		none_btn.set_meta("focus_id", "doctrine_none")
		if on_doctrine.is_valid():
			none_btn.pressed.connect(on_doctrine.bind(""))
		v.add_child(none_btn)


static func build_stars(state: Dictionary, on_constellation: Callable, on_prestige: Callable, on_seal: Callable = Callable(), on_stardust_well: Callable = Callable(), on_assisted_toggle: Callable = Callable(), on_assisted_threshold: Callable = Callable(), on_assisted_confirm: Callable = Callable(), on_doctrine: Callable = Callable(), subtab: String = "renaissance", on_switch: Callable = Callable()) -> Control:
	var parts: Array = _scroll_root("BOUCLE ÉTERNELLE", "Étoiles", "Renaissance, doctrines, constellations et sceaux : choisis ta voie.", C_GOLD)
	var scroll: ScrollContainer = parts[0]
	var v: VBoxContainer = parts[1]
	var tabs: Array = [["renaissance", "Renaissance"], ["doctrines", "Doctrines"], ["constellations", "Constellations"], ["seals", "Sceaux"]]
	if not _has_subtab(tabs, subtab):
		subtab = "renaissance"
	v.add_child(_subtab_row(tabs, subtab, on_switch))
	match subtab:
		"doctrines":
			_append_doctrines_section(v, state, on_doctrine)
		"constellations":
			_append_constellations_section(v, state, on_constellation)
		"seals":
			_append_seals_section(v, state, on_seal, on_stardust_well)
		_:
			_append_renaissance_section(v, state, on_prestige, on_assisted_toggle, on_assisted_threshold, on_assisted_confirm)
	return scroll


static func _append_renaissance_section(v: VBoxContainer, state: Dictionary, on_prestige: Callable, on_assisted_toggle: Callable, on_assisted_threshold: Callable, on_assisted_confirm: Callable) -> void:
	var logic = Game.logic
	var run := int(state.run_shards_earned)
	var threshold: int = logic.prestige_threshold(state)
	var can_p: bool = logic.can_prestige(state)
	var reward: int = logic.prestige_reward(state)
	var card := UiKit.make_panel(UiKit.card_hi_box(Color(C_GOLD, 0.55), 24, 22))
	var col := UiKit.make_col(14)
	card.add_child(col)
	var head := UiKit.make_row(18)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(head)
	var badge := UiKit.make_badge("sun", C_GOLD, 88.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(badge)
	var hinfo := UiKit.make_col(2)
	hinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hinfo)
	hinfo.add_child(UiKit.make_label("Renaissance", 42, C_GOLD_SOFT, "bold"))
	hinfo.add_child(UiKit.make_label("Repars du Sanctuaire de l'Aube avec de la poussière stellaire. Tu gardes cristaux, poussière stellaire, reliques, machines, technologies, Noyaux, codex et sceaux ; les éclats de l'ère repartent de zéro.", 29, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	var bar := UiKit.make_bar(float(mini(run, threshold)), float(threshold), C_GOLD, 20.0)
	col.add_child(bar)
	var prow := UiKit.make_row(12)
	col.add_child(prow)
	var pl := UiKit.make_label("Éclats de l'ère : %s / %s" % [GameData.format_number(run), GameData.format_number(threshold)], 29, C_MUTED, "semi")
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prow.add_child(pl)
	var pr_text := "Poussière stellaire +%d" % reward if can_p else "Encore %s éclats" % GameData.format_number(threshold - run)
	prow.add_child(UiKit.make_label(pr_text, 30, C_GOLD.lightened(0.2) if can_p else C_MUTED, "bold"))
	var pbtn := UiKit.make_button("Renaître", "primary" if can_p else "secondary", 0.0, 38, UiKit.TOUCH_MIN)
	pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pbtn.disabled = not can_p
	pbtn.pressed.connect(on_prestige)
	col.add_child(pbtn)
	v.add_child(card)

	if logic.assisted_prestige_unlocked(state):
		_append_assisted_section(v, state, on_assisted_toggle, on_assisted_threshold, on_assisted_confirm)

	v.add_child(_section_title("BILAN DE L'ÈRE"))
	var stats := UiKit.make_row(14)
	stats.add_child(_mini_stat("Renaissances", str(int(state.stats.prestiges)), C_GOLD))
	stats.add_child(_mini_stat("Meilleure ère", GameData.format_number(int(state.stats.best_run_shards)), C_TEAL))
	stats.add_child(_mini_stat("Poussière totale", GameData.format_number(int(state.stats.stardust_earned)), C_VIOLET))
	v.add_child(stats)


static func _append_assisted_section(v: VBoxContainer, state: Dictionary, on_assisted_toggle: Callable, on_assisted_threshold: Callable, on_assisted_confirm: Callable) -> void:
	var logic = Game.logic
	v.add_child(_section_title("RENAISSANCE ASSISTÉE"))
	var acard := UiKit.make_panel(UiKit.card_box(24, 18))
	var acol := UiKit.make_col(12)
	acard.add_child(acol)
	var a_enabled: bool = logic.assisted_prestige_enabled(state)
	var a_pct: int = logic.assisted_prestige_threshold_pct(state)
	var a_target: int = logic.assisted_prestige_target(state)
	var a_confirm: bool = logic.assisted_prestige_confirm(state)
	var a_ready: bool = logic.assisted_prestige_ready(state)
	var ahead := UiKit.make_row(12)
	acol.add_child(ahead)
	var aname := UiKit.make_label("Renaissance assistée", 36, C_TEXT, "bold")
	aname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ahead.add_child(aname)
	ahead.add_child(UiKit.make_pill("Activée" if a_enabled else "Désactivée", C_GREEN if a_enabled else C_MUTED, 26))
	var a_seuil := UiKit.make_label("Seuil : %d %% du seuil de Renaissance, soit %s éclats." % [a_pct, GameData.format_number(a_target)], 29, C_GOLD.lightened(0.2), "semi", HORIZONTAL_ALIGNMENT_LEFT, true)
	acol.add_child(a_seuil)
	var a_mode := "Confirmation demandée avant chaque relance." if a_confirm else "Relance automatique dès que le seuil est atteint."
	if not a_enabled:
		a_mode = "Option désactivée : la Renaissance reste manuelle."
	acol.add_child(UiKit.make_label(a_mode, 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	if a_ready:
		acol.add_child(UiKit.make_label("Seuil atteint : prêt à renaître." if a_confirm else "Seuil atteint : relance en cours.", 28, C_GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	var ctrl := UiKit.make_row(12)
	acol.add_child(ctrl)
	var minus_btn := UiKit.make_button("−", "secondary", UiKit.TOUCH_MIN, 30, UiKit.TOUCH_MIN)
	minus_btn.accessibility_name = "Baisser le seuil de Renaissance assistée"
	minus_btn.set_meta("focus_id", "assisted_minus")
	minus_btn.disabled = a_pct <= int(GameData.ASSISTED_PRESTIGE_MIN_PCT)
	if on_assisted_threshold.is_valid():
		minus_btn.pressed.connect(on_assisted_threshold.bind(-1))
	ctrl.add_child(minus_btn)
	var plbl := UiKit.make_label("Seuil : %d %%" % a_pct, 30, C_GOLD.lightened(0.2), "semi", HORIZONTAL_ALIGNMENT_CENTER)
	plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl.add_child(plbl)
	var plus_btn := UiKit.make_button("+", "secondary", UiKit.TOUCH_MIN, 30, UiKit.TOUCH_MIN)
	plus_btn.accessibility_name = "Monter le seuil de Renaissance assistée"
	plus_btn.set_meta("focus_id", "assisted_plus")
	plus_btn.disabled = a_pct >= int(GameData.ASSISTED_PRESTIGE_MAX_PCT)
	if on_assisted_threshold.is_valid():
		plus_btn.pressed.connect(on_assisted_threshold.bind(1))
	ctrl.add_child(plus_btn)
	var arow2 := UiKit.make_row(12)
	acol.add_child(arow2)
	var toggle_btn := UiKit.make_button("Assistance : Activée" if a_enabled else "Assistance : Désactivée", "primary" if a_enabled else "secondary", 0.0, 32, UiKit.TOUCH_MIN)
	toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle_btn.accessibility_name = "Renaissance assistée"
	toggle_btn.accessibility_description = "Option activée." if a_enabled else "Option désactivée."
	toggle_btn.set_meta("focus_id", "assisted_toggle")
	if on_assisted_toggle.is_valid():
		toggle_btn.pressed.connect(on_assisted_toggle)
	arow2.add_child(toggle_btn)
	var confirm_btn := UiKit.make_button("Confirmation : Activée" if a_confirm else "Confirmation : Désactivée", "primary" if a_confirm else "secondary", 0.0, 32, UiKit.TOUCH_MIN)
	confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_btn.accessibility_name = "Confirmation avant la Renaissance assistée"
	confirm_btn.accessibility_description = "Confirmation demandée." if a_confirm else "Relance automatique sans confirmation."
	confirm_btn.set_meta("focus_id", "assisted_confirm")
	if on_assisted_confirm.is_valid():
		confirm_btn.pressed.connect(on_assisted_confirm)
	arow2.add_child(confirm_btn)
	v.add_child(acard)


static func _append_constellations_section(v: VBoxContainer, state: Dictionary, on_constellation: Callable) -> void:
	var logic = Game.logic
	v.add_child(_section_title("BÉNÉDICTIONS ÉTERNELLES"))
	for def in GameData.CONSTELLATIONS:
		var id := String(def.id)
		var colr := Color(String(def.color))
		var lvl: int = logic.constellation_level(state, id)
		var max_lvl := int(def.max_level)
		var cost: int = logic.constellation_cost(state, id)
		var maxed := cost < 0
		var affordable := not maxed and int(state.stardust) >= cost
		var ccard := UiKit.make_panel(UiKit.card_hi_box(Color(colr, 0.42), 24, 20) if affordable else UiKit.card_box(24, 20))
		var row := UiKit.make_row(20)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		ccard.add_child(row)
		var cbadge := UiKit.make_badge(String(def.icon), colr, 88.0)
		cbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(cbadge)
		var info := UiKit.make_col(5)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info)
		var chead := UiKit.make_row(12)
		info.add_child(chead)
		var cname := UiKit.make_label(String(def.name), 40, C_TEXT, "bold")
		cname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chead.add_child(cname)
		chead.add_child(UiKit.make_pill("Niv. %d / %d" % [lvl, max_lvl], colr, 26))
		info.add_child(UiKit.make_label(String(def.desc), 30, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		var action := UiKit.make_col(8)
		action.custom_minimum_size.x = 224.0
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(action)
		if maxed:
			var mp := UiKit.make_pill("Niveau max", C_GOLD, 28)
			mp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			action.add_child(mp)
		else:
			action.add_child(_cost_row("star", "Coût : %d" % cost, C_GOLD, affordable))
			var b := UiKit.make_button("Éveiller", "primary" if affordable else "secondary", 224.0, 34, UiKit.TOUCH_MIN)
			b.accessibility_name = String(def.name)
			b.disabled = not affordable
			b.pressed.connect(on_constellation.bind(id))
			action.add_child(b)
		v.add_child(ccard)


static func _append_seals_section(v: VBoxContainer, state: Dictionary, on_seal: Callable, on_stardust_well: Callable) -> void:
	var logic = Game.logic
	v.add_child(_section_title("SCEAUX D'ÉTERNITÉ"))
	v.add_child(UiKit.make_label("Des voies permanentes qui changent ta façon de renaître.", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	for def in GameData.SEALS:
		var sid := String(def.id)
		var scol := Color(String(def.color))
		var slvl: int = logic.seal_level(state, sid)
		var smax := int(def.max_level)
		var scost: int = logic.seal_cost(state, sid)
		var s_can: bool = logic.can_buy_seal(state, sid)
		var s_lock: String = logic.seal_lock_reason(state, sid)
		var scard := UiKit.make_panel(UiKit.card_hi_box(Color(scol, 0.42), 24, 16) if s_can else UiKit.card_box(24, 16))
		var srow := UiKit.make_row(18)
		srow.alignment = BoxContainer.ALIGNMENT_CENTER
		scard.add_child(srow)
		var sbadge := UiKit.make_badge(String(def.icon), scol, 78.0)
		sbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		srow.add_child(sbadge)
		var sinfo := UiKit.make_col(4)
		sinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sinfo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		srow.add_child(sinfo)
		var shead := UiKit.make_row(10)
		sinfo.add_child(shead)
		var sname := UiKit.make_label(String(def.name), 36, C_TEXT, "bold")
		sname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shead.add_child(sname)
		shead.add_child(UiKit.make_pill(("Niv. %d / %d" % [slvl, smax]) if smax > 1 else ("Gravé" if slvl > 0 else "À graver"), scol, 26))
		sinfo.add_child(UiKit.make_label(String(def.desc), 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		if s_lock != "" and scost >= 0:
			sinfo.add_child(UiKit.make_label(s_lock, 26, C_GOLD_SOFT, "semi"))
		var saction := UiKit.make_col(6)
		saction.custom_minimum_size.x = 214.0
		saction.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		srow.add_child(saction)
		if scost < 0:
			var smp := UiKit.make_pill("Sceau complet", C_GREEN, 26)
			smp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			saction.add_child(smp)
		else:
			saction.add_child(_cost_row("star", "%d poussière" % scost, C_GOLD, s_can))
			var sbtn := UiKit.make_button("Graver", "primary" if s_can else "secondary", 214.0, 32, UiKit.TOUCH_MIN)
			sbtn.accessibility_name = String(def.name)
			sbtn.disabled = not s_can
			if on_seal.is_valid():
				sbtn.pressed.connect(on_seal.bind(sid))
			saction.add_child(sbtn)
		v.add_child(scard)
	if not logic.stardust_well_unlocked(state):
		# Le puits reste masqué tant que les constellations et les sceaux ne sont pas terminés.
		return
	v.add_child(_section_title("PUITS DE POUSSIÈRE STELLAIRE"))
	v.add_child(UiKit.make_label("Transforme ta poussière stellaire en excès en bonus permanent de Renaissance.", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	var w_lvl: int = logic.stardust_well_level(state)
	var w_info: Dictionary = logic.stardust_well_cost_info(state)
	var w_maxed := bool(w_info.maxed)
	var w_can: bool = logic.can_buy_stardust_well(state)
	var w_mult: float = logic.stardust_well_multiplier(state)
	var wcard := UiKit.make_panel(UiKit.card_hi_box(Color(C_GOLD, 0.48), 24, 18) if w_can else UiKit.card_box(24, 18))
	var wrow := UiKit.make_row(18)
	wrow.alignment = BoxContainer.ALIGNMENT_CENTER
	wcard.add_child(wrow)
	var wbadge := UiKit.make_badge("star", C_GOLD, 84.0)
	wbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrow.add_child(wbadge)
	var winfo := UiKit.make_col(5)
	winfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	winfo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrow.add_child(winfo)
	var whead := UiKit.make_row(10)
	winfo.add_child(whead)
	var wname := UiKit.make_label("Puits stellaire", 38, C_TEXT, "bold")
	wname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	whead.add_child(wname)
	whead.add_child(UiKit.make_pill("Niv. %d / %d" % [w_lvl, GameData.STARDUST_WELL_MAX_LEVEL], C_GOLD if not w_maxed else C_GREEN, 26))
	winfo.add_child(UiKit.make_label("Bonus permanent : poussière stellaire gagnée à la Renaissance ×%s." % GameData.format_decimal(w_mult, 2), 30, C_GOLD.lightened(0.25), "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	var wpct := GameData.format_decimal(float(GameData.STARDUST_WELL_BONUS_PER_LEVEL) * 100.0, 1)
	winfo.add_child(UiKit.make_label("Chaque niveau ajoute %s %% au bonus." % wpct, 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	var waction := UiKit.make_col(6)
	waction.custom_minimum_size.x = 236.0
	waction.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrow.add_child(waction)
	if w_maxed:
		var wp := UiKit.make_pill("Niveau max", C_GREEN, 26)
		wp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		waction.add_child(wp)
	else:
		waction.add_child(_cost_row("star", "%s poussière" % GameData.format_number(int(w_info.cost)), C_GOLD, int(state.stardust) >= int(w_info.cost)))
		var wbtn := UiKit.make_button("Puiser", "primary" if w_can else "secondary", 236.0, 32, UiKit.TOUCH_MIN)
		wbtn.accessibility_name = "Puits de poussière stellaire"
		wbtn.disabled = not w_can
		if on_stardust_well.is_valid():
			wbtn.pressed.connect(on_stardust_well)
		waction.add_child(wbtn)
	v.add_child(wcard)


# ---------------------------------------------------------------------------
# DÉFIS
# ---------------------------------------------------------------------------

static func _pips_row(cycle_day: int, total: int = 7) -> HBoxContainer:
	var row := UiKit.make_row(8)
	for i in total:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(0, 12)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var col := C_GOLD if i < cycle_day else Color(1, 1, 1, 0.12)
		p.add_theme_stylebox_override("panel", UiKit.box(col, 6, Color(0, 0, 0, 0), 0, 0, 0))
		row.add_child(p)
	return row


static func _reward_text(rewards: Dictionary) -> String:
	var parts: Array = []
	var cr := int(rewards.get("crystals", 0))
	if cr > 0:
		parts.append("+%d cristal%s" % [cr, "s" if cr > 1 else ""])
	var co := int(rewards.get("cores", 0))
	if co > 0:
		parts.append("+%d noyau%s" % [co, "x" if co > 1 else ""])
	var re := int(rewards.get("research", 0))
	if re > 0:
		parts.append("+%d savoir" % re)
	var st := int(rewards.get("stardust", 0))
	if st > 0:
		parts.append("+%d poussière" % st)
	return " ".join(parts) if not parts.is_empty() else "Récompense"


static func _append_dashboard_section(v: VBoxContainer, state: Dictionary) -> void:
	var logic = Game.logic
	v.add_child(_section_title("TABLEAU DE BORD"))
	var row1 := UiKit.make_row(8)
	v.add_child(row1)
	row1.add_child(_mini_stat("Sanctuaires", "%d / %d" % [logic.biomes_owned(state), GameData.BIOMES.size()], C_TEAL))
	row1.add_child(_mini_stat("Profondeurs", "%d / 18" % logic.depths_owned(state), C_VIOLET))
	row1.add_child(_mini_stat("Codex", "%d / %d" % [logic.collection_count(state), logic.collection_total()], C_GOLD))
	var row2 := UiKit.make_row(8)
	v.add_child(row2)
	row2.add_child(_mini_stat("Niveaux techs", str(logic.techs_total(state)), C_TEAL))
	row2.add_child(_mini_stat("Niveaux machines", str(logic.machines_total(state)), C_VIOLET))
	row2.add_child(_mini_stat("Expéditions", str(logic.expedition_wins(state)) if logic.expeditions_unlocked(state) else "—", C_CORAL))
	var row3 := UiKit.make_row(8)
	v.add_child(row3)
	row3.add_child(_mini_stat("Maîtrise", "%d / %d" % [logic.total_mastery_tiers(state), GameData.BIOMES.size() * GameData.BIOME_MASTERY_MAX_TIER], C_GOLD))
	row3.add_child(_mini_stat("Défis éternels", str(logic.eternal_challenges_done(state)) if logic.challenges_unlocked(state) else "—", C_CORAL))


static func _exp_reward_summary(rw: Dictionary) -> String:
	var parts: Array = []
	if int(rw.get("research", 0)) > 0:
		parts.append("+%s savoir" % GameData.format_number(int(rw.research)))
	if int(rw.get("cores", 0)) > 0:
		parts.append("+%s noyaux" % GameData.format_number(int(rw.cores)))
	if int(rw.get("crystals", 0)) > 0:
		parts.append("+%s cristaux" % GameData.format_number(int(rw.crystals)))
	if int(rw.get("stardust", 0)) > 0:
		parts.append("+%s poussière" % GameData.format_number(int(rw.stardust)))
	if int(rw.get("module_kits", 0)) > 0:
		parts.append("+%s kit%s" % [int(rw.module_kits), "s" if int(rw.module_kits) > 1 else ""])
	if int(rw.get("rare_ores", 0)) > 0:
		parts.append("+%s minerais rares" % int(rw.rare_ores))
	return " • ".join(parts) if not parts.is_empty() else "Butin de la Faille"


static func _append_expeditions_section(v: VBoxContainer, state: Dictionary, on_expedition_open: Callable) -> void:
	var logic = Game.logic
	v.add_child(_section_title("EXPÉDITIONS DE LA FAILLE", C_CORAL.lightened(0.15)))
	v.add_child(UiKit.make_label("Un mode actif en salles : extraction, événements, gardiens et bonus temporaires à assembler. Ton pic et tes choix font la différence.", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	if not logic.expeditions_unlocked(state):
		_append_locked_card(v, "Expéditions verrouillées", "Découvre la Faille Primordiale (sceau de l'Éveil de la Faille) pour ouvrir les Expéditions de la Faille.")
		return
	var active: Dictionary = logic.expedition_active(state)
	var wins: int = logic.expedition_wins(state)
	var running := not active.is_empty()
	var col := Color("#FF7D8A")
	var card := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.5), 24, 18) if running else UiKit.card_box(24, 18))
	var row := UiKit.make_row(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)
	var badge := UiKit.make_badge("crown" if running else "boussole", col, 82.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var info := UiKit.make_col(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	var head := UiKit.make_row(10)
	info.add_child(head)
	var title_txt := "Expédition en cours" if running else "Expéditions disponibles"
	var title_l := UiKit.make_label(title_txt, 36, C_TEXT, "bold")
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_l)
	head.add_child(UiKit.make_pill("Victoires : %d" % wins, col, 24))
	if running:
		var diff := GameData.expedition_difficulty(int(active.get("difficulty", 0)))
		var room_txt := "%s  •  Salle %d / %d — %s" % [String(diff.name), int(active.get("index", 0)) + 1, int(active.get("total", 5)), String(active.get("name", ""))]
		info.add_child(UiKit.make_label(room_txt, 28, col.lightened(0.2), "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		var state_txt := "Choisis un bonus temporaire pour poursuivre." if String(active.get("phase", "")) == "buff" else String(active.get("desc", ""))
		info.add_child(UiKit.make_label(state_txt, 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	else:
		info.add_child(UiKit.make_label("5 difficultés, de 5 à 10 salles. Les gains servent directement ton empire : Savoir, Noyaux, cristaux, poussière et modules.", 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	var action := UiKit.make_col(4)
	action.custom_minimum_size.x = 232.0
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(action)
	var btn := UiKit.make_button("Reprendre" if running else "Ouvrir", "primary" if running else "secondary", 232.0, 32, UiKit.TOUCH_MIN)
	btn.accessibility_name = "Expéditions de la Faille"
	btn.set_meta("focus_id", "expedition_open")
	if on_expedition_open.is_valid():
		btn.pressed.connect(on_expedition_open)
	action.add_child(btn)
	v.add_child(card)


static func build_expedition_content(state: Dictionary, on_start: Callable, on_strike: Callable, on_buff: Callable, on_abandon: Callable) -> VBoxContainer:
	var logic = Game.logic
	var v := UiKit.make_col(16)
	var active: Dictionary = logic.expedition_active(state)
	var wins: int = logic.expedition_wins(state)
	if active.is_empty():
		v.add_child(UiKit.make_label("Choisis une difficulté. Chaque expédition est déterministe à partir de sa graine et se sauvegarde automatiquement à chaque salle.", 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		for idx in GameData.EXPEDITION_DIFFICULTIES.size():
			var def: Dictionary = GameData.EXPEDITION_DIFFICULTIES[idx]
			var unlocked: bool = logic.expedition_difficulty_unlocked(state, idx)
			var preview: Dictionary = logic.expedition_reward_preview(state, idx)
			var col := Color("#FF7D8A" if idx % 2 == 0 else "#C5B4FF")
			var card := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.42), 22, 14) if unlocked else UiKit.card_box(22, 14))
			var row := UiKit.make_row(14)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			card.add_child(row)
			var badge := UiKit.make_badge("crown" if unlocked else "lock", col if unlocked else Color(0.5, 0.57, 0.72), 62.0)
			badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(badge)
			var info := UiKit.make_col(2)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(info)
			var head := UiKit.make_row(8)
			info.add_child(head)
			var nl := UiKit.make_label(String(def.name), 32, C_TEXT if unlocked else C_MUTED, "bold")
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			head.add_child(nl)
			head.add_child(UiKit.make_pill("%d salles" % int(def.rooms), col, 22))
			info.add_child(UiKit.make_label(String(def.desc), 25, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			var rewards_txt := _exp_reward_summary(preview)
			info.add_child(UiKit.make_label(rewards_txt, 25, C_GOLD_SOFT if unlocked else C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			if not unlocked:
				info.add_child(UiKit.make_label("Victoires requises : %d (actuelles : %d)" % [int(def.unlock_wins), wins], 24, C_CORAL, "semi"))
			var btn := UiKit.make_button("Lancer", "primary" if unlocked else "secondary", 150.0, 30, UiKit.TOUCH_MIN)
			btn.accessibility_name = "Lancer l'expédition %s" % String(def.name)
			btn.set_meta("focus_id", "exp_start_%d" % idx)
			btn.disabled = not unlocked
			if on_start.is_valid():
				btn.pressed.connect(on_start.bind(idx))
			row.add_child(btn)
			v.add_child(card)
		return v
	var diff_idx := int(active.get("difficulty", 0))
	var diff := GameData.expedition_difficulty(diff_idx)
	var info_card := UiKit.make_panel(UiKit.card_hi_box(Color("#FF7D8A", 0.55), 24, 16))
	var icol := UiKit.make_col(8)
	info_card.add_child(icol)
	var ihead := UiKit.make_row(10)
	var iname := UiKit.make_label(String(diff.name), 36, C_CORAL.lightened(0.2), "bold")
	iname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ihead.add_child(iname)
	ihead.add_child(UiKit.make_pill("Salle %d / %d" % [int(active.get("index", 0)) + 1, int(active.get("total", 5))], C_GOLD, 26))
	icol.add_child(ihead)
	icol.add_child(UiKit.make_label(String(active.get("name", "")), 30, C_TEXT, "bold"))
	icol.add_child(UiKit.make_label(String(active.get("desc", "")), 26, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	var buffs: Array = active.get("buffs", [])
	if not buffs.is_empty():
		var bnames: Array = []
		for bid in buffs:
			bnames.append(String(GameData.expedition_buff(String(bid)).get("name", String(bid))))
		icol.add_child(UiKit.make_label("Bonus actifs : " + " · ".join(bnames), 25, C_GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	if String(active.get("phase", "")) == "buff":
		var opts: Array = active.get("buff_options", [])
		for i in opts.size():
			var bdef := GameData.expedition_buff(String(opts[i]))
			var bcol := Color(String(bdef.get("color", "#FFD36A")))
			var bcard := UiKit.make_panel(UiKit.card_box(20, 12))
			var brow := UiKit.make_row(12)
			brow.alignment = BoxContainer.ALIGNMENT_CENTER
			bcard.add_child(brow)
			var bbadge := UiKit.make_badge(String(bdef.get("icon", "star")), bcol, 54.0)
			bbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			brow.add_child(bbadge)
			var binfo := UiKit.make_col(1)
			binfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			brow.add_child(binfo)
			binfo.add_child(UiKit.make_label(String(bdef.get("name", "Bonus")), 30, C_TEXT, "bold"))
			binfo.add_child(UiKit.make_label(String(bdef.get("desc", "")), 25, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			var choose := UiKit.make_button("Choisir", "primary", 150.0, 30, UiKit.TOUCH_MIN)
			choose.accessibility_name = "Bonus %s" % String(bdef.get("name", ""))
			choose.set_meta("focus_id", "exp_buff_%d" % i)
			if on_buff.is_valid():
				choose.pressed.connect(on_buff.bind(i))
			brow.add_child(choose)
			v.add_child(bcard)
	else:
		var hp := float(active.get("hp", 0.0))
		var max_hp := maxf(1.0, float(active.get("max_hp", 1.0)))
		var hbar := UiKit.make_bar(hp / max_hp, 1.0, C_CORAL, 20.0)
		icol.add_child(hbar)
		icol.add_child(UiKit.make_label("PV de la salle : %s / %s" % [GameData.format_number(int(ceil(hp))), GameData.format_number(int(round(max_hp)))], 26, C_GOLD_SOFT, "semi"))
		if String(active.get("kind", "")) in ["guardian", "boss"]:
			icol.add_child(UiKit.make_label("Point faible : frappe pendant la fenêtre dorée pour infliger ×1,6 dégâts.", 25, C_GOLD, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(info_card)
	var buttons := UiKit.make_row(12)
	v.add_child(buttons)
	if String(active.get("phase", "")) == "combat":
		var strike := UiKit.make_button("Frapper la salle", "primary", 0.0, 38, UiKit.TOUCH_MIN)
		strike.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strike.accessibility_name = "Frapper la salle d'expédition"
		strike.set_meta("focus_id", "exp_strike")
		if on_strike.is_valid():
			strike.pressed.connect(on_strike)
		buttons.add_child(strike)
	var abandon := UiKit.make_button("Abandonner", "danger", 0.0, 32, UiKit.TOUCH_MIN)
	abandon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abandon.accessibility_name = "Abandonner l'expédition"
	abandon.set_meta("focus_id", "exp_abandon")
	if on_abandon.is_valid():
		abandon.pressed.connect(on_abandon)
	buttons.add_child(abandon)
	return v


static func _contract_category_name(cat: String) -> String:
	for def in GameData.ORE_CATEGORIES:
		if String(def.id) == cat:
			return String(def.name)
	return cat


static func _contract_reward_text(reward: Dictionary) -> String:
	var parts: Array = []
	var cr := int(reward.get("crystals", 0))
	if cr > 0:
		parts.append("+%d cristal%s" % [cr, "s" if cr > 1 else ""])
	var co := int(reward.get("cores", 0))
	if co > 0:
		parts.append("+%d noyau%s" % [co, "x" if co > 1 else ""])
	var re := int(reward.get("research", 0))
	if re > 0:
		parts.append("+%s savoir" % GameData.format_number(re))
	var st := int(reward.get("stardust", 0))
	if st > 0:
		parts.append("+%d poussière" % st)
	var mk := int(reward.get("module_kits", 0))
	if mk > 0:
		parts.append("+%d kit%s de module" % [mk, "s" if mk > 1 else ""])
	var ores: Dictionary = reward.get("ores", {}) if reward.get("ores", {}) is Dictionary else {}
	for cat in ores.keys():
		var qty := int(ores[cat])
		if qty > 0:
			parts.append("+%d minerai%s %s" % [qty, "s" if qty > 1 else "", _contract_category_name(String(cat)).to_lower()])
	return " • ".join(parts) if not parts.is_empty() else "Récompense"


static func _append_contracts_section(v: VBoxContainer, state: Dictionary, on_set_contract: Callable, on_claim_contract: Callable) -> void:
	var logic = Game.logic
	v.add_child(_section_title("CONTRATS D'EXPLOITATION", C_TEAL.lightened(0.15)))
	v.add_child(UiKit.make_label("Des objectifs permanents par paliers : choisis un contrat principal, poursuis-le à ton rythme et réclame des ressources utiles. Seul le contrat principal progresse ; changer de contrat principal conserve la progression de chacun.", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	if not logic.contracts_unlocked(state):
		_append_locked_card(v, "Contrats verrouillés", "Construis ta première installation dans l'Empire minier pour ouvrir les contrats d'exploitation.")
		return
	var active_id := ""
	var raw_contracts = state.get("contracts", {})
	if raw_contracts is Dictionary:
		active_id = String(raw_contracts.get("active", ""))
	if active_id == "" or logic.contract_unlock_reason(state, active_id) != "":
		v.add_child(UiKit.make_label("Aucun contrat principal sélectionné : choisis-en un pour qu'il progresse.", 27, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	elif logic.contract_tier(state, active_id) >= int(GameData.CONTRACT_MAX_TIERS):
		v.add_child(UiKit.make_label("Contrat principal maîtrisé : choisis-en un nouveau pour continuer.", 27, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	var locked_names: Array = []
	for def in GameData.CONTRACTS:
		var cid := String(def.id)
		var info: Dictionary = logic.contract_info(state, cid)
		if not bool(info.get("unlocked", false)):
			locked_names.append("%s (%s)" % [String(def.name), String(info.lock_reason).trim_suffix(".")])
			continue
		var col := Color(String(def.color))
		var maxed := bool(info.maxed)
		var can_claim := bool(info.claimable)
		var is_active := bool(info.active)
		var card := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.5), 24, 16) if can_claim else UiKit.card_box(24, 16))
		var row := UiKit.make_row(16)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)
		var badge := UiKit.make_badge(String(def.icon), col if not maxed else Color(0.5, 0.58, 0.72), 72.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var info_col := UiKit.make_col(4)
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info_col)
		var head := UiKit.make_row(10)
		info_col.add_child(head)
		var name_l := UiKit.make_label(String(def.name), 34, C_TEXT if not maxed else C_MUTED, "bold")
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_l)
		if is_active and not maxed:
			head.add_child(UiKit.make_pill("Principal", C_GOLD, 24))
		head.add_child(UiKit.make_pill("Palier %d / %d" % [int(info.tier), int(info.max_tier)] if not maxed else "Maîtrisé", col if not maxed else C_GREEN, 24))
		info_col.add_child(UiKit.make_label(String(info.desc), 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		if not maxed:
			var prow := UiKit.make_row(10)
			info_col.add_child(prow)
			var bar := UiKit.make_bar(float(info.ratio), 1.0, col, 14.0)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			prow.add_child(bar)
			var prog_l := UiKit.make_label("%s / %s" % [GameData.format_number(int(info.progress)), GameData.format_number(int(info.target))], 26, col.lightened(0.25), "num")
			prog_l.size_flags_horizontal = Control.SIZE_SHRINK_END
			prow.add_child(prog_l)
			info_col.add_child(UiKit.make_label(_contract_reward_text(info.get("reward", {})), 25, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		var action := UiKit.make_col(6)
		action.custom_minimum_size.x = 196.0
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(action)
		var claim_state := "Réclamer" if can_claim else ("Maîtrisé" if maxed else "En cours")
		var claim_btn := UiKit.make_button(claim_state, "primary" if can_claim else "secondary", 196.0, 30, UiKit.TOUCH_MIN)
		claim_btn.accessibility_name = "Contrat %s : %s" % [String(def.name), claim_state]
		claim_btn.set_meta("focus_id", "contract_claim_%s" % cid)
		claim_btn.disabled = not can_claim
		if on_claim_contract.is_valid():
			claim_btn.pressed.connect(on_claim_contract.bind(cid))
		action.add_child(claim_btn)
		var active_btn := UiKit.make_button("Principal" if is_active else "Choisir", "secondary", 196.0, 28, UiKit.TOUCH_MIN)
		active_btn.accessibility_name = ("Contrat principal : %s" if is_active else "Définir %s comme contrat principal") % String(def.name)
		active_btn.set_meta("focus_id", "contract_pick_%s" % cid)
		active_btn.disabled = is_active or maxed
		if on_set_contract.is_valid():
			active_btn.pressed.connect(on_set_contract.bind(cid))
		action.add_child(active_btn)
		v.add_child(card)
	if not locked_names.is_empty():
		v.add_child(UiKit.make_label("Contrats à venir : " + " · ".join(locked_names), 25, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))


static func _append_today_sections(v: VBoxContainer, state: Dictionary, on_claim_quest: Callable, on_claim_blessing: Callable, today: String, yesterday: String) -> void:
	var logic = Game.logic
	# Rituel du jour.
	var preview: Dictionary = logic.blessing_preview(state, today, yesterday)
	var claimable := bool(preview.claimable)
	var cycle_day := int(preview.cycle_day)
	var streak := int(preview.streak)
	var bcard := UiKit.make_panel(UiKit.card_hi_box(Color(C_GOLD, 0.58), 24, 20) if claimable else UiKit.card_box(24, 20))
	var brow := UiKit.make_row(20)
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	bcard.add_child(brow)
	var bbadge := UiKit.make_badge("gift", C_GOLD, 92.0)
	bbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brow.add_child(bbadge)
	var binfo := UiKit.make_col(6)
	binfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	binfo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brow.add_child(binfo)
	var bhead := UiKit.make_row(12)
	binfo.add_child(bhead)
	var bname := UiKit.make_label("Rituel du jour", 40, C_GOLD_SOFT, "bold")
	bname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bhead.add_child(bname)
	bhead.add_child(UiKit.make_pill("Jour %d / 7" % cycle_day, C_GOLD, 26))
	var bc := int(preview.crystals)
	binfo.add_child(UiKit.make_label("Série : %d jour%s  •  +%s éclats et +%d cristal%s" % [streak, "s" if streak > 1 else "", GameData.format_number(int(preview.shards)), bc, "s" if bc > 1 else ""], 30, C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	binfo.add_child(_pips_row(cycle_day, 7))
	var baction := UiKit.make_col(8)
	baction.custom_minimum_size.x = 224.0
	baction.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brow.add_child(baction)
	var bbtn := UiKit.make_button("Réclamer" if claimable else "Réclamé", "primary" if claimable else "secondary", 224.0, 34, UiKit.TOUCH_MIN)
	bbtn.accessibility_name = "Rituel du jour"
	bbtn.disabled = not claimable
	bbtn.pressed.connect(on_claim_blessing)
	baction.add_child(bbtn)
	v.add_child(bcard)

	# Quêtes du jour.
	v.add_child(_section_title("QUÊTES DU JOUR"))
	var ids: Array = state.quests.get("ids", [])
	var claimed_arr: Array = state.quests.get("claimed", [])
	for i in ids.size():
		var def := GameData.quest(String(ids[i]))
		if def.is_empty():
			continue
		var col := Color(String(def.color))
		var target := int(def.target)
		var progress: int = logic.quest_progress(state, i)
		var claimed := i < claimed_arr.size() and bool(claimed_arr[i])
		var can_claim: bool = logic.is_quest_claimable(state, i)
		var qcard := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.5), 24, 18) if can_claim else UiKit.card_box(24, 18))
		var qrow := UiKit.make_row(18)
		qrow.alignment = BoxContainer.ALIGNMENT_CENTER
		qcard.add_child(qrow)
		var qbadge := UiKit.make_badge(String(def.icon), col, 82.0)
		qbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		qrow.add_child(qbadge)
		var qinfo := UiKit.make_col(5)
		qinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qinfo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		qrow.add_child(qinfo)
		var qhead := UiKit.make_row(10)
		qinfo.add_child(qhead)
		var qname := UiKit.make_label(String(def.title), 38, C_TEXT, "bold")
		qname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qhead.add_child(qname)
		if claimed:
			qhead.add_child(UiKit.make_pill("Terminée", C_GREEN, 26))
		var qc := int(def.crystals)
		qinfo.add_child(UiKit.make_label("%s  •  +%s éclats, +%d cristal%s" % [String(def.desc), GameData.format_number(logic.quest_shard_reward(state)), qc, "s" if qc > 1 else ""], 28, C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		var prow := UiKit.make_row(12)
		qinfo.add_child(prow)
		var qbar := UiKit.make_bar(float(progress), float(target), col, 16.0)
		qbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prow.add_child(qbar)
		var qprog := UiKit.make_label("%d / %d" % [progress, target], 28, col.lightened(0.25), "num")
		qprog.size_flags_horizontal = Control.SIZE_SHRINK_END
		prow.add_child(qprog)
		var qaction := UiKit.make_col(8)
		qaction.custom_minimum_size.x = 214.0
		qaction.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		qrow.add_child(qaction)
		var qbtn := UiKit.make_button("Réclamer" if can_claim else ("Réclamé" if claimed else "En cours"), "primary" if can_claim else "secondary", 214.0, 32, UiKit.TOUCH_MIN)
		qbtn.accessibility_name = String(def.title)
		qbtn.disabled = not can_claim
		qbtn.pressed.connect(on_claim_quest.bind(i))
		qaction.add_child(qbtn)
		v.add_child(qcard)


static func _append_milestones_section(v: VBoxContainer, state: Dictionary, on_claim_milestone: Callable) -> void:
	var logic = Game.logic
	var m_done := 0
	for mdef in GameData.MILESTONES:
		if bool(state.milestones_claimed.get(String(mdef.id), false)):
			m_done += 1
	v.add_child(_section_title("CHRONIQUES DE L'EMPIRE  •  %d / %d" % [m_done, GameData.MILESTONES.size()], C_GOLD_SOFT))
	v.add_child(UiKit.make_label("Des jalons permanents pour toute la vie de l'empire.", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	# Les jalons réclamables d'abord, puis ceux en cours, puis les jalons obtenus.
	var m_ordered: Array = []
	for pass_kind in 3:
		for mdef in GameData.MILESTONES:
			var claimed_flag := bool(state.milestones_claimed.get(String(mdef.id), false))
			var claimable_flag: bool = logic.is_milestone_claimable(state, mdef)
			if (pass_kind == 0 and claimable_flag) or (pass_kind == 1 and not claimed_flag and not claimable_flag) or (pass_kind == 2 and claimed_flag):
				m_ordered.append(mdef)
	for def in m_ordered:
		var mid := String(def.id)
		var mcol := Color(String(def.color))
		var m_claimed := bool(state.milestones_claimed.get(mid, false))
		var m_can: bool = logic.is_milestone_claimable(state, def)
		var m_prog: int = logic.milestone_progress(state, def)
		var m_target := int(def.target)
		var mcard := UiKit.make_panel(UiKit.card_hi_box(Color(mcol, 0.46), 20, 14) if m_can else UiKit.box(UiKit.COL_CARD, 24, Color(1, 1, 1, 0.07), 2, 20, 14))
		var mrow := UiKit.make_row(16)
		mrow.alignment = BoxContainer.ALIGNMENT_CENTER
		mcard.add_child(mrow)
		var mbadge := UiKit.make_badge(String(def.icon), mcol if not m_claimed else Color(0.5, 0.58, 0.72), 68.0)
		mbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mrow.add_child(mbadge)
		var minfo := UiKit.make_col(4)
		minfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		minfo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mrow.add_child(minfo)
		var mname := UiKit.make_label(String(def.name), 34, C_TEXT if not m_claimed else C_MUTED, "bold")
		minfo.add_child(mname)
		minfo.add_child(UiKit.make_label(String(def.desc), 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		var mprow := UiKit.make_row(10)
		minfo.add_child(mprow)
		var mbar := UiKit.make_bar(float(m_prog), float(m_target), mcol if not m_claimed else Color(0.5, 0.58, 0.72), 12.0)
		mbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mprow.add_child(mbar)
		var mprog := UiKit.make_label("%s / %s" % [GameData.format_number(m_prog), GameData.format_number(m_target)], 26, C_MUTED, "num")
		mprow.add_child(mprog)
		var maction := UiKit.make_col(4)
		maction.custom_minimum_size.x = 190.0
		maction.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mrow.add_child(maction)
		var mreward := UiKit.make_label(_reward_text(def.get("reward", {})), 26, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_CENTER)
		maction.add_child(mreward)
		var mbtn := UiKit.make_button("Réclamer" if m_can else ("Obtenu" if m_claimed else "À venir"), "primary" if m_can else "secondary", 190.0, 30, UiKit.TOUCH_MIN)
		mbtn.accessibility_name = String(def.name)
		mbtn.disabled = not m_can
		if on_claim_milestone.is_valid():
			mbtn.pressed.connect(on_claim_milestone.bind(mid))
		maction.add_child(mbtn)
		v.add_child(mcard)


static func _append_achievements_section(v: VBoxContainer, state: Dictionary, on_claim_achievement: Callable) -> void:
	var logic = Game.logic
	v.add_child(_section_title("EXPLOITS"))
	# Les exploits réclamables d'abord, puis ceux en cours, puis les exploits obtenus.
	var a_ordered: Array = []
	for pass_kind in 3:
		for adef in GameData.ACHIEVEMENTS:
			var claimed_flag := bool(state.achievements_claimed.get(String(adef.id), false))
			var claimable_flag: bool = logic.is_achievement_claimable(state, adef)
			if (pass_kind == 0 and claimable_flag) or (pass_kind == 1 and not claimed_flag and not claimable_flag) or (pass_kind == 2 and claimed_flag):
				a_ordered.append(adef)
	for def in a_ordered:
		var id := String(def.id)
		var col := Color(String(def.color))
		var claimed := bool(state.achievements_claimed.get(id, false))
		var can_claim: bool = logic.is_achievement_claimable(state, def)
		var progress: int = logic.achievement_progress(state, def)
		var target := int(def.target)
		var acard := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.46), 20, 14) if can_claim else UiKit.box(UiKit.COL_CARD, 24, Color(1, 1, 1, 0.07), 2, 20, 14))
		var arow := UiKit.make_row(16)
		arow.alignment = BoxContainer.ALIGNMENT_CENTER
		acard.add_child(arow)
		var abadge := UiKit.make_badge(String(def.icon), col if not claimed else Color(0.5, 0.58, 0.72), 72.0)
		abadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		arow.add_child(abadge)
		var ainfo := UiKit.make_col(4)
		ainfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ainfo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		arow.add_child(ainfo)
		var ahead := UiKit.make_row(10)
		ainfo.add_child(ahead)
		var aname := UiKit.make_label(String(def.name), 34, C_TEXT if not claimed else C_MUTED, "bold")
		aname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ahead.add_child(aname)
		ainfo.add_child(UiKit.make_label(String(def.desc), 28, C_MUTED, "medium"))
		var aprow := UiKit.make_row(10)
		ainfo.add_child(aprow)
		var abar := UiKit.make_bar(float(progress), float(target), col if not claimed else Color(0.5, 0.58, 0.72), 12.0)
		abar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aprow.add_child(abar)
		var aprog := UiKit.make_label("%s / %s" % [GameData.format_number(progress), GameData.format_number(target)], 26, C_MUTED, "num")
		aprog.size_flags_horizontal = Control.SIZE_SHRINK_END
		aprow.add_child(aprog)
		var aaction := UiKit.make_col(4)
		aaction.custom_minimum_size.x = 194.0
		aaction.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		arow.add_child(aaction)
		var reward_l := UiKit.make_label(_reward_text(def), 26, C_VIOLET.lightened(0.22), "semi", HORIZONTAL_ALIGNMENT_CENTER)
		aaction.add_child(reward_l)
		var abtn := UiKit.make_button("Réclamer" if can_claim else ("Obtenu" if claimed else "À venir"), "primary" if can_claim else "secondary", 194.0, 30, UiKit.TOUCH_MIN)
		abtn.accessibility_name = String(def.name)
		abtn.disabled = not can_claim
		abtn.pressed.connect(on_claim_achievement.bind(id))
		aaction.add_child(abtn)
		v.add_child(acard)


static func build_quests(state: Dictionary, on_claim_quest: Callable, on_claim_blessing: Callable, on_claim_achievement: Callable, today: String, yesterday: String, on_claim_milestone: Callable = Callable(), on_claim_challenge: Callable = Callable(), on_expedition_open: Callable = Callable(), on_start_eternal: Callable = Callable(), on_claim_eternal: Callable = Callable(), on_abandon_eternal: Callable = Callable(), on_set_contract: Callable = Callable(), on_claim_contract: Callable = Callable(), subtab: String = "today", on_switch: Callable = Callable()) -> Control:
	var logic = Game.logic
	var parts: Array = _scroll_root("DÉFIS DE L'AUBE", "Défis", "Ta récompense du jour, tes objectifs et tes activités, sans mélange.", C_TEAL)
	var scroll: ScrollContainer = parts[0]
	var v: VBoxContainer = parts[1]
	var tabs: Array = quests_subtabs(state)
	if not _has_subtab(tabs, subtab):
		subtab = "today"
	v.add_child(_subtab_row(tabs, subtab, on_switch))
	match subtab:
		"objectives":
			if logic.contracts_unlocked(state):
				_append_contracts_section(v, state, on_set_contract, on_claim_contract)
			_append_milestones_section(v, state, on_claim_milestone)
			_append_achievements_section(v, state, on_claim_achievement)
		"activities":
			if logic.expeditions_unlocked(state):
				_append_expeditions_section(v, state, on_expedition_open)
			_append_eternal_challenges_section(v, state, on_start_eternal, on_claim_eternal, on_abandon_eternal)
			_append_rendement_section(v, state, on_claim_challenge)
		"profile":
			_append_dashboard_section(v, state)
		_:
			_append_today_sections(v, state, on_claim_quest, on_claim_blessing, today, yesterday)
	return scroll


# ---------------------------------------------------------------------------
# ÉTERNITÉ : FORGE PRIMORDIALE ET DÉFIS DE RENDEMENT
# ---------------------------------------------------------------------------

static func _append_locked_card(v: VBoxContainer, title: String, desc: String) -> void:
	var card := UiKit.make_panel(UiKit.card_box(24, 18))
	var row := UiKit.make_row(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(row)
	var badge := UiKit.make_badge("lock", Color(0.55, 0.62, 0.78), 74.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var col := UiKit.make_col(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	col.add_child(UiKit.make_label(title, 34, C_TEXT, "bold"))
	col.add_child(UiKit.make_label(desc, 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(card)


static func _append_eternal_specs_section(v: VBoxContainer, state: Dictionary, on_buy_spec: Callable, on_respec: Callable) -> void:
	var logic = Game.logic
	v.add_child(_section_title("SPÉCIALISATIONS ÉTERNELLES", C_GOLD_SOFT))
	v.add_child(UiKit.make_label("Quatre branches permanentes, ouvertes avec la Forge primordiale niveau 1. Chaque niveau coûte des Noyaux et du Savoir ; la réinitialisation coûte %d Noyaux." % logic.eternal_respec_cost(state), 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	if logic.eternal_level(state) < 1:
		_append_locked_card(v, "Spécialisations verrouillées", "Atteins le niveau 1 de la Forge primordiale pour ouvrir Origine, Destruction, Industrie et Exploration.")
		return
	for def in GameData.ETERNAL_SPECS:
		var id := String(def.id)
		var col := Color(String(def.color))
		var lvl: int = logic.eternal_spec_level(state, id)
		var cost: Dictionary = logic.eternal_spec_cost_info(state, id)
		var can_buy: bool = logic.can_buy_eternal_spec(state, id)
		var maxed := bool(cost.get("maxed", false))
		var card := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.42), 22, 14) if can_buy else UiKit.card_box(22, 14))
		var row := UiKit.make_row(16)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)
		var badge := UiKit.make_badge(String(def.icon), col if not maxed else C_GREEN, 68.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var info := UiKit.make_col(3)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info)
		var head := UiKit.make_row(10)
		info.add_child(head)
		var nl := UiKit.make_label(String(def.name), 34, C_TEXT, "bold")
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(nl)
		head.add_child(UiKit.make_pill("%d / %d" % [lvl, int(def.max_level)], col if not maxed else C_GREEN, 24))
		info.add_child(UiKit.make_label(String(def.desc), 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		if not bool(cost.get("unlocked", false)):
			info.add_child(UiKit.make_label("Forge primordiale niveau 1 requise.", 26, C_GOLD_SOFT, "semi"))
		var action := UiKit.make_col(4)
		action.custom_minimum_size.x = 228.0
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(action)
		if maxed:
			var mp := UiKit.make_pill("Niveau max", C_GREEN, 26)
			mp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			action.add_child(mp)
		else:
			action.add_child(_cost_row("core", GameData.format_number(int(cost.get("cores", 0))), C_VIOLET, int(state.cores) >= int(cost.get("cores", 0))))
			action.add_child(_cost_row("book", GameData.format_number(int(cost.get("research", 0))), C_TEAL, int(state.research) >= int(cost.get("research", 0))))
			var btn := UiKit.make_button("Spécialiser", "primary" if can_buy else "secondary", 228.0, 30, UiKit.TOUCH_MIN)
			btn.accessibility_name = "Spécialisation %s" % String(def.name)
			btn.set_meta("focus_id", "spec_%s" % id)
			btn.disabled = not can_buy
			if on_buy_spec.is_valid():
				btn.pressed.connect(on_buy_spec.bind(id))
			action.add_child(btn)
		v.add_child(card)
	var respec_cost: int = logic.eternal_respec_cost(state)
	var can_respec: bool = logic.can_respec_eternal_specs(state)
	var respec_btn := UiKit.make_button("Réinitialiser les spécialisations (%d noyaux)" % respec_cost, "danger" if can_respec else "secondary", 0.0, 30, UiKit.TOUCH_MIN)
	respec_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	respec_btn.accessibility_name = "Réinitialiser les spécialisations éternelles"
	respec_btn.set_meta("focus_id", "spec_respec")
	respec_btn.disabled = not can_respec
	if on_respec.is_valid():
		respec_btn.pressed.connect(on_respec)
	v.add_child(respec_btn)


static func _append_eternity_section(v: VBoxContainer, state: Dictionary, on_eternal: Callable, on_buy_spec: Callable = Callable(), on_respec: Callable = Callable()) -> void:
	var logic = Game.logic
	v.add_child(_section_title("FORGE PRIMORDIALE", C_VIOLET.lightened(0.2)))
	v.add_child(UiKit.make_label("Chaque niveau renforce de 8 % les éclats, le Savoir et les Noyaux produits. Conservé à la Renaissance.", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	if not logic.eternal_unlocked(state):
		_append_locked_card(v, "Forge verrouillée", "Grave le sceau de l'Éveil de la Faille pour ouvrir la Forge primordiale.")
		_append_eternal_specs_section(v, state, on_buy_spec, on_respec)
		return
	var e_lvl: int = logic.eternal_level(state)
	var e_info: Dictionary = logic.eternal_cost_info(state)
	var e_maxed := bool(e_info.maxed)
	var e_can: bool = logic.can_buy_eternal(state)
	var e_mult: float = logic.eternal_multiplier(state)
	var ecard := UiKit.make_panel(UiKit.card_hi_box(Color(C_VIOLET, 0.48), 24, 18) if e_can else UiKit.card_box(24, 18))
	var erow := UiKit.make_row(18)
	erow.alignment = BoxContainer.ALIGNMENT_CENTER
	ecard.add_child(erow)
	var ebadge := UiKit.make_badge("core", C_VIOLET if not e_maxed else C_GREEN, 84.0)
	ebadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	erow.add_child(ebadge)
	var einfo := UiKit.make_col(5)
	einfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	einfo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	erow.add_child(einfo)
	var ehead := UiKit.make_row(10)
	einfo.add_child(ehead)
	var ename := UiKit.make_label("Noyau primordial", 38, C_TEXT, "bold")
	ename.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ehead.add_child(ename)
	ehead.add_child(UiKit.make_pill("Niv. %d" % e_lvl, C_VIOLET if not e_maxed else C_GREEN, 26))
	einfo.add_child(UiKit.make_label("Rendement éclats, Savoir et Noyaux : ×%s" % GameData.format_decimal(e_mult, 2), 30, C_VIOLET.lightened(0.28), "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	einfo.add_child(UiKit.make_label("Chaque niveau suivant ajoute 8 %. Le puits absorbe tes Noyaux et ton Savoir en excès.", 27, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	var eaction := UiKit.make_col(6)
	eaction.custom_minimum_size.x = 236.0
	eaction.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	erow.add_child(eaction)
	if e_maxed:
		var ep := UiKit.make_pill("Niveau max", C_GREEN, 26)
		ep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		eaction.add_child(ep)
	else:
		eaction.add_child(_cost_row("core", GameData.format_number(int(e_info.cores)), C_VIOLET, int(state.cores) >= int(e_info.cores)))
		eaction.add_child(_cost_row("book", GameData.format_number(int(e_info.research)), C_TEAL, int(state.research) >= int(e_info.research)))
		var ebtn := UiKit.make_button("Fondre", "primary" if e_can else "secondary", 236.0, 32, UiKit.TOUCH_MIN)
		ebtn.accessibility_name = "Forge primordiale"
		ebtn.disabled = not e_can
		if on_eternal.is_valid():
			ebtn.pressed.connect(on_eternal)
		eaction.add_child(ebtn)
	v.add_child(ecard)
	_append_eternal_specs_section(v, state, on_buy_spec, on_respec)


static func _append_rendement_section(v: VBoxContainer, state: Dictionary, on_claim_challenge: Callable) -> void:
	var logic = Game.logic
	var ch: Dictionary = logic.challenge_info(state)
	v.add_child(_section_title("DÉFIS DE RENDEMENT", C_GOLD_SOFT))
	v.add_child(UiKit.make_label("Des paliers répétables, toujours plus exigeants, qui rapportent des Noyaux et du Savoir pour la Forge primordiale.", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	if bool(ch.locked):
		_append_locked_card(v, "Défis verrouillés", "Grave le sceau de l'Éveil de la Faille pour ouvrir la Faille Primordiale et les défis de rendement.")
		v.add_child(_tip_card("moon", "Les défis alternent Moisson de l'ère (éclats gagnés dans l'ère) et Cadence hors-ligne (éclats/s automatiques).", C_TEAL))
		return
	var ch_col := Color(String(ch.color))
	var ch_can := bool(ch.claimable)
	var ch_max := bool(ch.maxed)
	var ch_tier := int(ch.tier)
	var ch_card := UiKit.make_panel(UiKit.card_hi_box(Color(ch_col, 0.5), 24, 18) if ch_can else UiKit.card_box(24, 18))
	var ch_row := UiKit.make_row(18)
	ch_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ch_card.add_child(ch_row)
	var ch_badge := UiKit.make_badge(String(ch.icon), ch_col if not ch_max else C_GREEN, 82.0)
	ch_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ch_row.add_child(ch_badge)
	var ch_info := UiKit.make_col(5)
	ch_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ch_row.add_child(ch_info)
	var ch_head := UiKit.make_row(10)
	ch_info.add_child(ch_head)
	var ch_name := UiKit.make_label(String(ch.title), 38, C_TEXT, "bold")
	ch_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_head.add_child(ch_name)
	ch_head.add_child(UiKit.make_pill("Palier %d" % (ch_tier + 1), ch_col if not ch_max else C_GREEN, 26))
	ch_info.add_child(UiKit.make_label(String(ch.desc), 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	var ch_prow := UiKit.make_row(12)
	ch_info.add_child(ch_prow)
	var ch_bar := UiKit.make_bar(float(ch.ratio), 1.0, ch_col, 16.0)
	ch_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch_prow.add_child(ch_bar)
	var ch_prog := UiKit.make_label("%s / %s" % [GameData.format_number(int(ch.value)), GameData.format_number(int(ch.target))], 27, ch_col.lightened(0.25), "num")
	ch_prog.size_flags_horizontal = Control.SIZE_SHRINK_END
	ch_prow.add_child(ch_prog)
	var ch_action := UiKit.make_col(6)
	ch_action.custom_minimum_size.x = 224.0
	ch_action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ch_row.add_child(ch_action)
	ch_action.add_child(UiKit.make_label("+%s noyaux" % GameData.format_number(int(ch.cores)), 26, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_CENTER))
	ch_action.add_child(UiKit.make_label("+%s savoir" % GameData.format_number(int(ch.research)), 25, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_CENTER))
	var ch_btn := UiKit.make_button("Réclamer" if ch_can else ("Terminé" if ch_max else "En cours"), "primary" if ch_can else "secondary", 224.0, 32, UiKit.TOUCH_MIN)
	ch_btn.accessibility_name = "Défi de rendement"
	ch_btn.disabled = not ch_can
	if on_claim_challenge.is_valid():
		ch_btn.pressed.connect(on_claim_challenge)
	ch_action.add_child(ch_btn)
	v.add_child(ch_card)
	if ch_max:
		v.add_child(UiKit.make_label("Tous les paliers de rendement sont terminés. Chapeau !", 27, C_GREEN, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	else:
		var ch_next: Dictionary = logic.challenge_info(state, ch_tier + 1)
		v.add_child(UiKit.make_label("Palier suivant : %s  •  %s" % [String(ch_next.title), String(ch_next.desc)], 27, C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))


static func _append_eternal_challenges_section(v: VBoxContainer, state: Dictionary, on_start: Callable, on_claim: Callable, on_abandon: Callable) -> void:
	var logic = Game.logic
	v.add_child(_section_title("DÉFIS ÉTERNELS À MODIFICATEURS", C_CORAL.lightened(0.15)))
	v.add_child(UiKit.make_label("Un seul défi actif à la fois. Chaque défi applique un modificateur pendant sa durée ; termine l'objectif puis réclame la récompense. Chaque rang augmente l'objectif et les gains. Hors-ligne, seul Serment de disette progresse (éclats gagnés).", 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
	if not logic.challenges_unlocked(state):
		_append_locked_card(v, "Défis éternels verrouillés", "Grave le sceau de l'Éveil de la Faille pour ouvrir les défis éternels à modificateurs.")
		return
	var active_id: String = logic.eternal_challenge_active_id(state)
	for def in GameData.ETERNAL_CHALLENGES:
		var id := String(def.id)
		var info: Dictionary = logic.eternal_challenge_info(state, id)
		var col := Color(String(info.color))
		var is_active := bool(info.active)
		var claimable := bool(info.claimable)
		var maxed := bool(info.maxed)
		var card := UiKit.make_panel(UiKit.card_hi_box(Color(col, 0.5), 22, 14) if claimable or is_active else UiKit.card_box(22, 14))
		var ccol := UiKit.make_col(8)
		card.add_child(ccol)
		var row := UiKit.make_row(14)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		ccol.add_child(row)
		var badge := UiKit.make_badge(String(info.icon), col if not maxed else C_GREEN, 60.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var body := UiKit.make_col(2)
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(body)
		var head := UiKit.make_row(8)
		body.add_child(head)
		var nl := UiKit.make_label(String(info.name), 31, C_TEXT if not maxed else C_GREEN, "bold")
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(nl)
		head.add_child(UiKit.make_pill("Rang %d" % (int(info.rank) + 1) if not maxed else "Rang max", col if not maxed else C_GREEN, 22))
		if is_active:
			head.add_child(UiKit.make_pill("Actif", C_TEAL, 22))
		body.add_child(UiKit.make_label(String(info.desc), 25, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		body.add_child(UiKit.make_label("Modificateur : " + String(info.modifier), 24, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		var rew := "+%s noyaux  •  +%s savoir  •  +%s cristal%s" % [GameData.format_number(int(info.cores)), GameData.format_number(int(info.research)), GameData.format_number(int(info.crystals)), "s" if int(info.crystals) > 1 else ""]
		body.add_child(UiKit.make_label(rew, 24, col.lightened(0.22), "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		if is_active:
			var prow := UiKit.make_row(10)
			ccol.add_child(prow)
			var bar := UiKit.make_bar(float(info.ratio), 1.0, col, 14.0)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			prow.add_child(bar)
			var prog := UiKit.make_label("%s / %s" % [GameData.format_number(int(info.value)), GameData.format_number(int(info.target))], 25, col.lightened(0.25), "num")
			prog.size_flags_horizontal = Control.SIZE_SHRINK_END
			prow.add_child(prog)
		var action := UiKit.make_col(4)
		action.custom_minimum_size.x = 224.0
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(action)
		if maxed:
			var mp := UiKit.make_pill("Rang max", C_GREEN, 24)
			mp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			action.add_child(mp)
		elif claimable:
			var cbtn := UiKit.make_button("Réclamer", "primary", 224.0, 30, UiKit.TOUCH_MIN)
			cbtn.accessibility_name = "Défi éternel " + String(info.name)
			cbtn.set_meta("focus_id", "eternal_claim_" + id)
			if on_claim.is_valid():
				cbtn.pressed.connect(on_claim)
			action.add_child(cbtn)
		elif is_active:
			var abtn := UiKit.make_button("Abandonner", "danger", 224.0, 28, UiKit.TOUCH_MIN)
			abtn.accessibility_name = "Abandonner le défi éternel " + String(info.name)
			abtn.set_meta("focus_id", "eternal_abandon_" + id)
			if on_abandon.is_valid():
				abtn.pressed.connect(on_abandon)
			action.add_child(abtn)
		else:
			var sbtn := UiKit.make_button("Lancer", "secondary" if active_id != "" else "primary", 224.0, 30, UiKit.TOUCH_MIN)
			sbtn.accessibility_name = "Lancer le défi éternel " + String(info.name)
			sbtn.set_meta("focus_id", "eternal_start_" + id)
			sbtn.disabled = active_id != ""
			if on_start.is_valid():
				sbtn.pressed.connect(on_start.bind(id))
			action.add_child(sbtn)
			if active_id != "":
				action.add_child(UiKit.make_label("Un défi à la fois", 22, C_MUTED, "semi", HORIZONTAL_ALIGNMENT_CENTER))
		v.add_child(card)


# ---------------------------------------------------------------------------
# CARTE DES SANCTUAIRES (contenu de modale)
# ---------------------------------------------------------------------------

static func make_biome_list(state: Dictionary, on_unlock: Callable, on_travel: Callable, on_unlock_depth: Callable = Callable(), on_travel_depth: Callable = Callable(), on_claim_mastery: Callable = Callable()) -> VBoxContainer:
	var logic = Game.logic
	var v := UiKit.make_col(16)
	for idx in GameData.BIOMES.size():
		var b: Dictionary = GameData.biome(idx)
		var raw_colors: Dictionary = b.colors
		var primary := Color(String(raw_colors.primary))
		var unlocked := bool(state.biomes_unlocked[idx])
		var cur_depth := int(state.get("current_depth", 0))
		var current := int(state.current_biome) == idx and cur_depth == 0
		var cost := int(b.unlock_cost)
		var req_seal := String(b.get("requires_seal", ""))
		var seal_ok: bool = req_seal == "" or logic.seal_level(state, req_seal) > 0
		var affordable := int(state.shards) >= cost and seal_ok
		var card := UiKit.make_panel(UiKit.card_hi_box(Color(primary, 0.6), 22, 16) if current else UiKit.card_box(22, 16))
		var row := UiKit.make_row(18)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row)
		var badge := UiKit.make_badge("crystal" if unlocked else "lock", primary if unlocked else Color(0.5, 0.57, 0.72), 82.0)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var info := UiKit.make_col(4)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info)
		var head := UiKit.make_row(10)
		info.add_child(head)
		var name_l := UiKit.make_label(String(b.name), 38, primary.lightened(0.25) if unlocked else C_TEXT, "bold")
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_l)
		if current:
			head.add_child(UiKit.make_pill("Actuel", C_TEAL, 26))
		elif unlocked:
			head.add_child(UiKit.make_pill("Débloqué", C_GREEN, 26))
		else:
			head.add_child(UiKit.make_pill("Verrouillé", Color(0.58, 0.65, 0.8), 26))
		info.add_child(UiKit.make_label(String(b.subtitle), 28, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		var stats_txt := "Dureté ×%s  •  Butin ×%s  •  %s" % [GameData.format_decimal(float(b.hp_mult), 1), GameData.format_decimal(float(b.reward_mult), 1), String(b.guardian_name)]
		info.add_child(UiKit.make_label(stats_txt, 28, primary.lightened(0.2) if unlocked else C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		var passive: Dictionary = logic.biome_passive(idx)
		if not passive.is_empty():
			info.add_child(UiKit.make_label("Passif · %s : %s" % [String(passive.name), String(passive.desc)], 26, C_GOLD_SOFT if unlocked else C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		if not seal_ok:
			info.add_child(UiKit.make_label("Sceau requis : %s" % String(GameData.seal(req_seal).get("name", req_seal)), 27, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
		var action := UiKit.make_col(6)
		action.custom_minimum_size.x = 228.0
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(action)
		if current:
			var cur_btn := UiKit.make_button("Ici", "secondary", 228.0, 30, UiKit.TOUCH_MIN)
			cur_btn.accessibility_name = String(b.name)
			cur_btn.disabled = true
			action.add_child(cur_btn)
		elif unlocked:
			var go_btn := UiKit.make_button("Voyager", "secondary", 228.0, 34, UiKit.TOUCH_MIN)
			go_btn.accessibility_name = String(b.name)
			go_btn.pressed.connect(on_travel.bind(idx))
			action.add_child(go_btn)
		else:
			if not seal_ok:
				var seal_pill := UiKit.make_pill("Sceau requis", C_GOLD, 26)
				seal_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				action.add_child(seal_pill)
			action.add_child(_cost_row("shard", GameData.format_number(cost), C_TEAL, affordable))
			var unlock_btn := UiKit.make_button(("Débloquer" if seal_ok else "Scellé"), "primary" if affordable else "secondary", 228.0, 34, UiKit.TOUCH_MIN)
			unlock_btn.accessibility_name = String(b.name)
			unlock_btn.disabled = not affordable
			unlock_btn.pressed.connect(on_unlock.bind(idx))
			action.add_child(unlock_btn)
		v.add_child(card)
		var minfo: Dictionary = logic.mastery_info(state, idx)
		if unlocked or int(minfo.points) > 0 or bool(minfo.claimable):
			var mcol := Color(String(minfo.color))
			var mcard := UiKit.make_panel(UiKit.box(Color(mcol, 0.10), 20, Color(mcol, 0.38), 2, 18, 10))
			var mrow := UiKit.make_row(14)
			mrow.alignment = BoxContainer.ALIGNMENT_CENTER
			mcard.add_child(mrow)
			var mbadge := UiKit.make_badge("star", mcol if not bool(minfo.maxed) else C_GREEN, 48.0)
			mbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mrow.add_child(mbadge)
			var mbody := UiKit.make_col(2)
			mbody.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mbody.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mrow.add_child(mbody)
			var mhead := UiKit.make_row(8)
			mbody.add_child(mhead)
			var mname := UiKit.make_label("Maîtrise · %s" % String(minfo.name), 28, C_TEXT, "bold")
			mname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mhead.add_child(mname)
			mhead.add_child(UiKit.make_pill("Palier %d / %d" % [int(minfo.tier), int(minfo.max_tier)], mcol if not bool(minfo.maxed) else C_GREEN, 22))
			var mdesc := "Maîtrise maximale : +%d %% éclats et Savoir dans ce sanctuaire." % int(GameData.BIOME_MASTERY_MAX_TIER * GameData.BIOME_MASTERY_BONUS_PER_TIER * 100.0) if bool(minfo.maxed) else "Prochain palier à %s pts  •  bonus actuel +%s %% éclats et Savoir dans ce sanctuaire." % [GameData.format_number(int(minfo.threshold)), str(int(round(float(minfo.bonus_pct))))]
			mbody.add_child(UiKit.make_label(mdesc, 24, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			var mprow := UiKit.make_row(10)
			mbody.add_child(mprow)
			var mbar := UiKit.make_bar(float(minfo.ratio), 1.0, mcol, 12.0)
			mbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mprow.add_child(mbar)
			var mprog := UiKit.make_label(("%s pts cumulés" % GameData.format_number(int(minfo.points))) if bool(minfo.maxed) else ("%s / %s pts" % [GameData.format_number(int(minfo.points)), GameData.format_number(int(minfo.threshold))]), 24, mcol.lightened(0.25), "num")
			mprog.size_flags_horizontal = Control.SIZE_SHRINK_END
			mprow.add_child(mprog)
			var mact := UiKit.make_col(4)
			mact.custom_minimum_size.x = 208.0
			mact.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mrow.add_child(mact)
			if bool(minfo.maxed):
				var mmax := UiKit.make_pill("Max", C_GREEN, 24)
				mmax.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				mact.add_child(mmax)
			else:
				mact.add_child(UiKit.make_label("+%d noyaux • +%d cristaux\n+%s savoir" % [int(minfo.cores), int(minfo.crystals), GameData.format_number(int(minfo.research))], 20, C_GOLD_SOFT, "semi", HORIZONTAL_ALIGNMENT_CENTER, true))
				var mbtn := UiKit.make_button("Réclamer", "primary" if bool(minfo.claimable) else "secondary", 208.0, 28, UiKit.TOUCH_MIN)
				mbtn.accessibility_name = "Maîtrise " + String(minfo.name)
				mbtn.set_meta("focus_id", "mastery_claim_%d" % idx)
				mbtn.disabled = not bool(minfo.claimable)
				if on_claim_mastery.is_valid():
					mbtn.pressed.connect(on_claim_mastery.bind(idx))
				mact.add_child(mbtn)
			v.add_child(mcard)
		if not unlocked:
			continue
		var wrap := MarginContainer.new()
		wrap.add_theme_constant_override("margin_left", 46)
		wrap.add_theme_constant_override("margin_top", -4)
		wrap.add_theme_constant_override("margin_bottom", 4)
		var depths := UiKit.make_col(8)
		wrap.add_child(depths)
		for d in GameData.depth_count(idx):
			var dep: Dictionary = GameData.depth_def(idx, d)
			var d_unlocked: bool = logic.depth_unlocked(state, idx, d)
			var here := int(state.current_biome) == idx and cur_depth == d and d_unlocked
			var dpanel := UiKit.make_panel(UiKit.box(Color(primary, 0.13), 20, Color(primary, 0.48), 2, 18, 10) if here else UiKit.box(Color(0.04, 0.07, 0.14, 0.82), 20, Color(primary, 0.2), 2, 18, 10))
			var drow := UiKit.make_row(14)
			drow.alignment = BoxContainer.ALIGNMENT_CENTER
			dpanel.add_child(drow)
			var dbadge := UiKit.make_badge("depth" if d_unlocked else "lock", primary if d_unlocked else Color(0.5, 0.57, 0.72), 56.0)
			dbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			drow.add_child(dbadge)
			var dinfo := UiKit.make_col(2)
			dinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dinfo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			drow.add_child(dinfo)
			var dhead := UiKit.make_row(8)
			dinfo.add_child(dhead)
			var dn := UiKit.make_label("Prof. %d · %s" % [d, String(dep.name)], 31, primary.lightened(0.22) if d_unlocked else C_TEXT, "bold")
			dn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dhead.add_child(dn)
			if here:
				dhead.add_child(UiKit.make_pill("Ici", C_TEAL, 24))
			dinfo.add_child(UiKit.make_label(String(dep.subtitle), 26, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
			var dstats := "Dureté ×%s  •  Butin ×%s  •  Armure %s %%  •  Rare %s %%" % [GameData.format_decimal(float(dep.hp_mult), 1), GameData.format_decimal(float(dep.reward_mult), 1), GameData.format_decimal(float(dep.armor) * 100.0, 0), GameData.format_decimal(float(dep.rare_chance) * 100.0, 0)]
			dinfo.add_child(UiKit.make_label(dstats, 26, primary.lightened(0.12) if d_unlocked else C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
			var daction := UiKit.make_col(4)
			daction.custom_minimum_size.x = 208.0
			daction.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			drow.add_child(daction)
			if d_unlocked:
				var db := UiKit.make_button("Ici" if here else "Explorer", "secondary", 208.0, 30, UiKit.TOUCH_MIN)
				db.accessibility_name = "Profondeur %s" % String(dep.name)
				db.disabled = here
				if on_travel_depth.is_valid():
					db.pressed.connect(on_travel_depth.bind(idx, d))
				daction.add_child(db)
			else:
				var dcost: int = logic.depth_unlock_cost(state, idx, d)
				var prev_ok: bool = d == 0 or logic.depth_unlocked(state, idx, d - 1)
				var d_aff := dcost >= 0 and int(state.shards) >= dcost and prev_ok
				if not prev_ok:
					daction.add_child(UiKit.make_label("Profondeur précédente requise", 24, C_MUTED, "semi", HORIZONTAL_ALIGNMENT_CENTER, true))
				else:
					daction.add_child(_cost_row("shard", GameData.format_number(maxi(0, dcost)), C_TEAL, d_aff))
				var dbtn := UiKit.make_button("Débloquer", "primary" if d_aff else "secondary", 208.0, 30, UiKit.TOUCH_MIN)
				dbtn.accessibility_name = "Profondeur %s" % String(dep.name)
				dbtn.disabled = not d_aff
				if on_unlock_depth.is_valid():
					dbtn.pressed.connect(on_unlock_depth.bind(idx, d))
				daction.add_child(dbtn)
			depths.add_child(dpanel)
		v.add_child(wrap)
	return v
