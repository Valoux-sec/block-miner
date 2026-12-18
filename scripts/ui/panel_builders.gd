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
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	var vs := scroll.get_v_scroll_bar()
	vs.custom_minimum_size.x = 12.0
	var margin := UiKit.make_margin(4, 24, 18, 48)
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


# ---------------------------------------------------------------------------
# FORGE
# ---------------------------------------------------------------------------

static func build_forge(state: Dictionary, on_buy: Callable) -> Control:
	var logic = Game.logic
	var parts: Array = _scroll_root("FORGE CÉLESTE", "Forge", "Renforce ton pic, ta cadence et ta chance. Chaque éclat dépensé te rapproche du prochain sanctuaire.")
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
	var a_col_box := UiKit.make_col(8)
	a_card.add_child(a_col_box)
	var a_head := UiKit.make_row(12)
	a_col_box.add_child(a_head)
	var a_title := UiKit.make_label("PALIER D'AURORE %d / %d" % [a_tier, VisualTiers.MAX_TIER], 28, a_col.lightened(0.22), "bold")
	a_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_head.add_child(a_title)
	a_head.add_child(UiKit.make_pill(String(summary.name), a_col, 26))
	a_col_box.add_child(UiKit.make_label("Améliore les quatre forces pour faire évoluer le décor et les effets.", 28, C_MUTED, "semi", HORIZONTAL_ALIGNMENT_LEFT, true))
	a_col_box.add_child(_tier_pips(a_tier, a_col, 14.0))
	var next_t := int(summary.next_threshold)
	if next_t > 0:
		a_col_box.add_child(UiKit.make_bar(float(int(summary.total) - int(summary.start)), float(maxi(1, next_t - int(summary.start))), a_col, 14.0))
		a_col_box.add_child(UiKit.make_label("Niveaux cumulés : %d / %d" % [int(summary.total), next_t], 26, C_MUTED, "semi"))
	else:
		a_col_box.add_child(UiKit.make_bar(1.0, 1.0, a_col, 14.0))
		a_col_box.add_child(UiKit.make_label("Palier maximal atteint : %d niveaux" % int(summary.total), 26, C_MUTED, "semi"))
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
		info.add_child(UiKit.make_label(String(def.desc), 30, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		info.add_child(UiKit.make_label(_upgrade_preview(state, id), 30, col.lightened(0.24), "semi", HORIZONTAL_ALIGNMENT_LEFT, true))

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

	v.add_child(_tip_card("info", "Enchaîne les coups pour monter ton combo. La jauge de Ruée déclenche ×3 éclats pendant 8 s : garde le rythme ! Chaque palier de Résonance amplifie les effets du combo.", C_TEAL))
	return scroll


static func _upgrade_preview(state: Dictionary, id: String) -> String:
	var logic = Game.logic
	var lvl: int = logic.upgrade_level(state, id)
	match id:
		"pickaxe":
			var now: float = logic.pickaxe_damage(state)
			var base_now := 10.0 + 3.0 * float(lvl)
			var mult := now / base_now
			var nxt := now + 3.0 * mult
			return "Dégâts : %s → %s" % [GameData.format_number(int(round(now))), GameData.format_number(int(round(nxt)))]
		"resonance":
			var max_now: int = logic.combo_max(state)
			var max_next: int = GameData.COMBO_BASE_MAX + GameData.COMBO_LEVEL_MAX * (lvl + 1)
			var win_now: float = logic.combo_window(state)
			var win_next: float = GameData.COMBO_BASE_WINDOW + GameData.COMBO_LEVEL_WINDOW * float(lvl + 1)
			return "Combo max : %d → %d  •  Fenêtre : %s s → %s s" % [max_now, max_next, GameData.format_decimal(win_now, 2), GameData.format_decimal(win_next, 2)]
		"sentinel":
			if lvl == 0:
				return "Débloque les frappes automatiques et le butin hors-ligne."
			var dmg_now: float = logic.sentinel_damage(state)
			var dmg_next := 5.0 + 2.4 * float(lvl + 1)
			var speed := 1.0 + logic.relic_bonus(state, "boussole") + 0.10 * float(logic.constellation_level(state, "maree"))
			var int_now: float = logic.sentinel_interval(state)
			var int_next: float = maxf(0.55, 2.2 - 0.05 * float(lvl + 1)) / speed
			return "Dégâts auto : %s → %s\nCadence : %s s → %s s" % [
				GameData.format_decimal(dmg_now, 1), GameData.format_decimal(dmg_next, 1),
				GameData.format_decimal(int_now, 2), GameData.format_decimal(int_next, 2)
			]
		"fortune":
			var now_pct := 12 * lvl
			var next_pct := 12 * (lvl + 1)
			var gold_now: float = logic.golden_chance(state) * 100.0
			var gold_next: float = minf(35.0, 12.0 + 0.4 * float(lvl + 1))
			return "+%d %% → +%d %% d'éclats\nFilon doré : %s %% → %s %%" % [now_pct, next_pct, GameData.format_decimal(gold_now, 1), GameData.format_decimal(gold_next, 1)]
	return ""


# ---------------------------------------------------------------------------
# RELIQUES
# ---------------------------------------------------------------------------

static func build_relics(state: Dictionary, on_refine: Callable) -> Control:
	var logic = Game.logic
	var parts: Array = _scroll_root("TRÉSORS DES GARDIENS", "Reliques", "Chaque gardien veille sur une relique. Affine-les avec des cristaux pour renforcer tous tes gains.", C_VIOLET)
	var scroll: ScrollContainer = parts[0]
	var v: VBoxContainer = parts[1]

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
	sinfo.add_child(UiKit.make_label("Collection", 36, C_TEXT, "bold"))
	sinfo.add_child(UiKit.make_bar(float(owned), float(GameData.RELICS.size()), C_GOLD, 16.0))
	sinfo.add_child(UiKit.make_label("%d / %d reliques découvertes" % [owned, GameData.RELICS.size()], 28, C_MUTED, "semi"))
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

	v.add_child(_section_title("COLLECTION"))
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
		info.add_child(UiKit.make_label(String(def.desc), 29, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
		if is_owned:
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

	v.add_child(_tip_card("crown", "Les gardiens apparaissent tous les 10 filons. Le premier gardien de chaque sanctuaire offre toujours sa relique ; ensuite, retente ta chance !", C_VIOLET))
	return scroll


# ---------------------------------------------------------------------------
# CONSTELLATION / RENAISSANCE
# ---------------------------------------------------------------------------

static func build_stars(state: Dictionary, on_constellation: Callable, on_prestige: Callable) -> Control:
	var logic = Game.logic
	var parts: Array = _scroll_root("BOUCLE ÉTERNELLE", "Constellation", "Renaissance : repars du Sanctuaire de l'Aube avec des bénédictions qui rendent chaque ère plus rapide.", C_GOLD)
	var scroll: ScrollContainer = parts[0]
	var v: VBoxContainer = parts[1]

	var run := int(state.run_shards_earned)
	var threshold := int(GameData.PRESTIGE_THRESHOLD)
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
	hinfo.add_child(UiKit.make_label("Réinitialise éclats, améliorations et sanctuaires. Tu gardes cristaux, reliques, exploits et poussière stellaire.", 29, C_MUTED, "medium", HORIZONTAL_ALIGNMENT_LEFT, true))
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

	var dust_row := UiKit.make_row(12)
	dust_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var dust_pill := UiKit.make_pill("Poussière stellaire : %s" % GameData.format_number(int(state.stardust)), C_GOLD, 30)
	dust_row.add_child(dust_pill)
	v.add_child(dust_row)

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

	v.add_child(_section_title("BILAN DE L'ÈRE"))
	var stats := UiKit.make_row(14)
	stats.add_child(_mini_stat("Renaissances", str(int(state.stats.prestiges)), C_GOLD))
	stats.add_child(_mini_stat("Meilleure ère", GameData.format_number(int(state.stats.best_run_shards)), C_TEAL))
	stats.add_child(_mini_stat("Poussière totale", GameData.format_number(int(state.stats.stardust_earned)), C_VIOLET))
	v.add_child(stats)
	return scroll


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


static func build_quests(state: Dictionary, on_claim_quest: Callable, on_claim_blessing: Callable, on_claim_achievement: Callable, today: String, yesterday: String) -> Control:
	var logic = Game.logic
	var parts: Array = _scroll_root("DÉFIS DE L'AUBE", "Défis", "Des objectifs quotidiens, un rituel et des exploits pour transformer chaque session en récompense.", C_TEAL)
	var scroll: ScrollContainer = parts[0]
	var v: VBoxContainer = parts[1]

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

	# Exploits.
	v.add_child(_section_title("EXPLOITS"))
	for def in GameData.ACHIEVEMENTS:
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
		var ac := int(def.crystals)
		var reward_l := UiKit.make_label("+%d cristal%s" % [ac, "s" if ac > 1 else ""], 28, C_VIOLET.lightened(0.22), "semi", HORIZONTAL_ALIGNMENT_CENTER)
		aaction.add_child(reward_l)
		var abtn := UiKit.make_button("Réclamer" if can_claim else ("Obtenu" if claimed else "À venir"), "primary" if can_claim else "secondary", 194.0, 30, UiKit.TOUCH_MIN)
		abtn.accessibility_name = String(def.name)
		abtn.disabled = not can_claim
		abtn.pressed.connect(on_claim_achievement.bind(id))
		aaction.add_child(abtn)
		v.add_child(acard)
	return scroll


# ---------------------------------------------------------------------------
# CARTE DES SANCTUAIRES (contenu de modale)
# ---------------------------------------------------------------------------

static func make_biome_list(state: Dictionary, on_unlock: Callable, on_travel: Callable) -> VBoxContainer:
	var logic = Game.logic
	var v := UiKit.make_col(16)
	for idx in GameData.BIOMES.size():
		var b: Dictionary = GameData.biome(idx)
		var raw_colors: Dictionary = b.colors
		var primary := Color(String(raw_colors.primary))
		var secondary := Color(String(raw_colors.secondary))
		var unlocked := bool(state.biomes_unlocked[idx])
		var current := int(state.current_biome) == idx
		var cost := int(b.unlock_cost)
		var affordable := int(state.shards) >= cost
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
			action.add_child(_cost_row("shard", GameData.format_number(cost), C_TEAL, affordable))
			var unlock_btn := UiKit.make_button("Débloquer", "primary" if affordable else "secondary", 228.0, 34, UiKit.TOUCH_MIN)
			unlock_btn.accessibility_name = String(b.name)
			unlock_btn.disabled = not affordable
			unlock_btn.pressed.connect(on_unlock.bind(idx))
			action.add_child(unlock_btn)
		v.add_child(card)
	return v
