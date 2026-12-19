extends Node
## Capture des écrans du jeu pour inspection visuelle (à lancer avec une fenêtre, pas en headless).
## Le rendu passe par un SubViewport 1080×1920 : la taille des captures ne dépend pas de l'écran du poste.

const OUT_DIR := "user://block_miner_captures"
const CAPTURE_SIZE := Vector2i(1080, 1920)

var main
var viewport: SubViewport
var out_dir := ""


func _ready() -> void:
	call_deferred("_run")


func _snap(file_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := viewport.get_texture().get_image()
	var path := out_dir + "/" + file_name
	var err := img.save_png(path)
	print("CAPTURE %s -> %s (%dx%d) err=%d" % [file_name, path, img.get_width(), img.get_height(), err])


func _clear_toasts() -> void:
	if main == null or main.toast_layer == null:
		return
	for child in main.toast_layer.get_children():
		main.toast_layer.remove_child(child)
		child.queue_free()
	if main.has_method("_update_toast_backdrop"):
		main._update_toast_backdrop()


func _find_label(node: Node, needle: String, exact: bool = false) -> Label:
	if node is Label:
		var l := node as Label
		if (exact and l.text == needle) or (not exact and l.text.contains(needle)):
			return l
	for child in node.get_children():
		var found := _find_label(child, needle, exact)
		if found != null:
			return found
	return null


func _find_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer:
		return node as ScrollContainer
	for child in node.get_children():
		var found := _find_scroll(child)
		if found != null:
			return found
	return null


func _scroll_to_text(root: Node, needle: String, offset: float = 18.0, exact: bool = false) -> bool:
	await get_tree().process_frame
	await get_tree().process_frame
	var scroll := _find_scroll(root)
	var label := _find_label(root, needle, exact)
	if scroll == null or label == null:
		print("CAPTURE introuvable pour défilement : " + needle)
		return false
	var target := int(label.get_global_rect().position.y - scroll.get_global_rect().position.y + float(scroll.scroll_vertical) - offset)
	scroll.scroll_vertical = maxi(0, target)
	await get_tree().process_frame
	await get_tree().process_frame
	return true


func _scroll_to_bottom(root: Node) -> void:
	await get_tree().process_frame
	var scroll := _find_scroll(root)
	if scroll != null:
		scroll.scroll_vertical = 100000
		await get_tree().process_frame
		await get_tree().process_frame


func _make_state() -> Dictionary:
	var st: Dictionary = Game.logic.new_state(Game.now(), Game.today(), Game.yesterday())
	st.shards = 248500
	st.crystals = 44
	st.stardust = 12
	st.research = 1280
	st.cores = 24
	st.eternal_level = 3
	st.challenge_tier = 2
	st.current_biome = 0
	st.current_depth = 1
	st.biomes_unlocked = [true, true, true, true, true, false]
	st.depths_unlocked = [
		[true, true, true],
		[true, true, false],
		[true, false, false],
		[true, false, false],
		[true, false, false],
		[false, false, false],
	]
	st.upgrades = {"pickaxe": 12, "resonance": 5, "sentinel": 6, "fortune": 4}
	st.machines = {"drill": 3, "extractor": 2, "conveyor": 2, "refinery": 1, "drone": 2, "reactor": 2}
	st.empire_scale = 2.3
	st.techs = {
		"frappe": 5, "precision": 2, "cadence": 1, "fureur": 1,
		"triage": 3, "prospection": 1, "veines": 1, "profondeur": 1,
		"moteurs": 2, "lien": 1, "pompes": 1, "essaim": 1,
		"reseau": 2, "optimisation": 1, "surcharge": 1, "recyclage": 1,
	}
	st.seals = {
		"voie_destruction": 2, "voie_extraction": 1, "voie_automatisation": 1,
		"memoire_empire": 2, "cartographie": 1, "eveil_faille": 1,
	}
	st.relics = {"plume": 2, "graine": 1, "boussole": 1, "comete": 0, "oeil": 0, "primordial": 0}
	st.constellations = {"clarte": 2, "puissance": 1, "heritage": 0, "maree": 1, "etoile": 0, "ruee": 0, "assistance": 1}
	st.assisted_prestige = {"enabled": true, "threshold_pct": 150, "confirm": true}
	st.collection = {}
	for odef in GameData.ORES:
		var oid := String(odef.id)
		var b := int(odef.biome)
		var d := int(odef.depth)
		var rare := bool(odef.rare)
		if b == 0:
			st.collection[oid] = 1 if rare else 3
		elif b == 1 and d == 0:
			st.collection[oid] = 1 if rare else 2
		elif b == 2 and d == 0 and not rare:
			st.collection[oid] = 1
		elif b == 3 and d == 0 and oid == "ambre_0_0":
			st.collection[oid] = 1
		elif b == 4 and d == 0 and oid == "nova_0_0":
			st.collection[oid] = 1
	st.collection_completed = {"0:0": true, "0:1": true, "0:2": true, "b:0": true, "1:0": true}
	st.ore_stock = {}
	for odef2 in GameData.ORES:
		var oid2 := String(odef2.id)
		var cat2 := GameData.ore_category(odef2)
		var qty2 := 24
		if cat2 == "rare":
			qty2 = 10
		elif cat2 == "energetique":
			qty2 = 8
		elif cat2 == "industriel":
			qty2 = 6
		elif cat2 == "primordial":
			qty2 = 4
		elif cat2 == "exceptionnel":
			qty2 = 2
		st.ore_stock[oid2] = qty2
	st.ore_mined = st.ore_stock.duplicate()
	st.module_kits = 1
	st.machine_modes = {"drill": "perforation", "extractor": "rendement", "conveyor": "rapide", "refinery": "noyaux", "drone": "recherche", "reactor": "capacite"}
	st.machine_modules = {"drill": true}
	st.doctrine = "destructeur"
	st.next_doctrine = "destructeur"
	st.eternal_specs = {"origine": 1, "destruction": 1, "industrie": 0, "exploration": 0}
	st.expeditions = {"wins": 2, "active": {}}
	st.biome_mastery[0] = {"blocks": 64, "bosses": 2, "tier": 2}
	st.biome_mastery[1] = {"blocks": 32, "bosses": 0, "tier": 0}
	st.eternal_challenges = {"active": {"id": "chasse", "value": 6.0, "rank": 1}, "ranks": {"fureur": 2, "disette": 1, "chasse": 1}, "done": 3, "abandoned": 1}
	st.stats.mastery_tiers_claimed = 3
	st.stats.eternal_challenges_done = 4
	st.stats.expeditions_started = 2
	st.stats.expeditions_completed = 2
	st.stats.ores_refined = 3
	st.stats.specs_bought = 2
	st.stats.doctrines_chosen = 1
	st.stats.taps = 1234
	st.stats.blocks_broken = 87
	st.stats.bosses_defeated = 5
	st.stats.fevers_triggered = 9
	st.stats.crits = 64
	st.stats.total_shards_earned = 1240000
	st.stats.best_run_shards = 980000
	st.stats.prestiges = 1
	st.stats.stardust_earned = 7
	st.stats.rare_blocks = 3
	st.stats.machines_bought = 8
	st.stats.techs_bought = 12
	st.stats.legendary_bosses = 1
	st.stats.events_experienced = 5
	st.stats.relics_found = 4
	st.stats.ores_discovered = Game.logic.collection_count(st)
	st.run_shards_earned = 980000
	st.daily.taps = 150
	st.daily.blocks = 20
	st.daily.crits = 25
	st.daily.fevers = 1
	st.daily.bosses = 1
	st.daily.goldens = 1
	st.daily.rares = 1
	st.daily.veins = 1
	st.milestones_claimed = {"m_first_depth": true}
	st.onboarding_step = 5
	st.onboarding_skipped = false
	st.hint_forge_seen = true
	st.hint_relic_seen = true
	st.block = Game.logic._make_block(0, "normal", 1, 1)
	st.auto_timer = -100000.0
	st.drill_timer = -100000.0
	st.last_seen = Game.now()
	return st


func _onboarding_state(step: int) -> Dictionary:
	var st: Dictionary = Game.logic.new_state(Game.now(), Game.today(), Game.yesterday())
	st.stats.taps = 1 if step >= 1 else 0
	if step >= 2:
		st.upgrades.pickaxe = 1
		st.stats.upgrades_bought = 1
		st.shards = 320
	if step >= 3:
		st.upgrades.sentinel = 1
		st.stats.upgrades_bought = 2
		st.stats.taps = 8
		st.shards = 240
	if step >= 4:
		st.machines.drill = 1
		st.stats.machines_bought = 1
		st.stats.taps = 18
		st.shards = 1600
	st.block = Game.logic._make_block(0, "normal", 1, 0, false, st)
	st.block.hp = float(st.block.max_hp)
	st.auto_timer = -100000.0
	st.drill_timer = -100000.0
	st.last_seen = Game.now()
	return st


func _run() -> void:
	var env_dir := OS.get_environment("BM_CAPTURE_DIR")
	if env_dir != "":
		out_dir = env_dir
	else:
		out_dir = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.persist_enabled = false
	Game.pending_offline = {}
	Game.replace_state_for_debug(_make_state())

	viewport = SubViewport.new()
	viewport.size = CAPTURE_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	viewport.gui_disable_input = false
	add_child(viewport)

	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	viewport.add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	print("CAPTURE viewport=%s main=%s" % [str(viewport.size), str(main.size)])
	_clear_toasts()

	# 1. Mine et HUD.
	main.show_tab("mine")
	await get_tree().create_timer(0.35).timeout
	_clear_toasts()
	await _snap("01_mine_hud.png")
	# Point faible d'un gardien : fenêtre dorée forcée pour la capture.
	var weak_state := _make_state()
	weak_state.block = Game.logic._make_block(0, "boss", 1, 0)
	weak_state.block.hp = float(weak_state.block.max_hp)
	Game.replace_state_for_debug(weak_state)
	main.show_tab("mine")
	await get_tree().create_timer(0.35).timeout
	main.set_process(false)
	main.mine_view.current_time = 10.5
	main.mine_view._process(0.016)
	await get_tree().process_frame
	await get_tree().process_frame
	_clear_toasts()
	await _snap("01b_mine_point_faible.png")
	main.set_process(true)
	Game.replace_state_for_debug(_make_state())
	main.show_tab("mine")
	await get_tree().create_timer(0.3).timeout
	_clear_toasts()

	# 2. Forge.
	main.show_tab("forge")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("02_forge.png")
	# Toast sur un panneau : doit rester au-dessus de la barre d'onglets, sans masquer le titre.
	main._toast("Nouveau minerai : Agate solaire  •  +1 cristal +4 savoir", "teal", 3.0)
	await get_tree().create_timer(0.25).timeout
	await _snap("02b_forge_toast.png")
	_clear_toasts()

	# 3. Empire : installations puis technologies.
	main.show_tab("empire")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("03_empire_machines.png")
	await _scroll_to_text(main.panels_root, "Essaim de drones")
	_clear_toasts()
	await _snap("04_empire_machines_bas.png")

	main._on_switch_empire_subtab("techs")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("05_empire_techs.png")
	await _scroll_to_text(main.panels_root, "Réseau maillé")
	_clear_toasts()
	await _snap("06_empire_techs_energie.png")

	main._on_switch_empire_subtab("atelier")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("06b_empire_atelier.png")
	await _scroll_to_text(main.panels_root, "RECETTES DE RAFFINAGE")
	_clear_toasts()
	await _snap("06c_empire_atelier_recettes.png")

	Game.state.research = 2200
	Game.state.cores = 260
	main._on_switch_empire_subtab("eternity")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("05b_empire_eternite.png")
	await _scroll_to_text(main.panels_root, "SPÉCIALISATIONS ÉTERNELLES")
	_clear_toasts()
	await _snap("05c_empire_specialisations.png")
	Game.state.research = 1280
	Game.state.cores = 24

	# 4. Reliques : reliques puis collection.
	main.show_tab("relics")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("08_relics.png")
	await _scroll_to_text(main.panels_root, "Éclat Primordial")
	_clear_toasts()
	await _snap("09_relics_bas.png")

	main._on_switch_relics_subtab("collection")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("10_collection.png")
	await _scroll_to_text(main.panels_root, "AMBRE")
	_clear_toasts()
	await _snap("11_collection_ambre.png")
	await _scroll_to_text(main.panels_root, "FAILLE")
	_clear_toasts()
	await _snap("12_collection_faille.png")

	# 5. Étoiles : sous-onglets Renaissance, Constellations, Sceaux, Doctrines.
	main.show_tab("stars")
	await get_tree().create_timer(0.2).timeout
	main._on_switch_stars_subtab("renaissance")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("13_stars.png")
	main._on_switch_stars_subtab("constellations")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("13c_stars_constellations.png")
	main._on_switch_stars_subtab("seals")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("14_stars_sceaux.png")
	await _scroll_to_bottom(main.panels_root)
	_clear_toasts()
	await _snap("15_stars_sceaux_bas.png")
	var well_state := _make_state()
	for cdef in GameData.CONSTELLATIONS:
		well_state.constellations[String(cdef.id)] = int(cdef.max_level)
	for sdef in GameData.SEALS:
		well_state.seals[String(sdef.id)] = int(sdef.max_level)
	well_state.stardust_well_level = 3
	well_state.stardust = 24
	Game.replace_state_for_debug(well_state)
	main.show_tab("stars")
	await get_tree().create_timer(0.2).timeout
	main._on_switch_stars_subtab("seals")
	await get_tree().create_timer(0.2).timeout
	await _scroll_to_text(main.panels_root, "PUITS DE POUSSIÈRE STELLAIRE")
	_clear_toasts()
	await _snap("15b_stars_puits.png")
	Game.replace_state_for_debug(_make_state())
	main.show_tab("stars")
	await get_tree().create_timer(0.2).timeout
	main._on_switch_stars_subtab("doctrines")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("13b_stars_doctrines.png")
	# Renaissance assistée : confirmation au seuil atteint.
	var assist_state := _make_state()
	assist_state.run_shards_earned = Game.logic.assisted_prestige_target(assist_state)
	Game.replace_state_for_debug(assist_state)
	main.show_tab("mine")
	await get_tree().create_timer(0.35).timeout
	_clear_toasts()
	await _snap("15c_renaissance_assistee.png")
	main.close_modal()
	await get_tree().process_frame
	Game.replace_state_for_debug(_make_state())

	# 6. Défis : sous-onglets Aujourd'hui, Objectifs, Activités, Bilan.
	Game.state.run_shards_earned = 13000000
	main.show_tab("quests")
	await get_tree().create_timer(0.2).timeout
	main._on_switch_quests_subtab("today")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("16_quests.png")
	var exp_state := _make_state()
	exp_state.biomes_unlocked[5] = true
	exp_state.depths_unlocked[5] = [true, false, false]
	exp_state.expeditions = {"wins": 2, "active": {}}
	Game.replace_state_for_debug(exp_state)
	main.show_tab("quests")
	await get_tree().create_timer(0.25).timeout
	main._on_switch_quests_subtab("activities")
	await get_tree().create_timer(0.2).timeout
	await _scroll_to_text(main.panels_root, "EXPÉDITIONS DE LA FAILLE")
	_clear_toasts()
	await _snap("16c_quests_expeditions.png")
	main._on_expedition_open()
	await get_tree().create_timer(0.25).timeout
	_clear_toasts()
	await _snap("16d_expedition_modale.png")
	main._on_expedition_start(0)
	await get_tree().create_timer(0.2).timeout
	main._on_expedition_strike()
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("16e_expedition_salle.png")
	main._on_expedition_abandon()
	await get_tree().process_frame
	main.close_modal()
	await get_tree().process_frame
	var q_state := _make_state()
	q_state.run_shards_earned = 13000000
	Game.replace_state_for_debug(q_state)
	main.show_tab("quests")
	await get_tree().create_timer(0.2).timeout
	main._on_switch_quests_subtab("activities")
	await get_tree().create_timer(0.2).timeout
	await _scroll_to_text(main.panels_root, "DÉFIS DE RENDEMENT")
	_clear_toasts()
	await _snap("16b_quests_rendement.png")
	Game.replace_state_for_debug(_make_state())
	main.show_tab("quests")
	await get_tree().create_timer(0.25).timeout
	main._on_switch_quests_subtab("activities")
	await get_tree().create_timer(0.2).timeout
	await _scroll_to_text(main.panels_root, "DÉFIS ÉTERNELS À MODIFICATEURS")
	_clear_toasts()
	await _snap("16f_quests_defis_eternels.png")
	Game.replace_state_for_debug(q_state)
	main.show_tab("quests")
	await get_tree().create_timer(0.2).timeout
	main._on_switch_quests_subtab("objectives")
	await get_tree().create_timer(0.2).timeout
	Game.state.run_shards_earned = 980000
	await _scroll_to_text(main.panels_root, "CHRONIQUES DE L'EMPIRE")
	_clear_toasts()
	await _snap("17_quests_chroniques.png")
	await _scroll_to_text(main.panels_root, "EXPLOITS", 18.0, true)
	_clear_toasts()
	await _snap("18_quests_exploits.png")
	Game.replace_state_for_debug(_make_state())
	main.show_tab("quests")
	await get_tree().create_timer(0.2).timeout
	main._on_switch_quests_subtab("profile")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("16g_quests_bilan.png")

	# 7. Modale Sanctuaires & Profondeurs.
	main.show_tab("mine")
	await get_tree().process_frame
	main._open_modal("biomes")
	await get_tree().create_timer(0.25).timeout
	_clear_toasts()
	await _snap("19_biomes_haut.png")
	await _scroll_to_text(main.modal_layer, "Maîtrise · Aube", 132.0)
	_clear_toasts()
	await _snap("19b_biomes_maitrise.png")
	await _scroll_to_text(main.modal_layer, "Galeries de quartz")
	_clear_toasts()
	await _snap("20_biomes_profondeurs.png")
	await _scroll_to_text(main.modal_layer, "Faille Primordiale")
	_clear_toasts()
	await _snap("21_biomes_faille.png")
	main.close_modal()
	await get_tree().process_frame

	# 8. Faille débloquée : HUD long et modale.
	var faille_state := _make_state()
	faille_state.biomes_unlocked = [true, true, true, true, true, true]
	faille_state.depths_unlocked[5] = [true, false, false]
	faille_state.current_biome = 5
	faille_state.current_depth = 0
	faille_state.seals["eveil_faille"] = 1
	faille_state.block = Game.logic._make_block(5, "normal", 1, 0)
	faille_state.auto_timer = -100000.0
	faille_state.drill_timer = -100000.0
	Game.replace_state_for_debug(faille_state)
	main.show_tab("mine")
	await get_tree().create_timer(0.35).timeout
	_clear_toasts()
	await _snap("22_mine_faille.png")
	main._open_modal("biomes")
	await get_tree().create_timer(0.25).timeout
	await _scroll_to_text(main.modal_layer, "Faille Primordiale")
	_clear_toasts()
	await _snap("23_biomes_faille_debloquee.png")
	main.close_modal()
	await get_tree().process_frame

	# 9. Zones sûres simulées (encoche haute et barre de gestes basse).
	Game.replace_state_for_debug(_make_state())
	main.debug_set_safe_insets(0.0, 84.0, 0.0, 48.0)
	main.show_tab("mine")
	await get_tree().create_timer(0.35).timeout
	_clear_toasts()
	await _snap("24_safe_mine.png")
	main.show_tab("empire")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("25_safe_empire.png")
	main.show_tab("quests")
	await get_tree().create_timer(0.2).timeout
	main._on_switch_quests_subtab("today")
	await get_tree().create_timer(0.2).timeout
	_clear_toasts()
	await _snap("26_safe_quests.png")
	main._open_modal("biomes")
	await get_tree().create_timer(0.25).timeout
	_clear_toasts()
	await _snap("27_safe_biomes.png")
	main.close_modal()
	main.debug_set_safe_insets(0.0, 0.0, 0.0, 0.0)
	await get_tree().process_frame

	# 10. Onboarding progressif : les 5 étapes et le guide dans les Réglages.
	var onboarding_files := [
		"28_onboarding_1_frappe.png",
		"29_onboarding_2_premiere_amelioration.png",
		"30_onboarding_3_sentinelle.png",
		"31_onboarding_4_empire.png",
		"32_onboarding_5_renaissance.png",
	]
	for step in 5:
		Game.replace_state_for_debug(_onboarding_state(step))
		main.show_tab("mine")
		await get_tree().create_timer(0.25).timeout
		_clear_toasts()
		await _snap(String(onboarding_files[step]))
	Game.replace_state_for_debug(_onboarding_state(2))
	main.show_tab("mine")
	await get_tree().create_timer(0.2).timeout
	main._open_modal("settings")
	await get_tree().create_timer(0.25).timeout
	_clear_toasts()
	await _snap("33_guide_reglages.png")
	main.close_modal()
	await get_tree().process_frame

	print("CAPTURES TERMINÉES")
	get_tree().quit(0)
