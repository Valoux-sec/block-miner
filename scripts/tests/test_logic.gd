extends SceneTree
## Tests déterministes des règles du jeu.
## Exécution : godot --headless --path . --script res://scripts/tests/test_logic.gd

const LogicScript = preload("res://scripts/game_logic.gd")
const DataScript = preload("res://scripts/game_data.gd")
const GameScript = preload("res://scripts/game.gd")

const TODAY := "2026-12-17"
const YESTERDAY := "2026-12-16"

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var logic
var rng: RandomNumberGenerator


func _check(cond: bool, name: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_failures.append(name)
		print("  FAIL: " + name)


func _near(a: float, b: float, eps: float = 0.0001) -> bool:
	return absf(a - b) <= eps


func _fresh(now: float = 1000.0) -> Dictionary:
	return logic.new_state(now, TODAY, YESTERDAY)


func _max_constellations(s: Dictionary) -> void:
	for def in GameData.CONSTELLATIONS:
		s.constellations[String(def.id)] = int(def.max_level)


func _max_seals(s: Dictionary) -> void:
	for def in GameData.SEALS:
		s.seals[String(def.id)] = int(def.max_level)


func _initialize() -> void:
	logic = LogicScript.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 123456789

	_test_initial_state()
	_test_onboarding()
	_test_taps_and_break()
	_test_combo()
	_test_fever()
	_test_boss_and_relic()
	_test_golden()
	_test_shop_and_sentinel()
	_test_offline()
	_test_biomes()
	_test_prestige()
	_test_relics_and_constellations()
	_test_daily_quests()
	_test_blessing()
	_test_achievements()
	_test_badges_and_hints()
	_test_sanitize()
	_test_save_rotation()
	_test_formatting()
	_test_depths_and_codex()
	_test_boss_mechanics()
	_test_empire_techs_seals()
	_test_prestige_persistence()
	_test_events()
	_test_milestones_and_achievements()
	_test_offline_empire()
	_test_migration_v2()
	_test_eternity_endgame()
	_test_stardust_well()
	_test_assisted_prestige()
	_test_v3_doctrines_atelier()
	_test_v3_machines_modes()
	_test_v3_biomes_weak_points()
	_test_v3_expeditions()
	_test_v3_eternal_specs()
	_test_v3_offline_coherence()
	_test_active_continuous_production()
	_test_v3_migration()
	_test_biome_mastery()
	_test_eternal_challenges()
	_test_economy_caps()
	_test_contracts()
	_test_subtabs()
	_test_balance_progression()

	print("\nRÉSULTAT LOGIQUE: %d réussis, %d échoués" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			push_error("Test échoué : " + f)
		quit(1)
	else:
		quit(0)


func _test_subtabs() -> void:
	print("• Navigation : sous-onglets et destinations")
	var s := _fresh(0.0)
	_check(logic.subtab_default("empire") == "machines" and logic.subtab_default("relics") == "relics" and logic.subtab_default("stars") == "renaissance" and logic.subtab_default("quests") == "today" and logic.subtab_default("forge") == "" and logic.subtab_default("inconnu") == "", "sous-onglets : défauts uniques par onglet")
	var relics_opts: Array = logic.subtab_options(s, "relics")
	var stars_opts: Array = logic.subtab_options(s, "stars")
	_check(relics_opts.size() == 2 and String(relics_opts[0][0]) == "relics" and String(relics_opts[1][1]) == "Codex" and stars_opts.size() == 4 and String(stars_opts[3][0]) == "seals", "sous-onglets : ordre et libellés Reliques/Étoiles")
	_check(not logic.has_subtab(s, "empire", "atelier") and not logic.has_subtab(s, "empire", "eternity") and not logic.has_subtab(s, "quests", "activities"), "sous-onglets : Atelier, Éternité et Activités masqués au départ")
	_check(logic.resolve_subtab(s, "empire", "eternity") == "machines" and logic.resolve_subtab(s, "quests", "inconnu") == "today" and logic.resolve_subtab(s, "forge", "x") == "" and not logic.has_subtab(s, "forge", "x"), "sous-onglets : validation unique et repli sur le défaut")
	s["biomes_unlocked"][5] = true
	_check(not logic.has_subtab(s, "quests", "activities"), "sous-onglets : Activités masquées sans l'Éveil de la Faille")
	s.seals["eveil_faille"] = 1
	_check(logic.has_subtab(s, "empire", "eternity") and logic.has_subtab(s, "quests", "activities") and logic.resolve_subtab(s, "quests", "activities") == "activities", "sous-onglets : Éternité et Activités révélés par l'Éveil de la Faille")
	s["eternal_level"] = 2
	s.seals.erase("eveil_faille")
	_check(not logic.has_subtab(s, "empire", "eternity"), "sous-onglets : Éternité masquée sans sceau, même avec un niveau de Forge")


func _test_initial_state() -> void:
	print("• État initial")
	var s := _fresh()
	_check(s.shards == 0 and s.crystals == 0 and s.stardust == 0, "monnaies à zéro")
	_check(s.block.kind == "normal" and int(s.block.biome) == 0, "premier filon normal")
	_check(_near(float(s.block.hp), 30.0) and _near(float(s.block.max_hp), 30.0), "PV du premier filon = 30")
	_check(_near(float(s.block.reward), 12.0), "butin du premier filon = 12")
	_check(s.biomes_unlocked.size() == 6 and s.biomes_unlocked[0] and not s.biomes_unlocked[1] and not s.biomes_unlocked[5], "un seul biome au départ (6 sanctuaires définis)")
	_check(s.quests.ids.size() == 3 and s.quests.date == TODAY, "trois quêtes du jour")
	_check(s.quests.ids[0] == "taps", "la quête de coups est toujours présente")
	_check(_near(logic.pickaxe_damage(s), 10.0), "dégâts de base = 10")
	_check(_near(logic.crit_chance(s), 0.08), "critique de base = 8 %")
	_check(logic.sentinel_dps(s) == 0.0 and logic.offline_sps(s) == 0.0, "pas de gain auto sans Sentinelle")


func _test_onboarding() -> void:
	print("• Onboarding progressif")
	var s := _fresh(0.0)
	_check(not s.has("tutorial_seen") and int(s.onboarding_step) == 0 and not bool(s.onboarding_skipped), "onboarding : état initial propre, sans ancien champ tutorial_seen")
	_check(logic.onboarding_total() == 5 and logic.onboarding_active(s) and not logic.onboarding_completed(s) and String(logic.onboarding_step_def(s).get("id", "")) == "first_tap", "onboarding : 5 étapes, actif au départ sur la première frappe")
	var ids: Array = []
	var icons: Array = []
	var tabs: Array = []
	var meta_ok := true
	for def in DataScript.ONBOARDING_STEPS:
		ids.append(String(def.id))
		icons.append(String(def.icon))
		tabs.append(String(def.tab))
		if String(def.title).is_empty() or String(def.desc).length() > 70 or String(def.cta).is_empty() or String(def.cta_a11y).is_empty() or Color(String(def.color)).a <= 0.0:
			meta_ok = false
	_check(meta_ok and ids == ["first_tap", "first_upgrade", "sentinel", "empire", "renaissance"], "onboarding : métadonnées complètes et ordre des étapes")
	_check(icons == ["tap", "hammer", "sentinel", "factory", "star"] and tabs == ["mine", "forge", "forge", "empire", "stars"], "onboarding : icônes et onglets cibles cohérents")
	_check(not logic.onboarding_sync(s) and int(s.onboarding_step) == 0, "onboarding : aucune progression sans action")
	logic.tap(s, 1000.0, rng)
	_check(logic.onboarding_sync(s) and int(s.onboarding_step) == 1 and String(logic.onboarding_step_def(s).get("id", "")) == "first_upgrade", "onboarding : première frappe validée → première amélioration")
	_check(not logic.onboarding_sync(s), "onboarding : synchronisation idempotente")
	s.shards = 1000000
	_check(logic.buy_upgrade(s, "pickaxe") and logic.onboarding_sync(s) and int(s.onboarding_step) == 2, "onboarding : première amélioration validée → Sentinelle")
	_check(logic.buy_upgrade(s, "sentinel") and logic.onboarding_sync(s) and int(s.onboarding_step) == 3, "onboarding : Sentinelle recrutée → Empire")
	_check(logic.buy_machine(s, "drill") and logic.onboarding_sync(s) and int(s.onboarding_step) == 4, "onboarding : installation construite → Renaissance")
	s.run_shards_earned = logic.prestige_threshold(s)
	logic.prestige(s)
	_check(logic.onboarding_sync(s) and int(s.onboarding_step) == 5 and logic.onboarding_completed(s) and not logic.onboarding_active(s) and logic.onboarding_step_def(s).is_empty(), "onboarding : Renaissance validée en dernier, même après remise à zéro des améliorations")
	_check(not logic.onboarding_sync(s), "onboarding : terminé reste stable")
	var sk := _fresh(0.0)
	logic.tap(sk, 1000.0, rng)
	logic.onboarding_sync(sk)
	_check(logic.onboarding_skip(sk) and logic.onboarding_skipped(sk) and not logic.onboarding_active(sk) and not logic.onboarding_skip(sk), "onboarding : Passer masque le guide")
	_check(logic.onboarding_resume(sk) and not logic.onboarding_skipped(sk) and logic.onboarding_active(sk) and int(sk.onboarding_step) == 1 and not logic.onboarding_resume(sk), "onboarding : Reprendre restaure le guide à l'étape atteinte")
	logic.onboarding_skip(sk)
	sk.stats.prestiges = 1
	logic.onboarding_sync(sk)
	_check(int(sk.onboarding_step) == 5 and logic.onboarding_completed(sk) and not logic.onboarding_resume(sk), "onboarding : progression masquée jusqu'à Renaissance, Reprendre refusé une fois terminé")
	# Migration des anciennes sauvegardes.
	var legacy_raw: Dictionary = JSON.parse_string(JSON.stringify(_fresh(0.0)))
	legacy_raw.erase("onboarding_step")
	legacy_raw.erase("onboarding_skipped")
	legacy_raw["tutorial_seen"] = true
	var legacy: Dictionary = logic.sanitize_state(legacy_raw)
	_check(int(legacy.onboarding_step) == 5 and not bool(legacy.onboarding_skipped) and not legacy.has("tutorial_seen") and not logic.onboarding_active(legacy), "migration : ancien tutoriel vu → guide terminé, ancien champ retiré")
	var legacy2_raw: Dictionary = JSON.parse_string(JSON.stringify(_fresh(0.0)))
	legacy2_raw.erase("onboarding_step")
	legacy2_raw.erase("onboarding_skipped")
	legacy2_raw["tutorial_seen"] = false
	legacy2_raw["stats"]["taps"] = 5
	legacy2_raw["upgrades"]["pickaxe"] = 1
	legacy2_raw["stats"].erase("upgrades_bought")
	var legacy2: Dictionary = logic.sanitize_state(legacy2_raw)
	_check(int(legacy2.onboarding_step) == 2 and logic.onboarding_active(legacy2), "migration : ancien tutoriel non vu → étape déduite de la progression réelle")
	var partial_raw: Dictionary = JSON.parse_string(JSON.stringify(_fresh(0.0)))
	partial_raw["onboarding_step"] = 0
	partial_raw["onboarding_skipped"] = true
	partial_raw["stats"]["taps"] = 5
	partial_raw["stats"]["upgrades_bought"] = 2
	partial_raw["upgrades"]["pickaxe"] = 1
	partial_raw["upgrades"]["sentinel"] = 1
	partial_raw["machines"]["drill"] = 1
	var partial: Dictionary = logic.sanitize_state(partial_raw)
	_check(int(partial.onboarding_step) == 4 and bool(partial.onboarding_skipped), "migration : étape sauvegardée en retard recalée sur la progression, guide masqué conservé")
	var explicit_raw: Dictionary = JSON.parse_string(JSON.stringify(_fresh(0.0)))
	explicit_raw["onboarding_step"] = 4
	var explicit: Dictionary = logic.sanitize_state(explicit_raw)
	_check(int(explicit.onboarding_step) == 4 and logic.onboarding_active(explicit), "onboarding : étape sauvegardée respectée")
	var hostile: Dictionary = logic.sanitize_state({"version": 3, "onboarding_step": {"bad": 1}, "onboarding_skipped": "oui"})
	_check(int(hostile.onboarding_step) == 0 and bool(hostile.onboarding_skipped), "onboarding : sauvegarde hostile réparée sans exception")
	var capped: Dictionary = logic.sanitize_state({"version": 3, "onboarding_step": 99, "onboarding_skipped": false})
	_check(int(capped.onboarding_step) == 5 and logic.onboarding_completed(capped), "onboarding : étape bornée à 5")


func _test_taps_and_break() -> void:
	print("• Coups, combo et fracture")
	var s := _fresh()
	var t := 1000.0
	# Premier coup : au moins 1 éclat, jamais plus que les PV.
	var ev: Dictionary = logic.tap(s, t, rng)
	_check(ev.shards_gained >= 1 and ev.shards_gained == int(s.shards), "le coup rapporte des éclats")
	_check(ev.damage >= 10.0 and ev.damage <= 25.0, "dégâts entre 10 et 25")
	_check(int(s.stats.taps) == 1 and int(s.daily.taps) == 1, "compteurs de coups")
	_check(int(s.combo) == 1, "combo démarre à 1")
	# Enchaînement jusqu'à la fracture.
	var broke := false
	var guard := 0
	while not broke and guard < 10:
		t += 0.25
		var e: Dictionary = logic.tap(s, t, rng)
		broke = e.broke
		guard += 1
	_check(broke, "le filon se brise après quelques coups")
	_check(int(s.stats.blocks_broken) == 1, "un filon brisé compté")
	_check(int(s.daily.blocks) == 1, "statistique quotidienne de blocs")
	_check(s.block.hp > 0.0 and s.block.kind != "", "un nouveau filon apparaît")
	_check(int(s.shards) == int(s.stats.total_shards_earned), "éclats = total gagné")
	_check(int(s.run_shards_earned) == int(s.shards), "éclats de l'ère = éclats gagnés")
	_check(int(s.stats.best_run_shards) == int(s.run_shards_earned), "record de l'ère suivi")
	# Le combo retombe après la fenêtre.
	t += 5.0
	var ev2: Dictionary = logic.tap(s, t, rng)
	_check(int(s.combo) == 1 and ev2.combo == 1, "le combo se réinitialise après la fenêtre")
	_check(_near(logic.combo_multiplier(s, t), 1.0 + logic.combo_step(s)), "multiplicateur du premier coup")


func _test_combo() -> void:
	print("• Multiplicateur de combo")
	var s := _fresh()
	s.block.hp = 1.0e12
	s.block.max_hp = 1.0e12
	var t := 1000.0
	for i in 5:
		logic.tap(s, t + float(i) * 0.2, rng)
	_check(int(s.combo) == 5, "combo monte à 5")
	var step: float = logic.combo_step(s)
	_check(_near(logic.combo_multiplier(s, 1000.8), 1.0 + 5.0 * step), "multiplicateur = 1 + 5 × pas")
	var ev_hi: Dictionary = logic.tap(s, 1001.0, rng)
	# Compare avec le même coup sans combo (fenêtre expirée).
	var s2 := _fresh()
	s2.block.hp = 1.0e12
	s2.block.max_hp = 1.0e12
	var ev_lo: Dictionary = logic.tap(s2, 5000.0, rng)
	_check(ev_hi.hit_shards >= ev_lo.hit_shards, "un combo plus haut ne rapporte pas moins")
	# Limite du combo.
	s.combo = 500
	_check(int(s.combo) > logic.combo_max(s), "le combo stocké peut dépasser la limite")
	_check(_near(logic.combo_multiplier(s, 1001.0), 1.0 + float(logic.combo_max(s)) * step), "le multiplicateur est plafonné")
	# Bonus de Résonance.
	s.upgrades.resonance = 10
	_check(_near(logic.combo_step(s), DataScript.COMBO_BASE_STEP + DataScript.COMBO_LEVEL_STEP * 10.0), "Résonance augmente le pas")
	_check(logic.combo_max(s) == DataScript.COMBO_BASE_MAX + DataScript.COMBO_LEVEL_MAX * 10, "Résonance augmente le combo max")
	_check(_near(logic.combo_window(s), DataScript.COMBO_BASE_WINDOW + DataScript.COMBO_LEVEL_WINDOW * 10.0), "Résonance augmente la fenêtre")
	# Événements de combo pour les effets visuels (montée, maximum, retour).
	var sc := _fresh()
	sc.block.hp = 1.0e12
	sc.block.max_hp = 1.0e12
	var tc := 3000.0
	var e1: Dictionary = logic.tap(sc, tc, rng)
	_check(e1.combo == 1 and not e1.combo_raised and not e1.combo_maxed and int(e1.combo_max) == logic.combo_max(sc), "premier coup : combo sans montée")
	var e2: Dictionary = logic.tap(sc, tc + 0.2, rng)
	_check(e2.combo == 2 and e2.combo_prev == 1 and e2.combo_raised and not e2.combo_maxed, "deuxième coup : montée de combo signalée")
	var cmax: int = logic.combo_max(sc)
	var e_reach := e2
	for i in (cmax - 2):
		e_reach = logic.tap(sc, tc + 0.4 + float(i) * 0.05, rng)
	_check(int(sc.combo) == cmax and e_reach.combo == cmax and e_reach.combo_raised and e_reach.combo_maxed and int(e_reach.combo_prev) == cmax - 1, "maximum atteint : montée et plafond signalés")
	var e_hold: Dictionary = logic.tap(sc, tc + 0.4 + float(cmax - 2) * 0.05, rng)
	_check(int(sc.combo) == cmax and e_hold.combo == cmax and not e_hold.combo_raised and e_hold.combo_maxed, "maximum maintenu : pas de nouvelle montée")
	var e_late: Dictionary = logic.tap(sc, tc + 500.0, rng)
	_check(e_late.combo == 1 and not e_late.combo_raised and not e_late.combo_maxed and e_late.combo_prev == cmax, "combo expiré : retour à 1 sans montée")


func _test_fever() -> void:
	print("• Ruée d'Aurore")
	var s := _fresh()
	s.block.hp = 1.0e12
	s.block.max_hp = 1.0e12
	var t := 2000.0
	var started := false
	var start_time := 0.0
	for i in 30:
		var ev: Dictionary = logic.tap(s, t, rng)
		if ev.fever_started and not started:
			started = true
			start_time = t
		t += 0.1
	_check(started, "la jauge déclenche une Ruée")
	_check(int(s.stats.fevers_triggered) >= 1 and int(s.daily.fevers) >= 1, "Ruée comptée dans les statistiques")
	_check(logic.is_fever(s, start_time + 0.5), "Ruée active juste après le déclenchement")
	_check(_near(logic.fever_duration(s), DataScript.FEVER_DURATION), "durée de base de la Ruée")
	_check(_near(logic.fever_multiplier(s), DataScript.FEVER_MULT), "multiplicateur de base de la Ruée")
	# Pendant la Ruée, la jauge ne remonte pas.
	var s2 := _fresh()
	s2.block.hp = 1.0e12
	s2.block.max_hp = 1.0e12
	s2.fever_end = 2500.0
	s2.fever_meter = 10.0
	logic.tap(s2, 2400.0, rng)
	_check(_near(float(s2.fever_meter), 10.0), "la jauge ne monte pas pendant la Ruée")
	# Sans Ruée, le coup de base est plus faible qu'avec Ruée (même état par ailleurs).
	var a := _fresh()
	a.block.hp = 1.0e12
	a.block.max_hp = 1.0e12
	var b := _fresh()
	b.block.hp = 1.0e12
	b.block.max_hp = 1.0e12
	b.fever_end = 9010.0
	var ea: Dictionary = logic.tap(a, 9000.0, rng)
	var eb: Dictionary = logic.tap(b, 9000.0, rng)
	_check(eb.hit_shards >= ea.hit_shards * 2, "la Ruée multiplie les gains")
	b.fever_end = 9050.0
	b.fever_meter = 55.0
	var now := 9060.0
	_check(not logic.is_fever(b, now), "la Ruée expire")
	# Cœur de la Ruée.
	b.constellations.ruee = 3
	_check(_near(logic.fever_duration(b), 14.0), "Cœur de la Ruée allonge la durée")
	_check(_near(logic.fever_multiplier(b), 3.75), "Cœur de la Ruée renforce le multiplicateur")


func _test_boss_and_relic() -> void:
	print("• Gardiens et reliques")
	var s := _fresh()
	# Forcer neuf filons brisés dans le biome de départ.
	s.per_biome[0].blocks_since_boss = DataScript.BOSS_EVERY - 1
	s.block.hp = 1.0
	var ev: Dictionary = logic.tap(s, 3000.0, rng)
	_check(ev.broke, "le filon se brise")
	_check(s.block.kind == "boss", "un gardien apparaît après 10 filons")
	_check(ev.boss_spawned, "événement d'apparition du gardien")
	_check(_near(float(s.block.max_hp), 30.0 * DataScript.BOSS_HP_MULT), "PV du gardien ×8")
	_check(_near(float(s.block.reward), 12.0 * DataScript.BOSS_REWARD_MULT), "butin du gardien ×10")
	_check(s.block.name == "Gardien de l'Aube", "nom du gardien")
	# Vaincre le gardien.
	var crystals_before := int(s.crystals)
	s.block.hp = 0.5
	var boss_ev: Dictionary = logic.tap(s, 3001.0, rng)
	_check(boss_ev.broke, "le gardien est vaincu")
	_check(int(s.stats.bosses_defeated) == 1 and int(s.daily.bosses) == 1, "gardien compté")
	_check(logic.relic_level(s, "plume") == 1, "la première relique du biome est garantie")
	_check(boss_ev.relic_drop == "plume" and boss_ev.relic_new, "événement de relique")
	_check(int(s.crystals) >= crystals_before + 2, "le gardien donne des cristaux")
	_check(int(s.per_biome[0].blocks_since_boss) == 0, "compteur de gardien remis à zéro")
	_check(s.block.kind != "boss", "pas deux gardiens de suite")
	_check(int(s.stats.relics_found) == 1, "relique trouvée comptée")
	# Deuxième gardien : pas de nouvelle relique, mais doublon possible.
	s.block = {
		"biome": 0, "kind": "boss", "name": "Gardien de l'Aube", "hp": 0.5, "max_hp": 210.0,
		"reward": 144.0, "cycle": 99
	}
	s.per_biome[0].bosses = 1
	s.per_biome[0].blocks_since_boss = 0
	var c2 := int(s.crystals)
	var e2: Dictionary = logic.tap(s, 3002.0, rng)
	_check(e2.broke and e2.relic_drop == "", "la relique n'est pas donnée une deuxième fois")
	_check(logic.relic_level(s, "plume") == 1, "niveau de relique inchangé")
	_check(int(s.crystals) >= c2 + 2, "cristaux de gardien crédités")
	_check((not e2.duplicate_relic) or e2.duplicate_crystals == 3, "doublon converti en 3 cristaux")


func _test_golden() -> void:
	print("• Filons dorés")
	var s := _fresh()
	s.block = {
		"biome": 0, "kind": "golden", "name": "Filon doré", "hp": 0.5, "max_hp": 45.0,
		"reward": 48.0, "cycle": 5
	}
	var ev: Dictionary = logic.tap(s, 4000.0, rng)
	_check(ev.broke and ev.kind == "golden", "filon doré brisé")
	_check(int(s.crystals) >= 1, "un filon doré donne au moins un cristal")
	_check(int(s.stats.goldens) == 1 and int(s.daily.goldens) == 1, "filons dorés comptés")
	# Chance de base et bonus Fortune.
	var p := _fresh()
	_check(_near(logic.golden_chance(p), DataScript.GOLDEN_BASE_CHANCE), "chance dorée de base")
	p.upgrades.fortune = 20
	_check(_near(logic.golden_chance(p), 0.12 + 0.004 * 20.0), "Fortune augmente la chance dorée")
	p.upgrades.fortune = 200
	_check(_near(logic.golden_chance(p), 0.35), "chance dorée plafonnée à 35 %")


func _test_shop_and_sentinel() -> void:
	print("• Forge et Sentinelle")
	var s := _fresh()
	var cost: int = logic.get_upgrade_cost(s, "pickaxe")
	_check(cost == 25, "premier coût du pic = 25")
	s.shards = cost - 1
	_check(not logic.buy_upgrade(s, "pickaxe"), "achat refusé si éclats insuffisants")
	_check(int(s.shards) == cost - 1 and logic.upgrade_level(s, "pickaxe") == 0, "aucune dépense en cas de refus")
	s.shards = cost
	_check(logic.buy_upgrade(s, "pickaxe"), "achat accepté avec assez d'éclats")
	_check(int(s.shards) == 0 and logic.upgrade_level(s, "pickaxe") == 1, "éclats déduits et niveau augmenté")
	_check(_near(logic.pickaxe_damage(s), 13.0), "dégâts du pic après un niveau")
	_check(logic.get_upgrade_cost(s, "pickaxe") == int(ceil(25.0 * 1.16)), "coût suivant augmenté")
	_check(not logic.buy_upgrade(s, "inconnu"), "amélioration inconnue refusée")

	# Sentinelle.
	s = _fresh()
	s.shards = 180
	_check(logic.buy_upgrade(s, "sentinel"), "Sentinelle recrutée")
	_check(logic.sentinel_active(s), "Sentinelle active")
	_check(_near(logic.sentinel_interval(s), 2.15), "intervalle de la Sentinelle au niveau 1")
	_check(_near(logic.sentinel_damage(s), 7.4), "dégâts de la Sentinelle au niveau 1")
	_check(logic.offline_sps(s) > 0.0, "gain hors-ligne possible avec Sentinelle")
	s.block.hp = 5.0
	s.combo = 7
	s.last_hit_time = 5000.0
	var auto_events: Array = logic.tick_auto(s, 5000.5, rng, 2.3)
	_check(auto_events.size() == 1, "une frappe automatique après un intervalle")
	_check(auto_events[0].source == "sentinel", "événement de Sentinelle")
	_check(int(s.combo) == 7, "la Sentinelle ne modifie pas le combo")
	_check(auto_events[0].broke and int(s.stats.blocks_broken) == 1, "la Sentinelle peut briser un filon")
	_check(float(s.auto_timer) < logic.sentinel_interval(s), "minuterie automatique consommée")
	# Sans Sentinelle, aucune frappe.
	var s2 := _fresh()
	s2.auto_timer = 5.0
	_check(logic.tick_auto(s2, 5000.0, rng, 3.0).is_empty(), "aucune frappe sans Sentinelle")
	_check(_near(float(s2.auto_timer), 0.0), "minuterie inactive remise à zéro")
	# La Sentinelle remplit la jauge de Ruée et compte dans les statistiques.
	var s3 := _fresh()
	s3.upgrades.sentinel = 1
	s3.block.hp = 1.0e12
	s3.block.max_hp = 1.0e12
	s3.fever_meter = 98.0
	var evs: Array = logic.tick_auto(s3, 6000.0, rng, 2.2)
	_check(evs.size() == 1 and evs[0].fever_started, "la Sentinelle peut déclencher une Ruée")
	_check(int(s3.stats.fevers_triggered) == 1, "Ruée automatique comptée")


func _test_offline() -> void:
	print("• Gains hors-ligne")
	var s := _fresh(1000.0)
	_check(logic.apply_offline(s, 5000.0).shards == 0, "aucun gain hors-ligne sans Sentinelle")
	_check(_near(float(s.last_seen), 5000.0), "dernière visite mise à jour")
	s.upgrades.sentinel = 5
	s.last_seen = 1000.0
	var rate: float = logic.offline_sps(s)
	var off: Dictionary = logic.apply_offline(s, 4600.0)
	_check(off.seconds == 3600, "une heure hors-ligne comptée")
	_check(off.shards == int(floor(rate * 3600.0)) and off.shards > 0, "gain hors-ligne = taux × durée")
	_check(int(s.shards) == off.shards, "éclats hors-ligne crédités")
	# Plafond de 8 h.
	s.last_seen = 0.0
	var off2: Dictionary = logic.apply_offline(s, 20.0 * 3600.0)
	_check(off2.seconds == DataScript.OFFLINE_CAP_SECONDS, "plafond de 8 h appliqué")
	# Moins d'une minute : rien.
	s.last_seen = 30000.0
	_check(logic.apply_offline(s, 30030.0).shards == 0, "moins d'une minute : aucun butin")
	# Relique Boussole : bonus hors-ligne.
	var a := _fresh()
	a.upgrades.sentinel = 4
	var r1: float = logic.offline_sps(a)
	a.relics["boussole"] = 1
	_check(logic.offline_sps(a) > r1, "la Boussole augmente le gain hors-ligne")
	a.constellations.maree = 2
	_check(logic.offline_sps(a) > r1, "Marée cosmique augmente le gain hors-ligne")


func _test_biomes() -> void:
	print("• Sanctuaires")
	var s := _fresh()
	_check(not logic.unlock_biome(s, 1), "pas assez d'éclats pour Jade")
	_check(not s.biomes_unlocked[1], "Jade reste verrouillé")
	s.shards = 5000
	_check(logic.unlock_biome(s, 1), "Jade débloqué avec 5 000 éclats")
	_check(int(s.shards) == 0 and s.biomes_unlocked[1] and int(s.current_biome) == 1, "déblocage et voyage automatique")
	_check(int(s.block.biome) == 1 and _near(float(s.block.max_hp), 75.0) and _near(float(s.block.reward), 42.0), "statistiques du biome Jade")
	_check(logic.travel_biome(s, 0) and int(s.current_biome) == 0 and int(s.block.biome) == 0, "retour au Sanctuaire de l'Aube")
	_check(not logic.travel_biome(s, 2), "voyage refusé vers un biome verrouillé")
	_check(not logic.unlock_biome(s, 0), "premier biome non déblocable")
	s.shards = 120000
	_check(logic.unlock_biome(s, 2), "Saphir débloqué")
	_check(logic.biomes_owned(s) == 3, "trois biomes possédés")
	# Combos remis à zéro au voyage.
	s.combo = 20
	s.last_hit_time = 5000.0
	logic.travel_biome(s, 0)
	_check(int(s.combo) == 0 and _near(float(s.last_hit_time), -1000.0), "le voyage réinitialise le combo")


func _test_prestige() -> void:
	print("• Renaissance")
	var s := _fresh()
	s.run_shards_earned = DataScript.PRESTIGE_THRESHOLD - 1
	_check(not logic.can_prestige(s) and logic.prestige(s) == 0, "Renaissance bloquée sous le seuil")
	s.run_shards_earned = DataScript.PRESTIGE_THRESHOLD
	_check(logic.can_prestige(s), "Renaissance disponible au seuil")
	_check(logic.prestige_reward(s) == 3, "récompense de base = 3 poussières")
	s.crystals = 42
	s.relics["plume"] = 2
	s.constellations.clarte = 1
	s.upgrades.pickaxe = 50
	s.upgrades.sentinel = 30
	s.upgrades.fortune = 12
	s.biomes_unlocked = [true, true, true, false, false]
	s.current_biome = 2
	s.shards = 999
	var reward: int = logic.prestige(s)
	_check(reward == 3 and int(s.stardust) == 3, "poussière stellaire créditée")
	_check(int(s.shards) == 0 and int(s.run_shards_earned) == 0, "éclats et ère remis à zéro")
	_check(int(s.crystals) == 42 and logic.relic_level(s, "plume") == 2, "cristaux et reliques conservés")
	_check(int(s.constellations.clarte) == 1, "constellations conservées")
	_check(s.biomes_unlocked == [true, false, false, false, false, false] and int(s.current_biome) == 0, "biomes remis à zéro")
	_check(logic.upgrade_level(s, "pickaxe") == 0 and logic.upgrade_level(s, "sentinel") == 0, "améliorations remises à zéro")
	_check(int(s.stats.prestiges) == 1 and int(s.stats.best_run_shards) >= DataScript.PRESTIGE_THRESHOLD, "statistiques de Renaissance")
	_check(logic.prestige_threshold(s) == DataScript.PRESTIGE_THRESHOLD * 2, "seuil de Renaissance doublé après la première Renaissance")
	_check(s.block.hp > 0.0 and s.block.kind != "boss" and int(s.block.biome) == 0, "nouveau filon de départ")
	_check(_near(float(s.fever_end), 0.0) and int(s.combo) == 0, "Ruée et combo réinitialisés")
	# Héritage.
	s.constellations.heritage = 2
	s.run_shards_earned = logic.prestige_threshold(s) * 5
	var r2: int = logic.prestige(s)
	_check(r2 == int(floor(3.0 * pow(5.0, 0.55))), "récompense croissante")
	_check(logic.prestige_threshold(s) == DataScript.PRESTIGE_THRESHOLD * 4, "seuil de Renaissance quadruplé après la deuxième Renaissance")
	_check(logic.upgrade_level(s, "pickaxe") == 6 and logic.upgrade_level(s, "sentinel") == 2, "Héritage offre des niveaux de départ")
	_check(int(s.stardust) == 3 + r2, "poussière cumulée")
	# Plafonds anti-débordement (hautes Renaissances et machines de très haut niveau).
	var hi := _fresh(0.0)
	hi.stats.prestiges = 100
	var th: int = logic.prestige_threshold(hi)
	_check(th > 0 and th <= int(GameData.MAX_ECONOMY_VALUE), "seuil de Renaissance plafonné sans débordement")
	hi.run_shards_earned = th
	_check(logic.prestige_reward(hi) == 3 and logic.can_prestige(hi), "Renaissance encore jouable au seuil plafonné")
	var mh := _fresh(0.0)
	mh.empire_scale = 2352.0
	mh.machines["refinery"] = 73
	var mc: int = logic.machine_cost(mh, "refinery")
	_check(mc > 0 and mc <= int(GameData.MAX_ECONOMY_VALUE), "coût de machine plafonné au niveau 73 en Faille")
	mh.machines["refinery"] = 9999
	var mc2: int = logic.machine_cost(mh, "refinery")
	_check(mc2 == int(GameData.MAX_ECONOMY_VALUE), "coût de machine plafonné au niveau extrême")


func _test_relics_and_constellations() -> void:
	print("• Reliques et constellations")
	var s := _fresh()
	_check(logic.relic_refine_cost(s, "plume") == -1, "relique verrouillée non affinable")
	_check(not logic.refine_relic(s, "plume"), "affinage refusé sans relique")
	s.relics["plume"] = 1
	_check(_near(GameData.relic_bonus_fraction("plume", 1), 0.06), "bonus de base de la Plume = 6 %")
	s.crystals = 7
	_check(not logic.refine_relic(s, "plume"), "affinage refusé avec 7 cristaux")
	_check(int(s.crystals) == 7 and logic.relic_level(s, "plume") == 1, "aucun débit en cas de refus")
	s.crystals = 8
	_check(logic.relic_refine_cost(s, "plume") == 8, "coût d'affinage niveau 1 = 8")
	_check(logic.refine_relic(s, "plume"), "affinage réussi")
	_check(logic.relic_level(s, "plume") == 2 and int(s.crystals) == 0, "niveau 2 et cristaux déduits")
	_check(_near(GameData.relic_bonus_fraction("plume", 2), 0.09), "bonus niveau 2 = 9 %")
	_check(logic.relic_refine_cost(s, "plume") == 16, "coût suivant = 16")
	s.relics["plume"] = 5
	s.crystals = 999
	_check(logic.relic_refine_cost(s, "plume") == -1 and not logic.refine_relic(s, "plume"), "niveau maximum bloqué")
	_check(_near(GameData.relic_bonus_fraction("plume", 5), 0.18), "bonus maximum = 18 %")
	# Autres bonus.
	s.relics["graine"] = 1
	s.relics["comete"] = 1
	s.relics["oeil"] = 1
	_check(_near(logic.pickaxe_damage(s), 10.0 * 1.08), "Graine augmente les dégâts")
	_check(_near(logic.crit_chance(s), 0.12), "Comète augmente le critique")
	_check(_near(logic.crystal_multiplier(s), 1.10), "Œil augmente les cristaux")
	_check(_near(logic.shards_multiplier(s), 1.18), "Plume augmente les éclats")
	_check(logic.relics_owned(s) == 4, "comptage des reliques")
	# Plafond du critique.
	s.relics["comete"] = 5
	s.constellations.etoile = 5
	_check(logic.crit_chance(s) <= DataScript.MAX_CRIT_CHANCE, "critique plafonné")
	# Constellation.
	var c := _fresh()
	var cost: int = logic.constellation_cost(c, "clarte")
	_check(cost == 1, "premier coût de Clarté = 1")
	c.stardust = 0
	_check(not logic.buy_constellation(c, "clarte"), "constellation refusée sans poussière")
	c.stardust = 1
	_check(logic.buy_constellation(c, "clarte") and int(c.constellations.clarte) == 1 and int(c.stardust) == 0, "Clarté achetée")
	_check(_near(logic.shards_multiplier(c), 1.15), "Clarté +15 %")
	_check(logic.constellation_cost(c, "clarte") == 2, "coût suivant de Clarté = 2")
	c.constellations.clarte = 8
	c.stardust = 999
	_check(logic.constellation_cost(c, "clarte") == -1 and not logic.buy_constellation(c, "clarte"), "niveau maximum de constellation")


func _test_daily_quests() -> void:
	print("• Quêtes quotidiennes")
	var s := _fresh()
	var ids1: Array = s.quests.ids.duplicate()
	var s_again := _fresh()
	_check(ids1 == s_again.quests.ids, "les quêtes du jour sont déterministes")
	logic.ensure_daily(s, TODAY, YESTERDAY)
	_check(s.quests.ids == ids1, "réappeler ensure_daily ne change rien le même jour")
	# Progression de la quête de coups (toujours en position 0).
	_check(logic.quest_progress(s, 0) == 0 and not logic.is_quest_claimable(s, 0), "quête non terminée au départ")
	s.daily.taps = 149
	_check(not logic.is_quest_claimable(s, 0), "149 coups : pas encore bon")
	s.daily.taps = 9999
	_check(logic.quest_progress(s, 0) == 150 and logic.is_quest_claimable(s, 0), "progression plafonnée à 150")
	var crystals_before := int(s.crystals)
	var shards_before := int(s.shards)
	var expected_crystals := 2
	var expected_shards: int = logic.quest_shard_reward(s)
	var res: Dictionary = logic.claim_quest(s, 0)
	_check(res.ok, "récompense de quête réclamée")
	_check(int(s.crystals) == crystals_before + expected_crystals, "cristaux de quête crédités")
	_check(int(s.shards) == shards_before + expected_shards, "éclats de quête crédités")
	_check(int(s.stats.quests_claimed) == 1, "quête réclamée comptée")
	_check(not logic.claim_quest(s, 0).ok and not logic.is_quest_claimable(s, 0), "pas de double réclamation")
	# Lendemain : nouvelle journée, quêtes réinitialisées.
	logic.ensure_daily(s, "2026-12-18", TODAY)
	_check(s.quests.date == "2026-12-18" and s.daily.date == "2026-12-18", "nouvelle date appliquée")
	_check(int(s.daily.taps) == 0 and int(s.daily.blocks) == 0, "statistiques quotidiennes remises à zéro")
	_check(s.quests.claimed == [false, false, false] and s.quests.ids.size() == 3, "quêtes réinitialisées")
	_check(logic.quest_shard_reward(s) >= 300, "récompense en éclats positive")
	# Badge global.
	var b := _fresh()
	b.daily.taps = 150
	_check(logic.has_any_claim(b, TODAY, YESTERDAY), "badge de récompense disponible")


func _test_blessing() -> void:
	print("• Rituel du jour")
	var s := _fresh()
	var p: Dictionary = logic.blessing_preview(s, TODAY, YESTERDAY)
	_check(p.claimable and int(p.streak) == 1 and int(p.cycle_day) == 1, "premier rituel : jour 1")
	_check(int(p.shards) == 150 and int(p.crystals) == 1, "récompense du jour 1")
	var res: Dictionary = logic.claim_blessing(s, TODAY, YESTERDAY)
	_check(res.ok and int(s.crystals) == 1 and int(s.shards) == 150, "rituel réclamé")
	_check(not logic.blessing_preview(s, TODAY, YESTERDAY).claimable, "rituel déjà réclamé aujourd'hui")
	_check(not logic.claim_blessing(s, TODAY, YESTERDAY).ok, "double réclamation refusée")
	_check(int(s.blessing.streak) == 1 and s.blessing.last_date == TODAY, "série et date enregistrées")
	# Affichage après réclamation : on montre le jour courant.
	var shown: Dictionary = logic.blessing_preview(s, TODAY, YESTERDAY)
	_check(int(shown.cycle_day) == 1 and int(shown.streak) == 1, "aperçu après réclamation = jour courant")
	# Lendemain : série +1.
	s.blessing.last_date = YESTERDAY
	var p2: Dictionary = logic.blessing_preview(s, TODAY, YESTERDAY)
	_check(p2.claimable and int(p2.streak) == 2 and int(p2.cycle_day) == 2, "lendemain : série 2")
	var r2: Dictionary = logic.claim_blessing(s, TODAY, YESTERDAY)
	_check(r2.ok and int(s.blessing.streak) == 2, "série mise à jour")
	# Série interrompue.
	s.blessing.last_date = "2026-12-10"
	s.blessing.streak = 5
	var p3: Dictionary = logic.blessing_preview(s, TODAY, YESTERDAY)
	_check(p3.claimable and int(p3.streak) == 3 and int(p3.cycle_day) == 3, "série interrompue : décroissance douce (5 → 3)")
	# Cycle de 7 jours.
	s.blessing.last_date = YESTERDAY
	s.blessing.streak = 7
	var p4: Dictionary = logic.blessing_preview(s, TODAY, YESTERDAY)
	_check(int(p4.cycle_day) == 1, "après 7 jours, le cycle recommence")
	# Mise à l'échelle avec le biome.
	s.current_biome = 1
	s.biomes_unlocked[1] = true
	s.blessing.last_date = ""
	var p5: Dictionary = logic.blessing_preview(s, TODAY, YESTERDAY)
	_check(int(p5.shards) > 150, "la récompense du rituel profite du biome")


func _test_achievements() -> void:
	print("• Exploits")
	var s := _fresh()
	var first := GameData.achievement("first_break")
	_check(not logic.is_achievement_claimable(s, first), "exploit non disponible au départ")
	s.stats.blocks_broken = 5
	_check(logic.achievement_progress(s, first) == 1, "progression d'exploit plafonnée")
	_check(logic.is_achievement_claimable(s, first), "exploit prêt à réclamer")
	_check(logic.claim_achievement(s, "first_break"), "exploit réclamé")
	_check(int(s.crystals) == 1, "cristaux d'exploit crédités")
	_check(not logic.claim_achievement(s, "first_break"), "pas de double réclamation d'exploit")
	s.relics["plume"] = 1
	s.relics["graine"] = 1
	s.relics["boussole"] = 1
	var col := GameData.achievement("relics_3")
	_check(logic.achievement_value(s, col) == 3 and logic.is_achievement_claimable(s, col), "exploit de collection basé sur les reliques")
	s.biomes_unlocked = [true, true, true, true, false, false]
	var exp := GameData.achievement("biomes_4")
	_check(logic.is_achievement_claimable(s, exp), "exploit de biomes basé sur les sanctuaires débloqués")


func _test_badges_and_hints() -> void:
	print("• Pastilles et indices")
	var s := _fresh()
	_check(not s.hint_forge_seen and not s.hint_relic_seen, "indices non vus au départ")
	_check(not logic.can_buy_any_upgrade(s), "Forge sans pastille au départ")
	_check(not logic.can_refine_any_relic(s), "Reliques sans pastille sans relique")
	_check(not logic.can_unlock_any_biome(s), "Sanctuaire sans pastille au départ")
	s.shards = 25
	_check(logic.can_buy_any_upgrade(s), "Forge : pastille quand le pic est achetable")
	s.shards = 24
	_check(not logic.can_buy_any_upgrade(s), "Forge : pas de pastille à un éclat près")
	s.shards = int(GameData.biome(1).unlock_cost)
	_check(logic.can_unlock_any_biome(s), "Sanctuaire : pastille quand un biome est achetable")
	s.biomes_unlocked[1] = true
	s.shards = int(GameData.biome(2).unlock_cost) - 1
	_check(not logic.can_unlock_any_biome(s), "Sanctuaire : biome déjà débloqué ignoré")
	s.shards = int(GameData.biome(2).unlock_cost)
	_check(logic.can_unlock_any_biome(s), "Sanctuaire : biome suivant achetable")
	s.relics["plume"] = 1
	s.crystals = 7
	_check(not logic.can_refine_any_relic(s), "Reliques : pas de pastille à un cristal près")
	s.crystals = 8
	_check(logic.can_refine_any_relic(s), "Reliques : pastille quand l'affinage est possible")
	s.relics["plume"] = GameData.RELIC_MAX_LEVEL
	_check(not logic.can_refine_any_relic(s), "Reliques : pas de pastille au niveau maximum")
	# Indices uniques.
	var h := _fresh()
	_check(logic.take_hints(h).is_empty(), "aucun indice au départ")
	h.stats.blocks_broken = 1
	var due: Array = logic.take_hints(h)
	_check(due == ["forge"] and bool(h.hint_forge_seen), "indice Forge après le premier filon")
	_check(logic.take_hints(h).is_empty(), "indice Forge montré une seule fois")
	h.relics["plume"] = 1
	due = logic.take_hints(h)
	_check(due == ["relic"] and bool(h.hint_relic_seen), "indice Reliques après la première relique")
	_check(logic.take_hints(h).is_empty(), "indice Reliques montré une seule fois")
	# Ancienne sauvegarde : pas de rappel des indices déjà dépassés.
	var old: Dictionary = logic.new_state(1000.0, TODAY, YESTERDAY)
	old.erase("hint_forge_seen")
	old.erase("hint_relic_seen")
	old.stats.blocks_broken = 12
	old.relics["plume"] = 1
	var old_s: Dictionary = logic.sanitize_state(old)
	_check(bool(old_s.hint_forge_seen) and bool(old_s.hint_relic_seen), "ancienne sauvegarde : indices dépassés marqués vus")
	var old2: Dictionary = logic.new_state(1000.0, TODAY, YESTERDAY)
	old2.erase("hint_forge_seen")
	old2.erase("hint_relic_seen")
	var old2_s: Dictionary = logic.sanitize_state(old2)
	_check(not bool(old2_s.hint_forge_seen) and not bool(old2_s.hint_relic_seen), "partie neuve : indices conservés")
	# Valeurs invalides et aller-retour JSON.
	var weird: Dictionary = logic.new_state(1000.0, TODAY, YESTERDAY)
	weird.hint_forge_seen = "oui"
	weird.hint_relic_seen = 1
	var weird_parsed = JSON.parse_string(JSON.stringify(weird))
	var weird_s: Dictionary = logic.sanitize_state(weird_parsed)
	_check(bool(weird_s.hint_forge_seen) and bool(weird_s.hint_relic_seen), "drapeaux d'indices relus après JSON")
	var nulls: Dictionary = logic.new_state(1000.0, TODAY, YESTERDAY)
	nulls.hint_forge_seen = null
	nulls.hint_relic_seen = []
	nulls.stats.blocks_broken = 3
	nulls.relics["plume"] = 1
	var nulls_s: Dictionary = logic.sanitize_state(nulls)
	_check(bool(nulls_s.hint_forge_seen) and bool(nulls_s.hint_relic_seen), "drapeaux d'indices invalides remplacés par la progression")


func _test_sanitize() -> void:
	print("• Nettoyage des sauvegardes")
	var broken := {
		"shards": -50, "crystals": -3, "stardust": "beaucoup", "current_biome": 99,
		"upgrades": {"pickaxe": -4, "sentinel": "x"},
		"relics": {"plume": 99, "inconnue": 3},
		"constellations": {"clarte": 50},
		"block": {"biome": 99, "kind": "boss", "hp": 1.0, "max_hp": 10.0},
		"quests": {"date": "x", "ids": ["bad"], "claimed": [true]},
		"daily": {"date": "2026-12-17", "taps": -10, "blocks": 3.9},
		"achievements_claimed": {"first_break": true, "fake": true},
		"settings": {"sfx": false, "music": "non"},
		"inconnu": {"x": 1}
	}
	var s: Dictionary = logic.sanitize_state(broken)
	_check(int(s.shards) == 0 and int(s.crystals) == 0 and int(s.stardust) == 0, "monnaies négatives ou invalides corrigées")
	_check(int(s.current_biome) == 0 and int(s.block.biome) == 0, "biome invalide corrigé")
	_check(_near(float(s.block.hp), 30.0) and s.block.kind == "normal", "bloc invalide recréé")
	_check(logic.upgrade_level(s, "pickaxe") == 0 and logic.upgrade_level(s, "sentinel") == 0, "améliorations invalides corrigées")
	_check(logic.relic_level(s, "plume") == 5 and not s.relics.has("inconnue"), "reliques bornées et nettoyées")
	_check(int(s.constellations.clarte) == 8, "constellation bornée au maximum")
	_check(int(s.daily.taps) == 0 and int(s.daily.blocks) == 3, "statistiques quotidiennes bornées")
	_check(s.achievements_claimed.has("first_break") and not s.achievements_claimed.has("fake"), "exploits nettoyés")
	_check(s.settings.sfx == false and s.settings.music == false and s.settings.vibrations == true, "réglages nettoyés")
	_check(not s.has("inconnu"), "champ inconnu supprimé")
	_check(s.quests.ids.is_empty(), "quêtes invalides supprimées")
	# Les quêtes sont régénérées par ensure_daily.
	logic.ensure_daily(s, TODAY, YESTERDAY)
	_check(s.quests.ids.size() == 3 and s.quests.date == TODAY, "quêtes régénérées après nettoyage")
	# Sauvegarde JSON : les nombres reviennent en flottants et doivent être reconvertis.
	var json := JSON.stringify(s)
	var parsed = JSON.parse_string(json)
	_check(parsed is Dictionary, "sauvegarde JSON lisible")
	var s2: Dictionary = logic.sanitize_state(parsed)
	_check(int(s2.shards) == int(s.shards) and int(s2.block.hp) == int(s.block.hp), "aller-retour JSON stable")
	_check(s2.quests.ids == s.quests.ids, "quêtes conservées après JSON")
	# État vide.
	var empty: Dictionary = logic.sanitize_state({})
	_check(empty.block.kind == "normal" and int(empty.shards) == 0, "état vide valide")


func _test_formatting() -> void:
	print("• Formatage des nombres")
	_check(GameData.format_number(0) == "0", "0")
	_check(GameData.format_number(999) == "999", "999")
	_check(GameData.format_number(1250) == "1 250", "1 250")
	_check(GameData.format_number(9999) == "9 999", "9 999")
	_check(GameData.format_number(12500) == "12,5 k", "12,5 k")
	_check(GameData.format_number(125000) == "125 k", "125 k")
	_check(GameData.format_number(999900) == "1 M", "arrondi 999 900 → 1 M")
	_check(GameData.format_number(1000000) == "1 M", "1 M")
	_check(GameData.format_number(2500000000) == "2,5 Md", "2,5 Md")
	_check(GameData.format_number(-1250) == "-1 250", "négatif")
	_check(GameData.format_decimal(1.25, 2) == "1,25", "décimale française")
	_check(GameData.format_percent(0.125) == "12,5 %", "pourcentage")
	_check(GameData.format_duration(45) == "45 s", "durée en secondes")
	_check(GameData.format_duration(125) == "2 min", "durée en minutes")
	_check(GameData.format_duration(8100) == "2 h 15 min", "durée en heures")
	_check(GameData.relic_bonus_text("plume", 1) == "+6 % d'éclats", "texte bonus relique")
	_check(GameData.relic_bonus_text("graine", 0) == "Relique verrouillée", "relique verrouillée")


func _test_depths_and_codex() -> void:
	print("• Profondeurs et codex")
	var s := _fresh(0.0)
	_check(s.depths_unlocked.size() == 6 and s.depths_unlocked[0].size() == 3, "trois profondeurs par sanctuaire")
	_check(logic.depth_unlocked(s, 0, 0) and not logic.depth_unlocked(s, 0, 1) and logic.depths_owned(s) == 1, "seule la surface est ouverte au départ")
	_check(logic.depth_unlock_cost(s, 0, 1) == 1200 and logic.depth_unlock_cost(s, 0, 0) == -1, "coût de déblocage d'une profondeur")
	_check(not logic.unlock_depth(s, 0, 1) and int(s.current_depth) == 0, "profondeur refusée sans éclats")
	s.shards = 1200
	_check(logic.unlock_depth(s, 0, 1), "Galeries de quartz débloquées")
	_check(int(s.current_depth) == 1 and int(s.block.depth) == 1 and int(s.shards) == 0, "voyage automatique dans la nouvelle profondeur")
	_check(_near(float(s.block.max_hp), 54.0) and _near(float(s.block.reward), 27.6) and _near(float(s.block.armor), 0.20), "blocs plus durs, plus riches et blindés")
	_check(not logic.unlock_depth(s, 0, 2), "profondeur 2 refusée sans éclats")
	s.shards = 12000
	_check(logic.unlock_depth(s, 0, 2), "Gouffre lumineux débloqué")
	_check(_near(float(s.block.max_hp), 108.0) and _near(float(s.block.reward), 67.2) and _near(float(s.block.armor), 0.35), "statistiques de la profondeur 2")
	_check(logic.depths_owned(s) == 3, "trois profondeurs possédées")
	_check(logic.travel_depth(s, 0, 0) and int(s.current_depth) == 0 and int(s.block.depth) == 0, "retour à la surface")
	_check(not logic.travel_depth(s, 1, 0), "voyage refusé vers un sanctuaire verrouillé")
	var disc := _fresh(0.0)
	disc.techs["profondeur"] = 5
	_check(logic.depth_unlock_cost(disc, 1, 1) == 10800, "Cartographie des abysses réduit le coût de 40 %")
	# Faille Primordiale : sceau obligatoire.
	var f := _fresh(0.0)
	f.shards = int(GameData.biome(5).unlock_cost)
	_check(not logic.unlock_biome(f, 5) and not f.biomes_unlocked[5], "Faille scellée sans Éveil de la Faille")
	f.stats.prestiges = 5
	f.stardust = 30
	_check(not logic.can_buy_seal(f, "eveil_faille"), "Éveil de la Faille demande 6 Renaissances")
	f.stats.prestiges = 6
	_check(logic.can_buy_seal(f, "eveil_faille") and logic.buy_seal(f, "eveil_faille"), "sceau Éveil de la Faille gravé")
	_check(logic.unlock_biome(f, 5) and int(f.current_biome) == 5 and int(f.current_depth) == 0, "Faille Primordiale débloquée et visitée")
	_check(logic.depths_owned(f) == 2 and int(f.block.biome) == 5, "profondeur de surface de la Faille ouverte")
	# Codex : découvertes durables et complétion.
	var c := _fresh(0.0)
	var rare_r := RandomNumberGenerator.new()
	rare_r.seed = 77
	_check(c.collection.is_empty() and logic.collection_total() == 54, "codex vide avec 54 minerais")
	c.block = logic._make_block(0, "normal", 0, 0)
	c.block.hp = 1.0
	var ev1: Dictionary = logic.tap(c, 1000.0, rare_r)
	_check(ev1.broke and ev1.discovery is Dictionary and String(ev1.discovery.get("id", "")) == "aube_0_0", "premier minerai découvert")
	_check(logic.collection_count(c) == 1 and int(c.research) >= 4, "découverte enregistrée et savoir crédité")
	c.block = logic._make_block(0, "normal", 1, 0)
	c.block.hp = 1.0
	var ev2: Dictionary = logic.tap(c, 1010.0, rare_r)
	_check(ev2.broke and c.collection.has("aube_0_1"), "deuxième minerai courant découvert")
	var prog: Dictionary = logic.depth_collection_progress(c, 0, 0)
	_check(int(prog.found) == 2 and int(prog.total) == 3 and not bool(prog.complete), "collection de profondeur à 2 / 3")
	var cores_before := int(c.cores)
	c.block = logic._make_block(0, "ore", 2, 0)
	c.block.hp = 1.0
	var ev3: Dictionary = logic.tap(c, 1020.0, rare_r)
	_check(ev3.broke and c.collection.has("aube_0_r") and bool(ev3.discovery.get("completed_depth", false)), "minerai rare découvert et collection complétée")
	_check(bool(c.collection_completed.get("0:0", false)) and logic.collection_completed_count(c) >= 1, "complétion de profondeur enregistrée")
	_check(int(c.cores) >= cores_before + 3, "récompense de complétion en noyaux créditée")
	var ore_block: Dictionary = logic._make_block(0, "ore", 3, 0)
	var vein_block: Dictionary = logic._make_block(0, "vein", 4, 0)
	_check(_near(float(ore_block.max_hp), 30.0 * 2.2) and _near(float(vein_block.max_hp), 30.0 * 4.0), "minerai rare ×2,2 PV et grande veine ×4 PV")
	_check(_near(float(ore_block.reward), 12.0 * 4.5) and _near(float(vein_block.reward), 12.0 * 8.0), "butin des minerais rares et grandes veines")
	for def in GameData.ORES:
		if int(def.biome) == 0 and not c.collection.has(String(def.id)):
			var dummy := {}
			logic._record_ore(c, String(def.id), dummy)
	_check(logic.biome_collection_complete(c, 0) and bool(c.collection_completed.get("b:0", false)), "collection de biome complète")


func _test_boss_mechanics() -> void:
	print("• Gardiens à phases")
	var s := _fresh(0.0)
	var b0: Dictionary = logic._make_block(0, "boss", 0, 0)
	_check(int(b0.phases) == 2 and String(b0.mechanic) == "voile", "gardien de l'Aube à deux phases")
	b0.phase = 1
	_check(_near(logic.boss_damage_mult(s, b0, "auto", false, 100.0), 0.5) and _near(logic.boss_damage_mult(s, b0, "tap", false, 100.0), 1.0), "Voile d'aurore : machines -50 % en phase 2")
	b0.phase = 0
	_check(_near(logic.boss_damage_mult(s, b0, "auto", false, 100.0), 1.0), "Voile inactif en phase 1")
	var maree: Dictionary = logic._make_block(2, "boss", 0, 0)
	maree.phase = 1
	_check(_near(logic.boss_damage_mult(s, maree, "tap", false, 100.0), 0.65) and _near(logic.boss_damage_mult(s, maree, "auto", false, 100.0), 1.0), "Marée : coups du joueur -35 % en phase 2")
	maree.phase = 2
	_check(_near(logic.boss_damage_mult(s, maree, "tap", false, 100.0), 1.0) and _near(logic.boss_damage_mult(s, maree, "auto", false, 100.0), 0.5), "Marée : machines -50 % en phase 3")
	var forge: Dictionary = logic._make_block(3, "boss", 0, 0)
	forge.phase = 1
	_check(_near(logic.boss_damage_mult(s, forge, "auto", false, 100.0), 0.75) and _near(logic.boss_damage_mult(s, forge, "tap", true, 100.0), 1.2), "Forge : résistance auto croissante, critique perçant")
	forge.phase = 2
	_check(_near(logic.boss_damage_mult(s, forge, "auto", false, 100.0), 0.5), "Forge phase 3 : machines -50 %")
	var nova: Dictionary = logic._make_block(4, "boss", 0, 0)
	_check(_near(logic.boss_damage_mult(s, nova, "tap", false, 1.0), 1.5) and _near(logic.boss_damage_mult(s, nova, "tap", false, 5.0), 1.0), "Nova : fenêtre d'ouverture périodique +50 %")
	var primo: Dictionary = logic._make_block(5, "boss", 0, 0)
	primo.phase = 1
	_check(_near(logic.boss_damage_mult(s, primo, "tap", false, 100.0), 0.7) and _near(logic.boss_damage_mult(s, primo, "auto", false, 100.0), 1.0), "Primordial phase 2 : coups du joueur -30 %")
	primo.phase = 2
	_check(_near(logic.boss_damage_mult(s, primo, "auto", false, 100.0), 0.5), "Primordial phase 3 : machines -50 %")
	# Régénération du gardien de Jade.
	var r := _fresh(0.0)
	r.biomes_unlocked[1] = true
	r.current_biome = 1
	var regen: Dictionary = logic._make_block(1, "boss", 0, 0)
	regen.phase = 1
	regen.hp = float(regen.max_hp) * 0.4
	r.block = regen
	r.last_tap_time = -1000.0
	var hp_start := float(regen.hp)
	logic.tick_auto(r, 5000.0, rng, 5.0)
	_check(float(r.block.hp) > hp_start and _near(float(r.block.hp), hp_start + float(regen.max_hp) * 0.1), "Sève régénérante : +2 % PV/s sans coup du joueur")
	r.last_tap_time = 5000.0
	var hp_after := float(r.block.hp)
	logic.tick_auto(r, 5002.0, rng, 5.0)
	_check(_near(float(r.block.hp), hp_after), "pas de régénération si le joueur frappe encore")
	# Spawn d'un gardien légendaire après une Renaissance.
	var l := _fresh(0.0)
	l.stats.prestiges = 1
	l.per_biome[0].bosses = 1
	var lr := RandomNumberGenerator.new()
	lr.seed = 7
	var got_legend := false
	for i in 400:
		l.per_biome[0].blocks_since_boss = 10
		l.block_serial = i + 1
		var nb: Dictionary = logic._spawn_next(l, 0, lr)
		if bool(nb.legendary):
			got_legend = true
			_check(_near(float(nb.max_hp), 240.0 * 1.6) and _near(float(nb.reward), 120.0 * 2.5), "gardien légendaire : ×1,6 PV et ×2,5 butin")
			break
	_check(got_legend, "un gardien légendaire peut apparaître après une Renaissance")
	var no_l := _fresh(0.0)
	no_l.per_biome[0].bosses = 5
	var nr := RandomNumberGenerator.new()
	nr.seed = 7
	var any_legend := false
	for i in 120:
		no_l.per_biome[0].blocks_since_boss = 10
		no_l.block_serial = i + 1
		if bool(logic._spawn_next(no_l, 0, nr).legendary):
			any_legend = true
			break
	_check(not any_legend, "aucun gardien légendaire avant la première Renaissance")


func _test_empire_techs_seals() -> void:
	print("• Empire, énergie, technologies et sceaux")
	var s := _fresh(0.0)
	s.shards = 100000
	_check(logic.machine_cost(s, "drill") == 600, "coût initial de la foreuse")
	_check(logic.buy_machine(s, "drill") and logic.machine_level(s, "drill") == 1 and int(s.shards) == 99400, "foreuse construite")
	_check(logic.machine_cost(s, "drill") == 768, "coût suivant de la foreuse")
	_check(logic.drill_active(s) and logic.automation_active(s) and logic.drill_dps(s) > 0.0, "automatisation active sans Sentinelle")
	s.block.hp = 100000.0
	s.block.max_hp = 100000.0
	s.drill_timer = logic.drill_interval(s) - 0.01
	var evs: Array = logic.tick_auto(s, 2000.0, rng, 1.0)
	_check(evs.size() >= 1 and String(evs[0].source) == "drill" and float(evs[0].damage) > 0.0, "la foreuse frappe automatiquement")
	# Énergie.
	var e := _fresh(0.0)
	e.machines["drill"] = 10
	_check(_near(logic.power_capacity(e), 5.0) and _near(logic.power_demand(e), 15.0) and _near(logic.power_efficiency(e), 0.35), "manque d'énergie : efficacité minimale 35 %")
	e.machines["reactor"] = 4
	_check(_near(logic.power_capacity(e), 28.75) and _near(logic.power_efficiency(e), 1.0), "centrales : énergie suffisante et efficacité 100 %")
	e.techs["recyclage"] = 5
	_check(_near(logic.power_demand(e), 12.0), "Recyclage thermique réduit la demande de 20 %")
	# Technologies.
	var t := _fresh(0.0)
	_check(int(logic.tech_cost_info(t, "frappe").research) == 160 and logic.tech_requirements_met(t, "frappe") and not logic.can_buy_tech(t, "frappe"), "technologie de départ non achetable sans savoir")
	t.research = 160
	_check(logic.can_buy_tech(t, "frappe") and logic.buy_tech(t, "frappe") and logic.tech_level(t, "frappe") == 1 and int(t.research) == 0, "Frappe affûtée étudiée")
	_check(int(t.stats.techs_bought) == 1 and logic.tech_requirements_met(t, "precision"), "déblocage de la technologie suivante")
	_check(not logic.tech_requirements_met(t, "execution") and logic.tech_lock_reason(t, "execution") != "", "verrou de Renaissance lisible")
	t.stats.prestiges = 1
	t.techs["fureur"] = 2
	_check(logic.tech_requirements_met(t, "execution"), "Exécution parfaite débloquée")
	t.techs["singularite"] = 1
	_check(_near(logic.shards_multiplier(t), 1.10) and _near(logic.power_capacity(t), 6.0) and _near(logic.machine_power_multiplier(t), 1.20), "Singularité : fusion +20 % et +10 % d'éclats")
	# Sceaux.
	var q := _fresh(0.0)
	_check(not logic.can_buy_seal(q, "voie_destruction") and logic.seal_lock_reason(q, "voie_destruction") != "", "sceau verrouillé sans Renaissance")
	q.stats.prestiges = 1
	q.stardust = 3
	_check(logic.can_buy_seal(q, "voie_destruction") and logic.buy_seal(q, "voie_destruction"), "Voie de la Destruction gravée")
	_check(logic.seal_level(q, "voie_destruction") == 1 and int(q.stardust) == 0 and logic.seal_cost(q, "voie_destruction") == 6, "coût suivant du sceau")
	_check(_near(logic.pickaxe_damage(q), 12.5), "sceau Destruction : +25 % de dégâts du pic")
	_check(not logic.seal_requirements_met(q, "cartographie"), "Cartes éternelles demande 3 Renaissances")
	q.stats.prestiges = 3
	q.stardust = 15
	_check(logic.buy_seal(q, "cartographie") and logic.seal_level(q, "cartographie") == 1, "Cartes éternelles gravées")


func _test_prestige_persistence() -> void:
	print("• Renaissance enrichie")
	var s := _fresh(0.0)
	s.stats.prestiges = 2
	s.run_shards_earned = logic.prestige_threshold(s)
	s.machines["drill"] = 2
	s.techs["frappe"] = 2
	s.research = 77
	s.cores = 9
	s.seals["cartographie"] = 1
	s.biomes_unlocked[1] = true
	s.depths_unlocked[0][1] = true
	s.current_depth = 1
	s.collection["aube_0_0"] = 3
	s.collection_completed["0:0"] = true
	s.relics["plume"] = 2
	s.constellations.clarte = 1
	s.active_event = {"id": "filon_riche", "ends_at": 9999.0}
	var reward: int = logic.prestige(s)
	_check(reward > 0 and int(s.stats.prestiges) == 3, "Renaissance effectuée")
	_check(int(s.machines.drill) == 2 and int(s.techs.frappe) == 2 and int(s.research) == 77 and int(s.cores) == 9, "empire, technologies, savoir et noyaux conservés")
	_check(int(s.seals.cartographie) == 1 and int(s.collection["aube_0_0"]) == 3 and bool(s.collection_completed.get("0:0", false)), "sceaux et codex conservés")
	_check(logic.relic_level(s, "plume") == 2 and int(s.constellations.clarte) == 1, "reliques et constellations conservées")
	_check(s.biomes_unlocked == [true, false, false, false, false, false] and int(s.current_biome) == 0 and int(s.current_depth) == 0, "sanctuaires remis à zéro")
	_check(s.active_event is Dictionary and s.active_event.is_empty() and _near(float(s.fever_end), 0.0), "événement et Ruée réinitialisés")
	_check(bool(s.depths_unlocked[0][1]) and int(s.block.depth) == 0 and String(s.block.kind) == "normal", "Cartes éternelles conservent les profondeurs")
	var s2 := _fresh(0.0)
	s2.run_shards_earned = logic.prestige_threshold(s2)
	s2.depths_unlocked[0][1] = true
	s2.current_depth = 1
	logic.prestige(s2)
	_check(not bool(s2.depths_unlocked[0][1]) and int(s2.current_depth) == 0, "sans cartographie, les profondeurs se referment")


func _test_events() -> void:
	print("• Événements miniers")
	var s := _fresh(0.0)
	s.stats.blocks_broken = 6
	var er := RandomNumberGenerator.new()
	er.seed = 42
	var started := ""
	for i in 200:
		s.event_cooldown_until = 0.0
		s.active_event = {}
		var evd := {}
		logic._maybe_start_event(s, 1000.0, er, evd)
		if String(evd.get("event_started", "")) != "":
			started = String(evd.event_started)
			break
	_check(started != "" and int(s.stats.events_experienced) >= 1, "un événement minier peut démarrer")
	var active: Dictionary = logic.active_event(s, 1000.0)
	_check(not active.is_empty() and String(active.id) == started, "événement actif lisible")
	var end_t := float(s.active_event.ends_at)
	_check(logic.active_event(s, end_t + 0.1).is_empty(), "événement terminé après sa durée")
	var evs := _fresh(0.0)
	evs.stats.blocks_broken = 2
	var evd2 := {}
	logic._maybe_start_event(evs, 1000.0, er, evd2)
	_check(evd2.is_empty(), "pas d'événement avant 6 blocs brisés")
	# Effet d'un événement sur les éclats.
	var a := _fresh(0.0)
	a.block = logic._make_block(0, "normal", 0, 0)
	a.block.hp = 1.0
	a.active_event = {"id": "filon_riche", "ends_at": 2000.0}
	_check(_near(logic.event_shard_multiplier(a, 1000.0), 1.75), "Veine dorée : +75 % d'éclats")
	var b := _fresh(0.0)
	b.block = logic._make_block(0, "normal", 0, 0)
	b.block.hp = 1.0
	var ra := RandomNumberGenerator.new()
	ra.seed = 5
	var rb := RandomNumberGenerator.new()
	rb.seed = 5
	var eva: Dictionary = logic.tap(a, 1000.0, ra)
	var evb: Dictionary = logic.tap(b, 1000.0, rb)
	_check(int(eva.break_shards) > int(evb.break_shards), "une fracture rapporte plus pendant un événement")
	a.active_event = {"id": "surcharge_machines", "ends_at": 2000.0}
	_check(_near(logic.event_speed_multiplier(a, 1000.0), 1.6) and _near(logic.event_research_multiplier(a, 1000.0), 1.3), "Surcharge : cadence et savoir renforcés")
	a.active_event = {"id": "faille_instable", "ends_at": 2000.0}
	_check(_near(logic.event_core_multiplier(a, 1000.0), 1.5) and logic.rare_chance(a, 0, 1000.0) > logic.rare_chance(a, 0, -1.0), "Faille instable : noyaux et minerais rares")
	# Pluie d'étoiles : noyau garanti par fracture.
	var n := _fresh(0.0)
	n.block = logic._make_block(0, "normal", 0, 0)
	n.block.hp = 1.0
	n.active_event = {"id": "nova_pluie", "ends_at": 2000.0}
	var rn := RandomNumberGenerator.new()
	rn.seed = 9
	var evn: Dictionary = logic.tap(n, 1000.0, rn)
	_check(evn.broke and int(evn.cores_gained) >= 1 and int(n.cores) >= 1, "Pluie d'étoiles : +1 noyau par fracture")
	# Les événements ne bloquent jamais les coups.
	var before_taps := int(n.stats.taps)
	logic.tap(n, 1002.0, rn)
	_check(int(n.stats.taps) == before_taps + 1, "un événement n'interrompt pas les coups")


func _test_milestones_and_achievements() -> void:
	print("• Chroniques et exploits")
	var s := _fresh(0.0)
	var m1 := GameData.milestone("m_first_depth")
	_check(not logic.is_milestone_claimable(s, m1) and logic.milestone_value(s, m1) == 1, "première chronique non disponible au départ")
	s.shards = 1200
	logic.unlock_depth(s, 0, 1)
	_check(logic.milestone_value(s, m1) == 2 and logic.is_milestone_claimable(s, m1) and logic.claimable_milestones(s) >= 1, "chronique prête après une profondeur débloquée")
	var c0 := int(s.crystals)
	var r0 := int(s.research)
	_check(logic.claim_milestone(s, "m_first_depth"), "chronique réclamée")
	_check(int(s.crystals) == c0 + 2 and int(s.research) == r0 + 10 and int(s.stats.milestones_claimed) == 1, "récompenses de chronique créditées")
	_check(not logic.claim_milestone(s, "m_first_depth"), "pas de double réclamation de chronique")
	var a := _fresh(0.0)
	a.stats.legendary_bosses = 1
	var ach := GameData.achievement("legendary_1")
	_check(logic.is_achievement_claimable(a, ach), "exploit de gardien légendaire prêt")
	var ac := int(a.crystals)
	var aco := int(a.cores)
	_check(logic.claim_achievement(a, "legendary_1") and int(a.crystals) == ac + 6 and int(a.cores) == aco + 2, "exploit crédite cristaux et noyaux")
	var t := _fresh(0.0)
	t.techs["frappe"] = 2
	t.techs["triage"] = 1
	_check(logic.achievement_value(t, GameData.achievement("tech_3")) == 3 and logic.is_achievement_claimable(t, GameData.achievement("tech_3")), "exploit technologies basé sur les niveaux étudiés")
	t.seals["voie_destruction"] = 1
	_check(logic.achievement_value(t, GameData.achievement("seal_1")) == 1 and logic.is_achievement_claimable(t, GameData.achievement("seal_1")), "exploit sceaux basé sur les sceaux gravés")


func _test_offline_empire() -> void:
	print("• Hors-ligne de l'empire")
	var s := _fresh(1000.0)
	s.machines["extractor"] = 1
	s.machines["drone"] = 1
	s.machines["refinery"] = 1
	_check(logic.automation_active(s) and logic.offline_sps(s) > 0.0, "extracteur seul active la production hors-ligne")
	var rate: float = logic.offline_sps(s)
	var rrate: float = logic.offline_research_s(s)
	var crate: float = logic.offline_cores_s(s)
	_check(rrate > 0.0 and crate > 0.0, "drones et raffinerie produisent hors-ligne")
	var off: Dictionary = logic.apply_offline(s, 4600.0)
	_check(int(off.seconds) == 3600 and int(off.shards) == int(floor(rate * 3600.0)), "éclats hors-ligne = taux × durée")
	_check(int(off.research) == int(floor(rrate * 3600.0)) and int(off.research) > 0, "savoir hors-ligne crédité")
	_check(int(off.cores) == int(floor(crate * 3600.0)) and int(off.cores) >= 1, "noyaux hors-ligne crédités")
	_check(int(s.research) == int(off.research) and int(s.cores) == int(off.cores) and int(s.shards) == int(off.shards), "monnaies hors-ligne ajoutées à l'état")
	s.last_seen = 0.0
	var off2: Dictionary = logic.apply_offline(s, 30.0 * 3600.0)
	_check(int(off2.seconds) == 12 * 3600 and int(off2.cap_seconds) == 12 * 3600, "plafond hors-ligne de 12 h")
	s.techs["autonomie"] = 2
	_check(logic.offline_cap_seconds(s) == 14 * 3600, "Autonomie complète ajoute 2 h de plafond")
	s.last_seen = 0.0
	var off3: Dictionary = logic.apply_offline(s, 30.0 * 3600.0)
	_check(int(off3.seconds) == 14 * 3600, "plafond étendu appliqué")
	s.last_seen = 100000.0
	var zero: Dictionary = logic.apply_offline(s, 100030.0)
	_check(int(zero.shards) == 0 and int(zero.research) == 0 and int(zero.cores) == 0 and int(zero.seconds) == 0, "moins d'une minute : aucun butin")
	s.last_seen = 100000.0
	var lim: Dictionary = logic.apply_offline(s, 100000.0 + 5.0 * 3600.0, 3600)
	_check(int(lim.seconds) == 3600, "plafond explicite respecté")
	var p := _fresh(0.0)
	p.machines["extractor"] = 1
	var base: float = logic.offline_sps(p)
	p.relics["primordial"] = 1
	_check(logic.offline_sps(p) > base, "Éclat Primordial augmente le hors-ligne")
	var base2: float = logic.offline_sps(p)
	p.seals["voie_automatisation"] = 1
	_check(logic.offline_sps(p) > base2, "Voie de l'Automatisation augmente le hors-ligne")
	var no := _fresh(0.0)
	no.crystals = 0
	no.machines["extractor"] = 1
	no.stats.blocks_broken = 0
	_check(logic.apply_offline(no, 5000.0).shards > 0, "extracteur seul suffit au butin hors-ligne")


func _test_migration_v2() -> void:
	print("• Migration v1 → v2")
	var old := {
		"version": 1, "shards": 123, "crystals": 7, "stardust": 2, "current_biome": 1,
		"biomes_unlocked": [true, true, false, false, false],
		"upgrades": {"pickaxe": 4, "resonance": 1, "sentinel": 2, "fortune": 1},
		"relics": {"plume": 2},
		"stats": {"blocks_broken": 12, "prestiges": 1},
		"block": {"biome": 1, "kind": "normal", "name": "Jade vivante", "hp": 40.0, "max_hp": 75.0, "reward": 42.0, "cycle": 8}
	}
	var s: Dictionary = logic.sanitize_state(old)
	_check(int(s.version) == DataScript.SAVE_VERSION, "sauvegarde marquée version 4")
	_check(int(s.shards) == 123 and int(s.crystals) == 7 and int(s.stardust) == 2, "anciennes monnaies conservées")
	_check(logic.upgrade_level(s, "pickaxe") == 4 and logic.upgrade_level(s, "sentinel") == 2 and logic.relic_level(s, "plume") == 2, "anciens acquis conservés")
	_check(s.biomes_unlocked.size() == 6 and bool(s.biomes_unlocked[1]) and not bool(s.biomes_unlocked[5]), "biomes complétés à 6 sans perdre Jade")
	_check(int(s.research) == 0 and int(s.cores) == 0 and logic.machines_total(s) == 0 and logic.techs_total(s) == 0 and logic.seals_owned_total(s) == 0, "nouveaux champs initialisés par défaut")
	_check(logic.eternal_level(s) == 0 and logic.challenge_tier(s) == 0 and logic.stardust_well_level(s) == 0, "Éternité et puits initialisés à zéro sur une sauvegarde v1")
	_check(not logic.assisted_prestige_unlocked(s) and not logic.assisted_prestige_enabled(s) and logic.assisted_prestige_threshold_pct(s) == DataScript.ASSISTED_PRESTIGE_DEFAULT_PCT and logic.assisted_prestige_confirm(s), "Renaissance assistée aux valeurs par défaut sur une sauvegarde v1")
	_check(s.depths_unlocked.size() == 6 and s.depths_unlocked[0].size() == 3 and int(s.current_depth) == 0, "profondeurs initialisées")
	_check(int(s.block.biome) == 1 and int(s.block.depth) == 0 and s.block.kind == "normal" and _near(float(s.block.hp), 40.0), "bloc en cours conservé")
	_check(s.collection is Dictionary and s.collection.is_empty() and s.milestones_claimed is Dictionary, "codex et chroniques prêts")
	var cur := _fresh(0.0)
	cur.stats.prestiges = 2
	cur.eternal_level = 2
	cur.challenge_tier = 3
	cur.stardust_well_level = 4
	cur.constellations["assistance"] = 1
	cur.assisted_prestige = {"enabled": true, "threshold_pct": 150, "confirm": false}
	cur.machines["drill"] = 3
	cur.techs["frappe"] = 2
	cur.techs["singularite"] = 1
	cur.seals["eveil_faille"] = 1
	cur.cores = 7
	cur.research = 55
	cur.collection["aube_0_0"] = 2
	cur.collection_completed["0:0"] = true
	cur.milestones_claimed["m_rare"] = true
	cur.active_event = {"id": "filon_riche", "ends_at": 5000.0}
	cur.biomes_unlocked[5] = true
	cur.depths_unlocked[5][1] = true
	cur.current_biome = 5
	cur.current_depth = 1
	cur.block_serial = 20
	cur.block = logic._make_block(5, "boss", 3, 1, true)
	var parsed = JSON.parse_string(JSON.stringify(cur))
	var s2: Dictionary = logic.sanitize_state(parsed)
	_check(int(s2.machines.drill) == 3 and int(s2.techs.frappe) == 2 and int(s2.techs.singularite) == 1 and int(s2.seals.eveil_faille) == 1, "nouveaux acquis relus après JSON")
	_check(int(s2.cores) == 7 and int(s2.research) == 55 and int(s2.collection["aube_0_0"]) == 2 and bool(s2.collection_completed.get("0:0", false)), "codex et monnaies relus après JSON")
	_check(logic.eternal_level(s2) == 2 and logic.challenge_tier(s2) == 3, "Forge et défis relus après JSON")
	_check(logic.stardust_well_level(s2) == 4, "puits stellaire relu après JSON")
	_check(logic.assisted_prestige_unlocked(s2) and logic.assisted_prestige_enabled(s2) and logic.assisted_prestige_threshold_pct(s2) == 150 and not logic.assisted_prestige_confirm(s2), "Renaissance assistée relue après JSON")
	_check(bool(s2.biomes_unlocked[5]) and bool(s2.depths_unlocked[5][1]) and int(s2.current_biome) == 5 and int(s2.current_depth) == 1, "Faille et profondeur conservées")
	_check(s2.block.kind == "boss" and bool(s2.block.legendary) and int(s2.block.depth) == 1 and int(s2.block.phases) == 3, "gardien légendaire conservé")
	_check(String(s2.active_event.id) == "filon_riche" and bool(s2.milestones_claimed.get("m_rare", false)), "événement et chroniques relus")
	var no_seal: Dictionary = parsed.duplicate(true)
	no_seal["seals"] = {}
	var s3: Dictionary = logic.sanitize_state(no_seal)
	_check(not bool(s3.biomes_unlocked[5]) and int(s3.current_biome) == 0, "Faille retirée si le sceau manque")


func _test_eternity_endgame() -> void:
	print("• Éternité : Forge primordiale et défis de rendement")
	var s := _fresh(0.0)
	_check(logic.eternal_level(s) == 0 and logic.challenge_tier(s) == 0, "éternité initialisée à zéro")
	_check(_near(logic.eternal_multiplier(s), 1.0), "aucun bonus éternel au départ")
	var cost: Dictionary = logic.eternal_cost_info(s)
	_check(int(cost.cores) == 80 and int(cost.research) == 600 and not bool(cost.maxed), "coût initial de la Forge primordiale")
	_check(not logic.eternal_unlocked(s) and not logic.can_buy_eternal(s), "Forge verrouillée sans l'Éveil de la Faille")
	s.cores = 80
	s.research = 600
	_check(not logic.can_buy_eternal(s) and not logic.buy_eternal(s), "forge non achetable avant l'Éveil de la Faille")
	s.seals["eveil_faille"] = 1
	_check(logic.eternal_unlocked(s) and logic.can_buy_eternal(s), "Forge débloquée par l'Éveil de la Faille")
	s.research = 599
	_check(not logic.can_buy_eternal(s), "Savoir insuffisant pour la forge")
	s.research = 600
	var mult_before: float = logic.shards_multiplier(s)
	_check(logic.can_buy_eternal(s) and logic.buy_eternal(s), "premier niveau de la Forge primordiale")
	_check(logic.eternal_level(s) == 1 and int(s.cores) == 0 and int(s.research) == 0, "Noyaux et Savoir débités")
	_check(_near(logic.eternal_multiplier(s), 1.08) and _near(logic.shards_multiplier(s), mult_before * 1.08), "bonus éternel : +8 % d'éclats par niveau")
	var next_cost: Dictionary = logic.eternal_cost_info(s)
	_check(int(next_cost.cores) == 109 and int(next_cost.research) == 816, "coût croissant de la Forge primordiale")
	var e0 := _fresh(0.0)
	e0.machines["drone"] = 1
	e0.machines["refinery"] = 1
	e0.machines["reactor"] = 5
	var drone0: float = logic.drone_rps(e0)
	var refinery0: float = logic.refinery_cps(e0)
	var e1 := _fresh(0.0)
	e1.eternal_level = 2
	e1.machines["drone"] = 1
	e1.machines["refinery"] = 1
	e1.machines["reactor"] = 5
	_check(_near(logic.drone_rps(e1), drone0 * 1.16) and _near(logic.refinery_cps(e1), refinery0 * 1.16), "bonus éternel : Savoir et Noyaux +8 % par niveau")
	var top := _fresh(0.0)
	top.eternal_level = 180
	var top_cost: Dictionary = logic.eternal_cost_info(top)
	_check(int(top_cost.cores) <= DataScript.MAX_ECONOMY_VALUE and int(top_cost.research) <= DataScript.MAX_ECONOMY_VALUE, "coût de la forge plafonné")
	top.eternal_level = 9999
	_check(logic.eternal_level(top) == DataScript.ETERNAL_MAX_LEVEL and bool(logic.eternal_cost_info(top).maxed), "niveau de forge borné")
	s.eternal_level = 4
	s.challenge_tier = 6
	s.stats.prestiges = 1
	s.run_shards_earned = logic.prestige_threshold(s)
	logic.prestige(s)
	_check(logic.eternal_level(s) == 4 and logic.challenge_tier(s) == 6, "Forge et défis conservés à la Renaissance")
	var dirty: Dictionary = logic.sanitize_state({"version": 1, "eternal_level": -5, "challenge_tier": 999999})
	_check(int(dirty.eternal_level) == 0 and logic.challenge_tier(dirty) == DataScript.CHALLENGE_MAX_TIER, "champs Éternité bornés au chargement")
	var c := _fresh(0.0)
	var c0: Dictionary = logic.challenge_info(c)
	_check(String(c0.kind) == "moisson" and int(c0.target) == 5000000 and bool(c0.locked) and not bool(c0.claimable), "défi 1 : Moisson de l'ère verrouillée avant la Faille")
	_check(int(c0.cores) == 6 and int(c0.research) == 120, "récompense initiale du défi de rendement")
	c.run_shards_earned = 5000000
	_check(not bool(logic.claim_challenge(c).get("ok", false)), "défi verrouillé non réclamable sans l'Éveil de la Faille")
	c.seals["eveil_faille"] = 1
	_check(logic.challenges_unlocked(c), "défis de rendement débloqués par l'Éveil de la Faille")
	c.run_shards_earned = 0
	c.run_shards_earned = 1999999
	_check(not logic.is_challenge_claimable(c) and not bool(logic.claim_challenge(c).get("ok", false)), "défi non réclamable avant le seuil")
	c.run_shards_earned = 5000000
	_check(logic.is_challenge_claimable(c), "Moisson de l'ère prête à 5 M")
	var res: Dictionary = logic.claim_challenge(c)
	_check(bool(res.ok) and int(res.tier) == 0 and int(c.cores) == 6 and int(c.research) == 120 and logic.challenge_tier(c) == 1, "défi 1 réclamé : Noyaux et Savoir crédités")
	var c1: Dictionary = logic.challenge_info(c)
	_check(String(c1.kind) == "cadence" and int(c1.target) == 2500 and not bool(c1.claimable), "défi 2 : Cadence hors-ligne (2 500 éclats/s)")
	c.machines["extractor"] = 600
	c.machines["reactor"] = 200
	_check(logic.offline_sps(c) >= 2500.0 and logic.is_challenge_claimable(c), "Cadence hors-ligne prête")
	var res2: Dictionary = logic.claim_challenge(c)
	_check(bool(res2.ok) and int(res2.tier) == 1 and int(c.cores) == 14 and int(c.research) == 264, "défi 2 réclamé : récompense revalorisée")
	var c2: Dictionary = logic.challenge_info(c)
	_check(String(c2.kind) == "moisson" and int(c2.target) == 12000000, "défi 3 : Moisson renforcée (12 M)")
	c.challenge_tier = DataScript.CHALLENGE_MAX_TIER
	var c_max: Dictionary = logic.challenge_info(c)
	_check(bool(c_max.maxed) and not bool(c_max.claimable) and not bool(logic.claim_challenge(c).get("ok", false)), "paliers de rendement bornés au maximum")


func _test_stardust_well() -> void:
	print("• Puits de poussière stellaire")
	var s := _fresh(0.0)
	_check(logic.stardust_well_level(s) == 0 and _near(logic.stardust_well_multiplier(s), 1.0), "puits stellaire initialisé à zéro")
	s.stardust = 1000
	_check(not logic.stardust_well_unlocked(s) and not logic.can_buy_stardust_well(s) and not logic.buy_stardust_well(s), "puits verrouillé sans constellations ni sceaux terminés")
	var seal_only := _fresh(0.0)
	_max_seals(seal_only)
	seal_only.stardust = 1000
	_check(logic.seals_all_maxed(seal_only) and not logic.constellations_all_maxed(seal_only) and not logic.stardust_well_unlocked(seal_only) and not logic.can_buy_stardust_well(seal_only), "puits verrouillé tant que les constellations ne sont pas terminées")
	_max_constellations(s)
	_check(logic.constellations_all_maxed(s) and not logic.seals_all_maxed(s) and not logic.stardust_well_unlocked(s) and not logic.can_buy_stardust_well(s), "puits verrouillé tant que les sceaux ne sont pas terminés")
	_max_seals(s)
	_check(logic.seals_all_maxed(s) and logic.stardust_well_unlocked(s), "puits ouvert quand constellations et sceaux sont complets")
	var info: Dictionary = logic.stardust_well_cost_info(s)
	_check(int(info.cost) == 8 and int(info.next_level) == 1 and not bool(info.maxed), "coût initial du puits stellaire")
	s.stardust = 7
	_check(not logic.can_buy_stardust_well(s) and not logic.buy_stardust_well(s) and int(s.stardust) == 7, "puits refusé si la poussière manque")
	s.stardust = 8
	_check(logic.can_buy_stardust_well(s) and logic.buy_stardust_well(s), "premier niveau du puits stellaire")
	_check(logic.stardust_well_level(s) == 1 and int(s.stardust) == 0 and _near(logic.stardust_well_multiplier(s), 1.10), "poussière débitée et bonus +10 %")
	_check(int(logic.stardust_well_cost_info(s).cost) == 11, "coût croissant du puits stellaire")
	# Bonus permanent : la poussière gagnée à la Renaissance augmente dès le niveau 1.
	var raw_base := 3.0 * pow(4.0, 0.55)
	var expected_base := int(floor(raw_base))
	var base := _fresh(0.0)
	var boosted := _fresh(0.0)
	var one := _fresh(0.0)
	for st in [base, boosted, one]:
		st.stats.prestiges = 1
		st.run_shards_earned = logic.prestige_threshold(st) * 4
		_max_constellations(st)
		_max_seals(st)
	boosted.stardust_well_level = 3
	one.stardust_well_level = 1
	var r_base: int = logic.prestige_reward(base)
	var r_boosted: int = logic.prestige_reward(boosted)
	var r_one: int = logic.prestige_reward(one)
	_check(r_base == expected_base and r_boosted == int(floor(raw_base * (1.0 + DataScript.STARDUST_WELL_BONUS_PER_LEVEL * 3.0))) and r_boosted > r_base, "bonus de Renaissance : poussière stellaire +10 % par niveau")
	_check(r_one == int(floor(raw_base * (1.0 + DataScript.STARDUST_WELL_BONUS_PER_LEVEL))) and r_one > r_base, "premier niveau du puits : gain visible de poussière")
	var locked_boost := _fresh(0.0)
	locked_boost.stats.prestiges = 1
	locked_boost.run_shards_earned = logic.prestige_threshold(locked_boost) * 4
	locked_boost.stardust_well_level = 5
	_check(_near(logic.stardust_well_multiplier(locked_boost), 1.0) and logic.prestige_reward(locked_boost) == expected_base, "bonus du puits ignoré tant qu'il est verrouillé")
	var gained: int = logic.prestige(boosted)
	_check(gained == r_boosted and logic.stardust_well_level(boosted) == 3 and int(boosted.stardust) == gained and logic.stardust_well_unlocked(boosted), "puits conservé et récompense boostée à la Renaissance")
	var top := _fresh(0.0)
	top.stardust_well_level = 9999
	_check(logic.stardust_well_level(top) == DataScript.STARDUST_WELL_MAX_LEVEL and bool(logic.stardust_well_cost_info(top).maxed), "niveau du puits borné")
	top.stardust = 999999999
	_max_constellations(top)
	_max_seals(top)
	_check(not logic.can_buy_stardust_well(top) and not logic.buy_stardust_well(top), "puits bloqué au niveau maximum")
	var late := _fresh(0.0)
	late.stardust_well_level = DataScript.STARDUST_WELL_MAX_LEVEL - 1
	var late_cost: int = int(logic.stardust_well_cost_info(late).cost)
	_check(late_cost > 8 and late_cost <= int(GameData.MAX_ECONOMY_VALUE), "coût du puits croissant et plafonné")
	var old: Dictionary = logic.sanitize_state({"version": 1, "stardust_well_level": -4})
	var dirty_hi: Dictionary = logic.sanitize_state({"version": 1, "stardust_well_level": 99999})
	_check(logic.stardust_well_level(old) == 0 and logic.stardust_well_level(dirty_hi) == DataScript.STARDUST_WELL_MAX_LEVEL, "puits stellaire borné au chargement")


func _test_assisted_prestige() -> void:
	print("• Renaissance assistée")
	var s := _fresh(0.0)
	_check(not logic.assisted_prestige_unlocked(s) and not logic.assisted_prestige_enabled(s), "Renaissance assistée verrouillée au départ")
	_check(logic.assisted_prestige_threshold_pct(s) == 100 and logic.assisted_prestige_confirm(s), "options par défaut : seuil 100 % et confirmation")
	_check(not logic.set_assisted_prestige_enabled(s, true) and not logic.set_assisted_prestige_threshold_pct(s, 150) and not logic.set_assisted_prestige_confirm(s, false), "options refusées avant le déblocage")
	# Déblocage par la constellation Boucle maîtrisée.
	_check(logic.constellation_cost(s, "assistance") == 6, "Boucle maîtrisée : coût 6 poussières")
	s.stardust = 5
	_check(not logic.buy_constellation(s, "assistance"), "Boucle maîtrisée refusée sans poussière")
	s.stardust = 6
	_check(logic.buy_constellation(s, "assistance") and logic.assisted_prestige_unlocked(s) and int(s.stardust) == 0, "Boucle maîtrisée achetée : Renaissance assistée débloquée")
	s.stardust = 6
	_check(not logic.buy_constellation(s, "assistance") and logic.constellation_level(s, "assistance") == 1, "Boucle maîtrisée limitée à un niveau")
	# Seuil par défaut = seuil de Renaissance, mais désactivée par défaut.
	s.run_shards_earned = logic.prestige_threshold(s)
	_check(logic.assisted_prestige_target(s) == logic.prestige_threshold(s) and not logic.assisted_prestige_ready(s), "cible à 100 % = seuil de Renaissance, inactive tant que désactivée")
	_check(logic.set_assisted_prestige_enabled(s, true) and logic.assisted_prestige_enabled(s), "Renaissance assistée activée")
	_check(logic.assisted_prestige_ready(s), "seuil atteint avec confirmation par défaut")
	_check(logic.try_auto_assisted_prestige(s) == 0 and int(s.stats.prestiges) == 0, "aucune relance automatique quand la confirmation est demandée")
	_check(logic.set_assisted_prestige_confirm(s, false) and not logic.assisted_prestige_confirm(s), "confirmation désactivée")
	var reward: int = logic.try_auto_assisted_prestige(s)
	_check(reward == 3 and int(s.stats.prestiges) == 1 and int(s.run_shards_earned) == 0, "relance automatique au seuil avec la récompense standard")
	_check(logic.assisted_prestige_enabled(s) and not logic.assisted_prestige_confirm(s) and logic.assisted_prestige_threshold_pct(s) == 100, "options conservées après la Renaissance")
	# Équilibrage : même récompense et même progression qu'une Renaissance manuelle au même seuil.
	var m1 := _fresh(0.0)
	var m2 := _fresh(0.0)
	for st in [m1, m2]:
		st.constellations["assistance"] = 1
		st.stats.prestiges = 2
		st.run_shards_earned = logic.prestige_threshold(st)
	logic.set_assisted_prestige_enabled(m2, true)
	logic.set_assisted_prestige_confirm(m2, false)
	var manual_reward: int = logic.prestige(m1)
	var assisted_reward: int = logic.try_auto_assisted_prestige(m2)
	_check(manual_reward == 3 and assisted_reward == manual_reward and int(m1.stats.prestiges) == int(m2.stats.prestiges) and int(m2.stardust) == int(m1.stardust), "récompense et progression identiques à une Renaissance manuelle")
	# Seuil réglable : pas de relance sous le seuil choisi.
	var t := _fresh(0.0)
	t.constellations["assistance"] = 1
	t.run_shards_earned = logic.prestige_threshold(t)
	logic.set_assisted_prestige_enabled(t, true)
	logic.set_assisted_prestige_confirm(t, false)
	_check(logic.adjust_assisted_prestige_threshold(t, 4) and logic.assisted_prestige_threshold_pct(t) == 200, "seuil relevé par paliers de 25 %")
	_check(logic.assisted_prestige_target(t) == int(ceil(float(logic.prestige_threshold(t)) * 2.0)), "cible à 200 % du seuil")
	_check(not logic.assisted_prestige_ready(t) and logic.try_auto_assisted_prestige(t) == 0 and int(t.stats.prestiges) == 0, "aucune relance sous le seuil choisi")
	t.run_shards_earned = logic.assisted_prestige_target(t) - 1
	_check(not logic.assisted_prestige_ready(t), "un éclat sous la cible : pas de relance")
	t.run_shards_earned = logic.assisted_prestige_target(t)
	var r200: int = logic.try_auto_assisted_prestige(t)
	_check(r200 == int(floor(3.0 * pow(2.0, 0.55))) and r200 > 3 and int(t.stats.prestiges) == 1, "relance au seuil de 200 % avec la récompense correspondante")
	# Bornes du seuil.
	logic.set_assisted_prestige_threshold_pct(t, 0)
	_check(logic.assisted_prestige_threshold_pct(t) == 100, "seuil minimal borné à 100 %")
	logic.set_assisted_prestige_threshold_pct(t, 9999)
	_check(logic.assisted_prestige_threshold_pct(t) == 500, "seuil maximal borné à 500 %")
	logic.set_assisted_prestige_threshold_pct(t, 113)
	_check(logic.assisted_prestige_threshold_pct(t) == 125, "seuil aligné sur les paliers de 25 %")
	var cap := _fresh(0.0)
	cap.constellations["assistance"] = 1
	cap.stats.prestiges = 100
	logic.set_assisted_prestige_threshold_pct(cap, 500)
	_check(logic.assisted_prestige_target(cap) == int(GameData.MAX_ECONOMY_VALUE), "cible plafonnée sans débordement")
	# Conservation à la Renaissance et assainissement.
	var save := _fresh(0.0)
	save.constellations["assistance"] = 1
	save.assisted_prestige = {"enabled": true, "threshold_pct": 175, "confirm": false}
	save.run_shards_earned = logic.prestige_threshold(save)
	logic.prestige(save)
	_check(logic.assisted_prestige_enabled(save) and logic.assisted_prestige_threshold_pct(save) == 175 and not logic.assisted_prestige_confirm(save), "options conservées après une Renaissance manuelle")
	var parsed = JSON.parse_string(JSON.stringify(save))
	var reloaded: Dictionary = logic.sanitize_state(parsed)
	_check(logic.assisted_prestige_unlocked(reloaded) and logic.assisted_prestige_enabled(reloaded) and logic.assisted_prestige_threshold_pct(reloaded) == 175 and not logic.assisted_prestige_confirm(reloaded), "options relues après JSON")
	var orphan: Dictionary = logic.sanitize_state({"version": 1, "constellations": {"assistance": 0}, "assisted_prestige": {"enabled": true, "threshold_pct": 9999, "confirm": "non"}})
	_check(not logic.assisted_prestige_unlocked(orphan) and not logic.assisted_prestige_enabled(orphan) and logic.assisted_prestige_threshold_pct(orphan) == 500 and not logic.assisted_prestige_confirm(orphan), "sauvegarde sans déblocage : option désactivée et seuil borné")
	# Compatibilité : une sauvegarde de fin de partie d'avant la Renaissance assistée garde son puits ouvert.
	var legacy_const := {}
	for def in GameData.CONSTELLATIONS:
		if String(def.id) != "assistance":
			legacy_const[String(def.id)] = int(def.max_level)
	var legacy_seals := {}
	for def in GameData.SEALS:
		legacy_seals[String(def.id)] = int(def.max_level)
	var legacy: Dictionary = logic.sanitize_state({"version": 2, "constellations": legacy_const, "seals": legacy_seals, "stardust_well_level": 5})
	_check(logic.assisted_prestige_unlocked(legacy) and logic.constellation_level(legacy, "assistance") == 1 and logic.stardust_well_unlocked(legacy) and _near(logic.stardust_well_multiplier(legacy), 1.5), "sauvegarde de fin de partie migrée : Boucle maîtrisée offerte et puits conservé")
	_check(not logic.assisted_prestige_enabled(legacy) and logic.assisted_prestige_confirm(legacy), "Renaissance assistée désactivée par défaut après migration")
	var partial_legacy: Dictionary = logic.sanitize_state({"version": 2, "constellations": {"clarte": 7}, "seals": legacy_seals})
	_check(not logic.assisted_prestige_unlocked(partial_legacy), "sauvegarde partielle sans Boucle maîtrisée reste verrouillée")


func _test_v3_doctrines_atelier() -> void:
	print("• V3 : doctrines et atelier de raffinage")
	var s := _fresh(0.0)
	_check(logic.active_doctrine(s).is_empty() and logic.next_doctrine_def(s).is_empty(), "doctrine neutre par défaut (anciens tests préservés)")
	_check(not logic.choose_doctrine(s, "inconnue"), "doctrine invalide refusée")
	_check(logic.choose_doctrine(s, "destructeur") and String(s.doctrine) == "destructeur" and String(s.next_doctrine) == "destructeur", "avant la première Renaissance, la doctrine s'applique tout de suite")
	_check(_near(logic.pickaxe_damage(s), 12.5) and _near(logic.crit_chance(s), 0.13), "Destructeur : +25 % dégâts du pic et +5 % critique")
	var md := _fresh(0.0)
	md.machines["drill"] = 3
	md.machines["reactor"] = 20
	var m_base: float = logic.machine_power_multiplier(md)
	logic.choose_doctrine(md, "destructeur")
	_check(_near(logic.machine_power_multiplier(md), m_base * 0.85), "Destructeur : rendement des machines -15 %")
	var ind := _fresh(0.0)
	ind.machines["drill"] = 2
	ind.machines["reactor"] = 20
	var cap_base: float = logic.power_capacity(ind)
	var mp_base: float = logic.machine_power_multiplier(ind)
	logic.choose_doctrine(ind, "industriel")
	_check(_near(logic.power_capacity(ind), cap_base * 1.15) and _near(logic.machine_power_multiplier(ind), mp_base * 1.25), "Industriel : énergie +15 % et machines +25 %")
	_check(_near(logic.pickaxe_damage(ind), 8.5) and _near(logic.offline_multiplier(ind), 1.15), "Industriel : pic -15 % et hors-ligne +15 %")
	var next_state := _fresh(0.0)
	next_state.stats.prestiges = 1
	next_state.run_shards_earned = logic.prestige_threshold(next_state)
	logic.choose_doctrine(next_state, "prospecteur")
	_check(logic.active_doctrine(next_state).is_empty() and String(next_state.next_doctrine) == "prospecteur", "après la première Renaissance, la doctrine attend le prochain cycle")
	logic.prestige(next_state)
	var neutral := _fresh(0.0)
	_check(String(next_state.doctrine) == "prospecteur" and _near(logic.rare_chance(next_state), logic.rare_chance(neutral) + 0.05), "Prospecteur : +5 % de chance rare après Renaissance")
	_check(_near(logic.vein_chance(next_state), logic.vein_chance(neutral) + 0.015) and _near(logic.shards_multiplier(next_state), 0.92) and _near(logic.crystal_multiplier(next_state), 1.20), "Prospecteur : veines +1,5 %, cristaux +20 %, éclats -8 %")
	# Atelier.
	var a := _fresh(0.0)
	_check(logic.recipe_unlocked(a, "eclats") and not logic.recipe_unlocked(a, "savoir") and not logic.recipe_unlocked(a, "cristal") and not logic.recipe_unlocked(a, "module") and not logic.recipe_unlocked(a, "primordiale"), "recettes débloquées progressivement")
	_check(not logic.can_refine(a, "eclats") and not bool(logic.refine(a, "eclats").ok), "raffinage refusé sans stock")
	a.collection[String(GameData.ORES[0].id)] = 1
	a.machines["drill"] = 3
	a.biomes_unlocked[2] = true
	a.biomes_unlocked[5] = true
	a.seals["eveil_faille"] = 1
	var rare_id := ""
	for o in GameData.ORES:
		if bool(o.rare):
			rare_id = String(o.id)
			break
	a.collection[rare_id] = 1
	_check(logic.recipe_unlocked(a, "savoir") and logic.recipe_unlocked(a, "cristal") and logic.recipe_unlocked(a, "module") and logic.recipe_unlocked(a, "primordiale"), "rareté, machines, Saphir et Faille ouvrent les recettes suivantes")
	for o in GameData.ORES:
		if GameData.ore_category(o) == "commun":
			logic._add_ore_stock(a, String(o.id), 60)
		if GameData.ore_category(o) == "rare":
			logic._add_ore_stock(a, String(o.id), 10)
	for o in GameData.ORES:
		if GameData.ore_category(o) == "commun":
			logic._add_ore_stock(a, String(o.id), 30)
		if GameData.ore_category(o) == "rare":
			logic._add_ore_stock(a, String(o.id), 6)
		if GameData.ore_category(o) == "energetique":
			logic._add_ore_stock(a, String(o.id), 8)
		if GameData.ore_category(o) == "primordial":
			logic._add_ore_stock(a, String(o.id), 4)
		if GameData.ore_category(o) == "exceptionnel":
			logic._add_ore_stock(a, String(o.id), 2)
	var stock_common: int = logic.ore_category_stock(a, "commun")
	var col_before: int = int(a.collection.get(String(GameData.ORES[0].id), 0))
	var shards_before := int(a.shards)
	var cost: Dictionary = logic.recipe_cost(a, "eclats")
	_check(int(cost.get("commun", 0)) == 12, "coût de base de la fonte = 12 cristaux communs")
	var res: Dictionary = logic.refine(a, "eclats")
	_check(bool(res.ok) and String(res.out) == "shards" and int(res.amount) > 0, "fonte d'éclats réussie")
	_check(logic.ore_category_stock(a, "commun") == stock_common - 12 and int(a.shards) == shards_before + int(res.amount), "stock consommé et éclats crédités")
	_check(int(a.collection.get(String(GameData.ORES[0].id), 0)) == col_before and logic.collection_count(a) >= 2, "le Codex garde les découvertes après dépense")
	var kits_before := int(a.module_kits)
	var res_mod: Dictionary = logic.refine(a, "module")
	_check(bool(res_mod.ok) and String(res_mod.out) == "module" and int(res_mod.amount) == 1 and int(a.module_kits) == kits_before + 1, "recette de module produit un kit")
	_check(int(a.stats.ores_refined) == 2, "compteur de recettes suivi")
	# Alchimiste.
	var al := _fresh(0.0)
	logic.choose_doctrine(al, "alchimiste")
	_check(_near(logic.refine_yield_multiplier(al), 1.35) and _near(logic.doctrine_mod(al, "refine_cost_mult", 1.0), 0.85), "Alchimiste : rendement +35 % et coûts -15 %")
	var c_al: Dictionary = logic.recipe_cost(al, "eclats")
	_check(int(c_al.get("commun", 0)) == 11, "Alchimiste : coût de la fonte réduit à 11")
	logic._add_ore_stock(al, String(GameData.ORES[0].id), 20)
	var out_al: Dictionary = logic.recipe_output_info(al, "eclats")
	var r_al: Dictionary = logic.refine(al, "eclats")
	_check(bool(r_al.ok) and int(r_al.amount) == int(out_al.amount), "Alchimiste : fonte créditée au rendement amélioré")
	var m_al := _fresh(0.0)
	m_al.machines["drill"] = 3
	logic.choose_doctrine(m_al, "alchimiste")
	for o in GameData.ORES:
		if GameData.ore_category(o) in ["commun", "energetique", "rare"]:
			logic._add_ore_stock(m_al, String(o.id), 10)
	var r_m_al: Dictionary = logic.refine(m_al, "module")
	_check(bool(r_m_al.ok) and int(r_m_al.amount) == 2 and int(m_al.module_kits) == 2, "Alchimiste : la recette de module produit 2 kits")
	# Fracture : le stock de minerais est distinct du Codex.
	var br := _fresh(0.0)
	br.block.hp = 1.0
	br.block.reward = 1.0
	var oid := String(br.block.ore_id)
	var ev: Dictionary = logic.tap(br, 1.0, rng)
	_check(bool(ev.broke) and int(br.ore_stock.get(oid, 0)) >= 1 and int(br.ore_mined.get(oid, 0)) >= 1, "une fracture alimente le stock et le total extrait")
	_check(int(br.collection.get(oid, 0)) == 1 and int(br.stats.ores_discovered) >= 1, "la découverte reste dans le Codex")


func _test_v3_machines_modes() -> void:
	print("• V3 : modes, modules et énergie des machines")
	var a := _fresh(0.0)
	a.machines["drill"] = 2
	a.machines["reactor"] = 60
	_check(logic.machine_mode(a, "drill") == "perforation", "Foreuse : mode Perforation par défaut")
	_check(not logic.set_machine_mode(a, "drill", "inconnu"), "mode invalide refusé")
	logic.set_machine_mode(a, "drill", "perforation")
	var dmg_perf: float = logic.drill_damage(a)
	var dem_perf: float = logic.power_demand(a)
	_check(logic.cycle_machine_mode(a, "drill") and logic.machine_mode(a, "drill") == "brise_armure", "cycle des modes de la Foreuse")
	_check(logic.drill_damage(a) < dmg_perf, "Brise-armure sacrifie du dégât brut")
	logic.set_machine_mode(a, "drill", "surcharge")
	_check(_near(logic.drill_damage(a), dmg_perf * 1.35 / 1.25) and logic.power_demand(a) > dem_perf, "Surcharge : +dégâts et +30 % d'énergie")
	# Armure et gardiens.
	var per := a.duplicate(true)
	per.machines["drill"] = 2
	per.machines["reactor"] = 60
	per.block = logic._make_block(0, "normal", 1, 0)
	per.block.hp = 1.0e9
	per.block.max_hp = 1.0e9
	per.block.armor = 0.4
	logic.set_machine_mode(per, "drill", "perforation")
	var perf_hit: Dictionary = logic._auto_strike(per, 10.0, rng, "drill")
	var brise := per.duplicate(true)
	brise.block = logic._make_block(0, "normal", 1, 0)
	brise.block.hp = 1.0e9
	brise.block.max_hp = 1.0e9
	brise.block.armor = 0.4
	logic.set_machine_mode(brise, "drill", "brise_armure")
	var brise_hit: Dictionary = logic._auto_strike(brise, 10.0, rng, "drill")
	_check(float(brise_hit.damage) > float(perf_hit.damage), "Brise-armure perce l'armure des blocs")
	var bp := per.duplicate(true)
	bp.block = logic._make_block(0, "boss", 1, 0)
	bp.block.hp = 1.0e9
	bp.block.max_hp = 1.0e9
	bp.block.armor = 0.0
	logic.set_machine_mode(bp, "drill", "perforation")
	var bp_hit: Dictionary = logic._auto_strike(bp, 10.0, rng, "drill")
	var bb := bp.duplicate(true)
	bb.block = logic._make_block(0, "boss", 1, 0)
	bb.block.hp = 1.0e9
	bb.block.max_hp = 1.0e9
	bb.block.armor = 0.0
	logic.set_machine_mode(bb, "drill", "brise_armure")
	var bb_hit: Dictionary = logic._auto_strike(bb, 10.0, rng, "drill")
	_check(float(bp_hit.damage) < float(bb_hit.damage), "Perforation est moins efficace contre les gardiens")
	# Module.
	logic.set_machine_mode(a, "drill", "perforation")
	var dmg_before_mod: float = logic.drill_damage(a)
	var dem_before_mod: float = logic.power_demand(a)
	a.module_kits = 1
	_check(logic.install_module(a, "drill") and int(a.module_kits) == 0 and logic.machine_has_module(a, "drill"), "module installé sur la Foreuse")
	_check(_near(logic.drill_damage(a), dmg_before_mod * 1.15) and _near(logic.power_demand(a), dem_before_mod * 0.90), "module : +15 % rendement et -10 % énergie")
	_check(not logic.install_module(a, "drill") and not logic.install_module(a, "extractor"), "un seul module par machine et kit requis")
	var bd: Array = logic.power_breakdown(a)
	var has_drill_row := false
	for row in bd:
		if String(row.id) == "drill" and float(row.demand) > 0.0:
			has_drill_row = true
	_check(has_drill_row and bd.size() == 2, "bilan énergétique détaillé par machine")
	# Extracteur.
	var ex := _fresh(0.0)
	ex.machines["extractor"] = 2
	ex.machines["reactor"] = 60
	logic.set_machine_mode(ex, "extractor", "rendement")
	var e_rend: float = logic.extractor_pps(ex)
	var rare0: float = logic.rare_chance(ex)
	logic.set_machine_mode(ex, "extractor", "prospection")
	_check(logic.extractor_pps(ex) < e_rend and _near(logic.rare_chance(ex), rare0 + 0.02), "Extracteur : Prospection échange du rendement contre de la rareté")
	logic.set_machine_mode(ex, "extractor", "profondeur")
	_check(_near(logic.extractor_pps(ex), e_rend * 0.85 / 1.20), "Extracteur : Profondeur réduit le rendement en surface")
	ex.depths_unlocked[0][1] = true
	ex.current_depth = 1
	logic.set_machine_mode(ex, "extractor", "rendement")
	var e_prof_rend: float = logic.extractor_pps(ex)
	logic.set_machine_mode(ex, "extractor", "profondeur")
	_check(_near(logic.extractor_pps(ex), e_prof_rend * 1.40 / 1.20), "Extracteur : Profondeur booste le rendement en profondeur")
	# Convoyeur.
	var cv := _fresh(0.0)
	cv.machines["conveyor"] = 2
	cv.machines["reactor"] = 60
	logic.set_machine_mode(cv, "conveyor", "rapide")
	var cb_rap: float = logic.conveyor_break_multiplier(cv)
	logic.set_machine_mode(cv, "conveyor", "optimisation")
	_check(logic.conveyor_break_multiplier(cv) < cb_rap, "Convoyeur : Transport rapide domine les éclats de fracture")
	# Raffinerie.
	var rf := _fresh(0.0)
	rf.machines["refinery"] = 2
	rf.machines["reactor"] = 60
	logic.set_machine_mode(rf, "refinery", "noyaux")
	var cps_noy: float = logic.refinery_cps(rf)
	var dem_noy: float = logic.power_demand(rf)
	logic.set_machine_mode(rf, "refinery", "rendement")
	_check(logic.refinery_cps(rf) < cps_noy and logic.power_demand(rf) < dem_noy, "Raffinerie : Rendement économise l'énergie")
	logic.set_machine_mode(rf, "refinery", "specialise")
	_check(_near(logic.refine_yield_multiplier(rf), 1.10), "Raffinerie spécialisée : +10 % au rendement de l'atelier")
	# Drones.
	var dr := _fresh(0.0)
	dr.machines["drone"] = 2
	dr.machines["reactor"] = 60
	logic.set_machine_mode(dr, "drone", "recherche")
	var rps_rech: float = logic.drone_rps(dr)
	var rare_dr: float = logic.rare_chance(dr)
	logic.set_machine_mode(dr, "drone", "prospection")
	_check(logic.drone_rps(dr) < rps_rech and _near(logic.rare_chance(dr), rare_dr + 0.02), "Drones : Prospection échange du Savoir contre de la rareté")
	logic.set_machine_mode(dr, "drone", "exploration")
	var sc_expl: float = logic.expedition_reward_scale(dr, 0)
	logic.set_machine_mode(dr, "drone", "recherche")
	_check(_near(sc_expl, logic.expedition_reward_scale(dr, 0) * 1.15), "Drones : Exploration améliore les récompenses d'expédition")
	# Centrale.
	var rc := _fresh(0.0)
	rc.machines["drill"] = 2
	rc.machines["reactor"] = 3
	logic.set_machine_mode(rc, "reactor", "capacite")
	var cap_cap: float = logic.power_capacity(rc)
	var dem_cap: float = logic.power_demand(rc)
	logic.set_machine_mode(rc, "reactor", "rendement")
	_check(logic.power_capacity(rc) < cap_cap and _near(logic.power_demand(rc), dem_cap * 0.88), "Centrale : Rendement réduit la demande globale")
	logic.set_machine_mode(rc, "reactor", "surcharge")
	_check(_near(logic.power_capacity(rc), cap_cap * 1.25 / 1.15) and _near(logic.power_demand(rc), dem_cap * 1.08), "Centrale : Surcharge augmente capacité et consommation")


func _test_v3_biomes_weak_points() -> void:
	print("• V3 : identités des sanctuaires et points faibles")
	var s := _fresh(0.0)
	_check(GameData.BIOME_PASSIVES.size() == 6 and String(logic.biome_passive(0).get("name", "")) != "", "six passifs de sanctuaire définis")
	s.depths_unlocked[0][1] = true
	s.depths_unlocked[0][2] = true
	var c0: float = logic.crit_chance(s)
	var m0: float = logic.crit_multiplier(s)
	s.current_depth = 1
	_check(_near(logic.crit_chance(s), c0 + 0.03), "Aube profondeur 1 : +3 % de critique")
	s.current_depth = 2
	_check(_near(logic.crit_multiplier(s), m0 + 0.10), "Aube profondeur 2 : cristaux instables, +10 % dégâts critiques")
	s.current_depth = 0
	var jade := _fresh(0.0)
	_check(logic.research_break_gain(jade, 1, 2) >= 3, "Jade : Savoir des fractures amplifié en profondeur")
	var sap := _fresh(0.0)
	sap.biomes_unlocked[2] = true
	sap.current_biome = 2
	_check(_near(logic.biome_machine_multiplier(sap, 0.0), 1.0) and logic.biome_machine_multiplier(sap, 30.0 * PI * 0.5) > 1.05 and logic.biome_machine_multiplier(sap, 30.0 * PI * 1.5) < 0.95, "Saphir : la marée fait osciller les machines")
	sap.current_depth = 2
	sap.depths_unlocked[2][2] = true
	_check(logic.biome_machine_multiplier(sap, 30.0 * PI * 0.5) > 1.09, "Saphir : amplitude de marée renforcée en profondeur")
	var amb := _fresh(0.0)
	amb.biomes_unlocked[3] = true
	amb.current_biome = 3
	amb.machines["drill"] = 3
	amb.machines["reactor"] = 20
	var am := _fresh(0.0)
	am.machines["drill"] = 3
	am.machines["reactor"] = 20
	_check(_near(logic.biome_machine_multiplier(amb), 1.12) and logic.machine_power_multiplier(amb) > logic.machine_power_multiplier(am) and logic.power_demand(amb) > logic.power_demand(am), "Ambre : machines +12 % mais énergie +8 %")
	var nov := _fresh(0.0)
	nov.biomes_unlocked[4] = true
	nov.current_biome = 4
	var nblock: Dictionary = logic._make_block(4, "normal", 1, 0)
	_check(_near(logic.biome_tap_multiplier(nov, nblock, 1.0), 1.15) and _near(logic.biome_tap_multiplier(nov, nblock, 6.0), 1.0), "Nova : fenêtre de vulnérabilité périodique")
	nov.current_depth = 2
	nov.depths_unlocked[4][2] = true
	var nblock2: Dictionary = logic._make_block(4, "normal", 1, 2)
	_check(_near(logic.biome_tap_multiplier(nov, nblock2, 1.0), 1.25), "Nova : vulnérabilité renforcée en profondeur")
	var fai := _fresh(0.0)
	fai.biomes_unlocked[5] = true
	fai.seals["eveil_faille"] = 1
	fai.current_biome = 5
	var fblock: Dictionary = logic._make_block(5, "normal", 1, 0)
	_check(_near(logic.biome_tap_multiplier(fai, fblock, 1.0), 1.0), "Faille : pas de bonus avant évolution")
	fblock.hits_taken = 5
	_check(_near(logic.biome_tap_multiplier(fai, fblock, 1.0), 1.20), "Faille : chaque frappe fait évoluer le filon (max +20 %)")
	var boss: Dictionary = logic._make_block(0, "boss", 1, 0)
	_check(not logic.weak_point_active(boss, 5.0) and logic.weak_point_active(boss, 10.0) and _near(logic.weak_point_multiplier(boss, 10.0), 1.6), "point faible périodique ×1,6")
	_check(not logic.weak_point_active(logic._make_block(0, "normal", 1, 0), 10.0), "point faible réservé aux gardiens")
	var w_on := _fresh(0.0)
	w_on.block = logic._make_block(0, "boss", 1, 0)
	w_on.block.hp = 1.0e9
	w_on.block.max_hp = 1.0e9
	var w_off := w_on.duplicate(true)
	var rw1 := RandomNumberGenerator.new()
	rw1.seed = 444
	var rw2 := RandomNumberGenerator.new()
	rw2.seed = 444
	var ev_on: Dictionary = logic.tap(w_on, 10.5, rw1)
	var ev_off: Dictionary = logic.tap(w_off, 5.0, rw2)
	_check(bool(ev_on.weak_point) and not bool(ev_off.weak_point) and _near(float(ev_on.damage), float(ev_off.damage) * 1.6, 0.01), "frapper pendant la fenêtre inflige ×1,6 dégâts")
	_check(int(w_on.stats.weak_points_hit) == 1, "statistique de points faibles suivie")


func _test_v3_expeditions() -> void:
	print("• V3 : Expéditions de la Faille")
	var s := _fresh(0.0)
	_check(not logic.expeditions_unlocked(s) and not logic.expedition_start(s, 0, 42), "expéditions verrouillées avant la Faille")
	s.biomes_unlocked[5] = true
	s.seals["eveil_faille"] = 1
	_check(logic.expeditions_unlocked(s) and logic.expedition_difficulty_unlocked(s, 0) and not logic.expedition_difficulty_unlocked(s, 1), "Exploration ouverte, Descente verrouillée")
	var pv: Dictionary = logic.expedition_reward_preview(s, 0)
	_check(int(pv.get("rare_ores", 0)) == 2 and int(pv.research) > 0 and int(pv.module_kits) == 0, "aperçu d'expédition : récompenses de base et minerais rares finaux")
	_check(not logic.expedition_start(s, 1, 42), "difficulté verrouillée refusée")
	_check(logic.expedition_start(s, 0, 12345) and not logic.expedition_start(s, 0, 1), "première expédition lancée, pas de doublon")
	var a: Dictionary = logic.expedition_active(s)
	_check(int(a.total) == 5 and int(a.index) == 0 and String(a.kind) == "extraction" and String(a.phase) == "combat", "première salle d'extraction")
	var s2 := _fresh(0.0)
	s2.biomes_unlocked[5] = true
	s2.seals["eveil_faille"] = 1
	logic.expedition_start(s2, 0, 12345)
	_check(String(logic.expedition_active(s2).name) == String(a.name) and _near(float(logic.expedition_active(s2).max_hp), float(a.max_hp)), "expédition déterministe depuis la graine")
	s.shards = 0
	s.research = 0
	s.cores = 0
	s.crystals = 0
	s.stardust = 0
	s.module_kits = 0
	var had_buff := false
	var choices := 0
	var steps := 0
	var res: Dictionary = {}
	while not logic.expedition_active(s).is_empty() and steps < 200:
		steps += 1
		var act: Dictionary = logic.expedition_active(s)
		if String(act.phase) == "buff":
			had_buff = true
			choices += 1
			if choices == 1:
				_check((act.get("buff_options", []) as Array).size() == 3 and not logic.expedition_choose_buff(s, 99), "trois bonus proposés, index invalide refusé")
			logic.expedition_choose_buff(s, 0)
			continue
		res = logic.expedition_strike(s, rng, 0.0)
		if not bool(res.get("ok", false)):
			break
	_check(had_buff and steps < 200 and bool(res.get("completed", false)) and logic.expedition_active(s).is_empty(), "expédition Exploration terminée de bout en bout")
	_check(logic.expedition_wins(s) == 1 and int(s.stats.expeditions_completed) == 1, "victoire enregistrée")
	_check(int(s.research) > 0 and int(s.cores) > 0 and int(s.crystals) > 0 and logic.ore_stock_total(s) > 0, "butin d'expédition utile à l'empire")
	_check(logic.expedition_difficulty_unlocked(s, 1), "Descente profonde ouverte après une victoire")
	# Bonus, sauvegarde et reprise.
	var b := _fresh(0.0)
	b.biomes_unlocked[5] = true
	b.seals["eveil_faille"] = 1
	b.expeditions = {"wins": 5, "active": {}}
	_check(logic.expedition_start(b, 1, 777), "Descente profonde lancée avec 5 victoires")
	var buff_seen := false
	steps = 0
	while not logic.expedition_active(b).is_empty() and steps < 80:
		steps += 1
		var act2: Dictionary = logic.expedition_active(b)
		if String(act2.phase) == "buff":
			buff_seen = true
			_check((act2.get("buff_options", []) as Array).size() == 3 and logic.expedition_choose_buff(b, 1), "choix de bonus d'expédition")
			break
		logic.expedition_strike(b, rng, 0.0)
	_check(buff_seen and (logic.expedition_active(b).get("buffs", []) as Array).size() == 1, "bonus temporaire enregistré")
	var active_before: Dictionary = logic.expedition_active(b).duplicate(true)
	var saved: Dictionary = logic.sanitize_state(JSON.parse_string(JSON.stringify(b)))
	var a_restored: Dictionary = logic.expedition_active(saved)
	_check(not a_restored.is_empty() and int(a_restored.index) == int(active_before.index) and String(a_restored.kind) == String(active_before.kind) and (a_restored.get("buffs", []) as Array).size() == 1 and int(saved.expeditions.wins) == 5, "expédition en cours et victoires relues depuis la sauvegarde")
	_check(logic.expedition_abandon(saved) and logic.expedition_active(saved).is_empty() and logic.expedition_wins(saved) == 5, "abandon conserve les victoires")
	var mods_buff: Dictionary = logic._expedition_buff_mods(b, {"buffs": ["pic", "butin", "soin", "crit"]})
	_check(_near(float(mods_buff.damage_mult), 1.6) and _near(float(mods_buff.reward_mult), 1.3) and _near(float(mods_buff.boss_hp_mult), 0.85) and _near(float(mods_buff.crit_add), 0.15) and _near(float(mods_buff.crit_mult_add), 0.5), "bonus d'expédition : dégâts, butin, gardiens, critique")
	var scale_plain: float = logic.expedition_reward_scale(b, 1, {})
	var scale_butin: float = logic.expedition_reward_scale(b, 1, {"buffs": ["butin"]})
	_check(_near(scale_butin, scale_plain * 1.3), "Sac sans fond augmente les récompenses de 30 %")
	var corrupt: Dictionary = logic.sanitize_state({"version": 3, "biomes_unlocked": [true, false, false, false, false, true], "seals": {"eveil_faille": 1}, "expeditions": {"wins": 4, "active": {"seed": 5, "difficulty": 0, "total": 5, "index": 0, "kind": "boss", "phase": "combat", "hp": 10.0, "max_hp": 10.0, "buffs": []}}})
	_check(logic.expedition_wins(corrupt) == 4 and logic.expedition_active(corrupt).is_empty(), "expédition corrompue ignorée sans perdre les victoires")


func _test_v3_eternal_specs() -> void:
	print("• V3 : spécialisations éternelles")
	var s := _fresh(0.0)
	_check(not logic.eternal_spec_unlocked(s, "origine") and not logic.can_buy_eternal_spec(s, "origine"), "spécialisations verrouillées sans Forge")
	s.seals["eveil_faille"] = 1
	s.cores = 1000
	s.research = 100000
	_check(not logic.eternal_spec_unlocked(s, "origine") and not logic.buy_eternal_spec(s, "origine"), "Forge niveau 1 requise")
	_check(logic.buy_eternal(s) and logic.eternal_spec_unlocked(s, "origine"), "Forge niveau 1 ouvre les quatre branches")
	s.cores = 100000
	s.research = 1000000
	var info0: Dictionary = logic.eternal_spec_cost_info(s, "origine")
	_check(int(info0.cores) == 20 and int(info0.research) == 200, "coût initial d'une spécialisation")
	var sh0: float = logic.shards_multiplier(s)
	var c_before := int(s.cores)
	var r_before := int(s.research)
	_check(logic.buy_eternal_spec(s, "origine") and logic.eternal_spec_level(s, "origine") == 1, "Origine niveau 1")
	_check(_near(logic.shards_multiplier(s), sh0 * 1.06) and int(s.cores) == c_before - 20 and int(s.research) == r_before - 200, "Origine : +6 % éclats et coûts débités")
	var next_info: Dictionary = logic.eternal_spec_cost_info(s, "origine")
	_check(int(next_info.cores) == 36 and int(next_info.research) == 360, "coût de spécialisation croissant")
	var d_before: float = logic.pickaxe_damage(s)
	var cm_before: float = logic.crit_multiplier(s)
	var cc_before: float = logic.crit_chance(s)
	_check(logic.buy_eternal_spec(s, "destruction") and _near(logic.pickaxe_damage(s), d_before * 1.08) and _near(logic.crit_multiplier(s), cm_before + 0.10) and _near(logic.crit_chance(s), cc_before + 0.01), "Destruction : dégâts, critique et multiplicateur")
	var i_s := _fresh(0.0)
	i_s.seals["eveil_faille"] = 1
	i_s.cores = 100000
	i_s.research = 1000000
	logic.buy_eternal(i_s)
	i_s.cores = 100000
	i_s.research = 1000000
	i_s.machines["drill"] = 2
	i_s.machines["reactor"] = 20
	var m0: float = logic.machine_power_multiplier(i_s)
	var cap0: float = logic.power_capacity(i_s)
	_check(logic.buy_eternal_spec(i_s, "industrie") and _near(logic.machine_power_multiplier(i_s), m0 * 1.08) and _near(logic.power_capacity(i_s), cap0 * 1.05), "Industrie : machines +8 % et capacité +5 %")
	var e_s := _fresh(0.0)
	e_s.seals["eveil_faille"] = 1
	e_s.cores = 100000
	e_s.research = 1000000
	logic.buy_eternal(e_s)
	e_s.cores = 100000
	e_s.research = 1000000
	var rare0: float = logic.rare_chance(e_s)
	var cr0: float = logic.crystal_multiplier(e_s)
	var ex0: float = logic.expedition_reward_scale(e_s, 0)
	_check(logic.buy_eternal_spec(e_s, "exploration") and _near(logic.rare_chance(e_s), rare0 + 0.015) and _near(logic.crystal_multiplier(e_s), cr0 * 1.06) and _near(logic.expedition_reward_scale(e_s, 0), ex0 * 1.08), "Exploration : rareté, cristaux et expéditions")
	for def in GameData.ETERNAL_SPECS:
		e_s.eternal_specs[String(def.id)] = int(def.max_level)
	_check(bool(logic.eternal_spec_cost_info(e_s, "origine").maxed) and not logic.buy_eternal_spec(e_s, "origine"), "niveau maximum de spécialisation borné")
	e_s.cores = logic.eternal_respec_cost(e_s)
	_check(logic.can_respec_eternal_specs(e_s) and logic.respec_eternal_specs(e_s), "réinitialisation des spécialisations payée en Noyaux")
	_check(int(e_s.cores) == 0 and not logic.eternal_has_any_spec(e_s) and not logic.respec_eternal_specs(e_s), "spécialisations remises à zéro sans remboursement")
	var dirty: Dictionary = logic.sanitize_state({"version": 2, "eternal_specs": {"origine": 99, "destruction": -3, "inconnu": 4}})
	_check(logic.eternal_spec_level(dirty, "origine") == 3 and logic.eternal_spec_level(dirty, "destruction") == 0, "spécialisations assainies (bornes et valeurs négatives)")


func _test_v3_offline_coherence() -> void:
	print("• V3 : cohérence actif / hors-ligne")
	var configs := [
		{"drill": 1, "sentinel": 1, "extractor": 1, "conveyor": 0, "drone": 1, "refinery": 1, "reactor": 40, "biome": 0, "depth": 0},
		{"drill": 12, "sentinel": 10, "extractor": 4, "conveyor": 3, "drone": 3, "refinery": 2, "reactor": 120, "biome": 1, "depth": 1},
	]
	var cfg_idx := 0
	var jade_ref := {}
	for cfg in configs:
		cfg_idx += 1
		var base := _fresh(0.0)
		base.biomes_unlocked[1] = true
		base.depths_unlocked[1][1] = true
		if int(cfg.biome) == 1:
			logic.travel_biome(base, 1)
			if int(cfg.depth) == 1:
				logic.travel_depth(base, 1, 1)
		for id in ["drill", "extractor", "conveyor", "drone", "refinery", "reactor"]:
			base.machines[id] = int(cfg.get(id, 0))
		base.upgrades["sentinel"] = int(cfg.get("sentinel", 0))
		for o in GameData.ORES:
			base.collection[String(o.id)] = 1
		base.collection_completed = {}
		base.shards = 0
		base.research = 0
		base.cores = 0
		base.run_shards_earned = 0
		base.stardust = 0
		base.crystals = 0
		base.active_event = {}
		base.event_cooldown_until = 1.0e12
		base.fever_meter = 0.0
		base.fever_end = 0.0
		# Relique du biome déjà possédée : les multiplicateurs restent constants pendant la mesure.
		var biome_id := int(cfg.biome)
		base.relics[String(GameData.biome(biome_id).relic_id)] = 1
		base.per_biome[biome_id].bosses = 1
		if cfg_idx == 2:
			jade_ref = base.duplicate(true)
		var rate_shards: float = logic.offline_sps(base)
		var rate_research: float = logic.offline_research_s(base)
		var rate_cores: float = logic.offline_cores_s(base)
		var om: float = logic.offline_multiplier(base)
		# La production continue (Extracteur, Drones, Raffinerie) est désormais créditée par
		# tick_auto en session active, comme hors-ligne. Seuls les bonus propres au hors-ligne
		# (multiplicateur hors-ligne et forfait DRONE_OFFLINE_FLAT) sont retirés de la référence.
		var seconds := 600.0
		var step := 0.25
		var steps := int(seconds / step)
		var shard_parts: Dictionary = logic.offline_shards_parts(base)
		var flat_research_rate: float = float(logic.machine_level(base, "drone")) * float(GameData.DRONE_OFFLINE_FLAT)
		var seed_count := 10
		var active_shards := 0.0
		var active_research := 0.0
		var active_cores := 0.0
		var active_blocks := 0.0
		var strike_shards := 0.0
		var active_veins := 0.0
		var active_bosses := 0.0
		for k in seed_count:
			var s: Dictionary = base.duplicate(true)
			var rng_sim := RandomNumberGenerator.new()
			rng_sim.seed = 987654321 + cfg_idx * 100 + k
			for i in steps:
				logic.tick_auto(s, 100.0 + float(i + 1) * step, rng_sim, step)
			active_shards += float(s.stats.total_shards_earned)
			active_research += float(s.stats.research_earned)
			active_cores += float(s.stats.cores_earned)
			active_blocks += float(s.stats.blocks_broken)
			active_veins += float(s.stats.veins_broken)
			active_bosses += float(s.stats.bosses_defeated)
			strike_shards += float(s.stats.total_shards_earned) - logic.extractor_pps(base) * seconds
		var n := float(seed_count)
		active_shards /= n
		active_research /= n
		active_cores /= n
		active_blocks /= n
		strike_shards /= n
		active_veins /= n
		active_bosses /= n
		_check(_near(om, 1.0), "config %d : référence hors-ligne sans bonus hors-ligne" % cfg_idx)
		var exp_shards := rate_shards * seconds
		var exp_research := (rate_research - flat_research_rate) * seconds
		var exp_cores := rate_cores * seconds
		var exp_blocks: float = logic._auto_break_rates(base).breaks_s * seconds
		var exp_strikes: float = float(shard_parts.strikes) * seconds
		var rs := active_shards / maxf(1.0, exp_shards)
		var rr := active_research / maxf(1.0, exp_research)
		var rcr := active_cores / maxf(1.0, exp_cores)
		var rbl := active_blocks / maxf(1.0, exp_blocks)
		var rsf := strike_shards / maxf(1.0, exp_strikes)
		print("  (info) cohérence %d : blocs %.1f / %.1f attendus, éclats ×%.2f (frappes ×%.2f, extracteur %.0f %% du hors-ligne), savoir ×%.2f, noyaux %.2f / %.2f (×%.2f), veines %.2f, gardiens %.2f (%d × %.0f s)" % [cfg_idx, active_blocks, exp_blocks, rs, rsf, 100.0 * float(shard_parts.extractor) / maxf(1.0, float(shard_parts.total)), rr, active_cores, exp_cores, rcr, active_veins, active_bosses, seed_count, seconds])
		_check(active_shards > 0.0 and exp_shards > 0.0 and rs >= 0.90 and rs <= 1.08, "config %d : éclats actifs proches de l'estimation hors-ligne" % cfg_idx)
		_check(strike_shards > 0.0 and exp_strikes > 0.0 and rsf >= 0.86 and rsf <= 1.06, "config %d : éclats de frappes proches du modèle automatique" % cfg_idx)
		_check(active_research > 0.0 and exp_research > 0.0 and rr >= 0.94 and rr <= 1.06, "config %d : Savoir actif proche du hors-ligne" % cfg_idx)
		# Les Noyaux sont des gains discrets et rares sur 600 s : on tolère l'arrondi entier inévitable.
		_check(active_cores > 0.0 and exp_cores > 0.0 and absf(active_cores - exp_cores) <= maxf(2.5, 0.15 * exp_cores), "config %d : Noyaux actifs proches du hors-ligne" % cfg_idx)
		_check(active_blocks > 0.0 and exp_blocks > 0.0 and rbl >= 0.94 and rbl <= 1.06, "config %d : rythme de fracture proche du hors-ligne" % cfg_idx)
	# Jade : la régénération de phase 2 dépend du DPS automatique et les frappes
	# touchent un mélange de filons plus riche que les fractures (gardiens, veines).
	var jade_regen: float = logic._boss_regen_hp_multiplier(jade_ref)
	var weak_jade: Dictionary = jade_ref.duplicate(true)
	weak_jade.machines["drill"] = 1
	weak_jade.upgrades["sentinel"] = 0
	var weak_regen: float = logic._boss_regen_hp_multiplier(weak_jade)
	_check(jade_regen > 1.0 and jade_regen < 1.15 and weak_regen > jade_regen + 0.1, "Jade : régénération de phase 2 modélisée selon le DPS automatique")
	var jade_rates: Dictionary = logic._auto_break_rates(jade_ref)
	_check(float(jade_rates.sentinel_hit_reward) > float(jade_rates.reward_mult) and float(jade_rates.drill_hit_reward) > float(jade_rates.reward_mult), "Jade : mélange de récompenses des frappes distinct de celui des fractures")
	var faille_ref: Dictionary = jade_ref.duplicate(true)
	faille_ref.current_biome = 5
	faille_ref.current_depth = 0
	var faille_phase: float = logic._boss_auto_phase_multiplier(faille_ref)
	var faille_hp: float = logic._boss_auto_hp_multiplier(faille_ref)
	_check(faille_phase > 1.05 and faille_hp > faille_phase + 0.005, "Faille : régénération de phase finale ajoutée au facteur de gardien")


func _test_v3_migration() -> void:
	print("• V3 : migration v1/v2 → v3")
	var ore_id := String(GameData.ORES[0].id)
	var rare_id := ""
	for o in GameData.ORES:
		if bool(o.rare):
			rare_id = String(o.id)
			break
	var v2 := {
		"version": 2, "shards": 777, "crystals": 12, "stardust": 4, "research": 50, "cores": 6,
		"upgrades": {"pickaxe": 4, "resonance": 2}, "machines": {"drill": 3, "reactor": 2},
		"techs": {"frappe": 2}, "seals": {"eveil_faille": 1}, "relics": {"plume": 2},
		"collection": {ore_id: 3, rare_id: 1}, "collection_completed": {},
		"biomes_unlocked": [true, true, false, false, false, true],
		"depths_unlocked": [[true, true, false], [true, false, false], [true, false, false], [true, false, false], [true, false, false], [true, false, false]],
		"stats": {"blocks_broken": 321, "prestiges": 2}
	}
	var s: Dictionary = logic.sanitize_state(v2)
	_check(int(s.version) == 4 and int(s.shards) == 777 and int(s.crystals) == 12 and logic.upgrade_level(s, "pickaxe") == 4, "v2 → v4 : version et ressources conservées")
	_check(logic.machine_level(s, "drill") == 3 and logic.tech_level(s, "frappe") == 2 and logic.seal_level(s, "eveil_faille") == 1 and logic.relic_level(s, "plume") == 2, "v2 → v3 : machines, technologies, sceaux et reliques conservés")
	_check(int(s.collection.get(ore_id, 0)) == 3 and int(s.collection.get(rare_id, 0)) == 1 and int(s.stats.blocks_broken) == 321 and int(s.stats.prestiges) == 2, "v2 → v3 : Codex et statistiques conservés")
	_check(s.ore_stock.is_empty() and s.ore_mined.is_empty() and int(s.module_kits) == 0 and s.machine_modes.is_empty() and s.machine_modules.is_empty() and String(s.doctrine) == "" and int(logic.expedition_wins(s)) == 0 and logic.expedition_active(s).is_empty(), "v2 → v3 : nouveaux champs initialisés sans réinitialiser l'ancienne progression")
	_check(logic.biomes_owned(s) == 3 and logic.depth_unlocked(s, 0, 1) and logic.eternal_spec_level(s, "origine") == 0, "v2 → v3 : sanctuaires, profondeurs et spécialisations cohérents")
	var v1 := {"version": 1, "shards": 40, "upgrades": {"pickaxe": 2}, "collection": {}}
	var m1: Dictionary = logic.sanitize_state(v1)
	_check(int(m1.version) == 4 and int(m1.shards) == 40 and logic.upgrade_level(m1, "pickaxe") == 2 and String(m1.doctrine) == "" and m1.ore_stock.is_empty(), "v1 → v4 : ancienne sauvegarde chargée sans perte")
	var corrupted := {"version": 3, "ore_stock": {"inconnu": 5, ore_id: -4}, "module_kits": "abc", "doctrine": "xxx", "next_doctrine": 42, "machine_modes": {"drill": "hack"}, "machine_modules": {"drill": "oui", "inconnu": true}, "expeditions": {"wins": -5, "active": "bad"}, "eternal_specs": {"origine": "abc"}}
	var c: Dictionary = logic.sanitize_state(corrupted)
	_check(c.ore_stock.is_empty() and int(c.module_kits) == 0 and String(c.doctrine) == "" and String(c.next_doctrine) == "" and c.machine_modes.is_empty(), "sauvegarde V3 corrompue : valeurs invalides nettoyées")
	_check(not c.machine_modules.has("inconnu") and bool(c.machine_modules.get("drill", false)) and logic.expedition_wins(c) == 0 and logic.expedition_active(c).is_empty() and logic.eternal_spec_level(c, "origine") == 0, "sauvegarde V3 corrompue : aucune exception, valeurs bornées")
	var hostile := {"version": {"bad": 1}, "shards": {"x": 2}, "module_kits": [1], "last_seen": {"a": 1}, "eternal_specs": {"origine": {"a": 1}}, "ore_stock": {ore_id: [9]}, "assisted_prestige": {"threshold_pct": {"x": 1}}, "stats": {"blocks_broken": {"bad": 1}, "damage_dealt": "abc"}}
	var h: Dictionary = logic.sanitize_state(hostile)
	_check(int(h.version) == 4 and int(h.shards) == 0 and int(h.module_kits) == 0 and float(h.last_seen) == 0.0 and h.ore_stock.is_empty() and int(h.stats.blocks_broken) == 0 and float(h.stats.damage_dealt) == 0.0, "sauvegarde hostile (objets/listes aux places scalaires) : aucune exception, valeurs par défaut")
	_check(int(h.assisted_prestige.threshold_pct) == GameData.ASSISTED_PRESTIGE_DEFAULT_PCT and logic.eternal_spec_level(h, "origine") == 0, "champs imbriqués hostiles réparés")
	# Migration v3 → v4 : contrats absents initialisés à zéro et accumulateurs de production à zéro.
	_check(s.contracts is Dictionary and String(s.contracts.active) == "" and s.contracts.progress.is_empty() and s.contracts.tiers.is_empty() and int(s.stats.contracts_claimed) == 0, "v2 → v4 : contrats initialisés sans toucher aux acquis")
	_check(_near(float(s.extractor_acc), 0.0) and _near(float(s.drone_acc), 0.0) and _near(float(s.refinery_acc), 0.0), "v2 → v4 : accumulateurs de production continue initialisés")
	var v3 := {"version": 3, "shards": 321, "research": 22, "cores": 3, "machines": {"drill": 2, "extractor": 1}, "contracts": "corrompu"}
	var m3: Dictionary = logic.sanitize_state(v3)
	_check(int(m3.version) == 4 and int(m3.shards) == 321 and int(m3.research) == 22 and int(m3.cores) == 3 and logic.machine_level(m3, "extractor") == 1, "v3 → v4 : ressources et machines conservées")
	_check(m3.contracts is Dictionary and String(m3.contracts.active) == "" and m3.contracts.progress.is_empty() and m3.contracts.tiers.is_empty(), "v3 → v4 : contrats corrompus remplacés par un état vide")
	var bad_contracts: Dictionary = logic.sanitize_state({"version": 4, "contracts": {"active": "inconnu", "progress": {"veines": -9, "inconnu": 50, "gardien": 4.0e30}, "tiers": {"veines": "abc", "gardien": 99, "inconnu": 3}}})
	_check(String(bad_contracts.contracts.active) == "" and not bad_contracts.contracts.progress.has("veines") and not bad_contracts.contracts.progress.has("inconnu") and int(bad_contracts.contracts.progress.get("gardien", 0)) == int(GameData.MAX_ECONOMY_VALUE), "contrats corrompus : contrat inconnu retiré, progression bornée à MAX")
	_check(int(bad_contracts.contracts.tiers.get("gardien", 0)) == GameData.CONTRACT_MAX_TIERS and not bad_contracts.contracts.tiers.has("veines") and not bad_contracts.contracts.tiers.has("inconnu"), "contrats corrompus : paliers bornés au maximum")
	var locked_active_contract: Dictionary = logic.sanitize_state({"version": 4, "contracts": {"active": "tri"}})
	_check(String(locked_active_contract.contracts.active) == "", "contrat principal verrouillé retiré au chargement")
	var maxed_active_contract: Dictionary = logic.sanitize_state({"version": 4, "machines": {"drill": 1}, "contracts": {"active": "veines", "tiers": {"veines": GameData.CONTRACT_MAX_TIERS}}})
	_check(String(maxed_active_contract.contracts.active) == "" and logic.contract_tier(maxed_active_contract, "veines") == GameData.CONTRACT_MAX_TIERS, "contrat principal maîtrisé retiré au chargement")
	var valid_active_contract: Dictionary = logic.sanitize_state({"version": 4, "machines": {"drill": 1}, "contracts": {"active": "veines", "tiers": {"veines": 2}}})
	_check(String(valid_active_contract.contracts.active) == "veines" and logic.contract_tier(valid_active_contract, "veines") == 2, "contrat principal valide conservé au chargement")
	var rec := _fresh(0.0)
	rec.stats.taps = 10
	rec.stats.blocks_broken = 5
	_check(logic.recommended_action(rec) != "Frappe le cristal pour commencer à miner.", "recommandation : pas de message débutant après plusieurs frappes")
	var stock_s := _fresh(0.0)
	stock_s.ore_stock[ore_id] = 12
	_check(logic.recommended_action(stock_s).contains("atelier"), "recommandation : recette d'atelier disponible signalée")


func _test_biome_mastery() -> void:
	print("• Maîtrise par biome")
	var s := _fresh(0.0)
	var m0: Dictionary = logic.mastery_info(s, 0)
	_check(int(m0.tier) == 0 and int(m0.points) == 0 and not bool(m0.claimable) and _near(float(m0.bonus_pct), 0.0) and not bool(logic.claim_biome_mastery(s, 0).get("ok", false)), "maîtrise initiale vide et non réclamable")
	var shards0: float = logic.shards_multiplier(s)
	var research0: int = logic.research_break_gain(s, 0, 0)
	s.biome_mastery[0].blocks = 20
	s.biome_mastery[0].bosses = 1
	var m1: Dictionary = logic.mastery_info(s, 0)
	_check(int(m1.points) == 40 and bool(m1.claimable) and int(m1.cores) == 2 and int(m1.crystals) == 2 and int(m1.research) == 40, "points de maîtrise (blocs + gardiens) et premier palier prêt")
	var c0 := int(s.crystals)
	var core0 := int(s.cores)
	var res0 := int(s.research)
	var claim: Dictionary = logic.claim_biome_mastery(s, 0)
	_check(bool(claim.ok) and int(claim.tier) == 1 and logic.mastery_tier(s, 0) == 1 and int(s.crystals) == c0 + 2 and int(s.cores) == core0 + 2 and int(s.research) == res0 + 40, "palier de maîtrise réclamé : récompenses créditées")
	_check(_near(logic.shards_multiplier(s), shards0 * 1.03) and int(logic.research_break_gain(s, 0, 0)) >= research0 and _near(float(logic.mastery_info(s, 0).bonus_pct), 3.0), "bonus de maîtrise : +3 % éclats et Savoir par palier")
	_check(not bool(logic.claim_biome_mastery(s, 0).get("ok", false)) and int(logic.mastery_info(s, 0).threshold) == 90, "palier suivant verrouillé avant le nouveau seuil")
	var ceiled: Dictionary = logic.mastery_info(s, 0)
	_check(int(ceiled.tier) == 1 and int(ceiled.threshold) == 90, "seuil du deuxième palier affiché")
	s.biomes_unlocked[1] = true
	s.biome_mastery[1] = {"blocks": int(DataScript.BIOME_MASTERY_THRESHOLDS[4]) + 5, "bosses": 0, "tier": 4}
	var m2: Dictionary = logic.mastery_info(s, 1)
	_check(bool(m2.claimable) and int(m2.cores) == 11 and int(m2.crystals) == 6 and logic.claim_biome_mastery(s, 1).ok and logic.mastery_tier(s, 1) == 5, "dernier palier d'un sanctuaire réclamé")
	var m3: Dictionary = logic.mastery_info(s, 1)
	_check(bool(m3.maxed) and not bool(m3.claimable) and _near(float(m3.bonus_pct), 15.0) and logic.total_mastery_tiers(s) == 6, "maîtrise maximale : +15 % et total des paliers")
	# Croissance réelle : briser un filon et un gardien alimente la maîtrise permanente.
	var g := _fresh(1000.0)
	g.block = logic._make_block(0, "normal", 0, 0, false, g)
	g.block.hp = 1.0
	logic.tap(g, 1000.0, rng)
	_check(int(g.biome_mastery[0].blocks) == 1 and int(g.biome_mastery[0].bosses) == 0, "briser un filon augmente la maîtrise du sanctuaire")
	g.block = logic._make_block(0, "boss", 1, 0, false, g)
	g.block.hp = 1.0
	logic.tap(g, 1001.0, rng)
	_check(int(g.biome_mastery[0].blocks) == 2 and int(g.biome_mastery[0].bosses) == 1, "vaincre un gardien ajoute des points de maîtrise")
	g.biome_mastery[0].blocks = 30
	logic.claim_biome_mastery(g, 0)
	g.run_shards_earned = logic.prestige_threshold(g)
	logic.prestige(g)
	_check(logic.mastery_tier(g, 0) == 1 and int(g.biome_mastery[0].blocks) == 30 and logic.biome_mastery_bonus(g, 0) > 1.0, "la maîtrise par biome est conservée à la Renaissance")
	var saved: Dictionary = logic.sanitize_state(JSON.parse_string(JSON.stringify(g)))
	_check(logic.mastery_tier(saved, 0) == 1 and int(saved.biome_mastery[0].bosses) == 1 and int(saved.biome_mastery[0].blocks) == 30, "maîtrise relue depuis la sauvegarde JSON")
	var hostile: Dictionary = logic.sanitize_state({"version": 3, "biome_mastery": [{"blocks": "bad", "bosses": -4, "tier": 99}, "bad", {}]})
	_check(int(hostile.biome_mastery[0].tier) == 5 and int(hostile.biome_mastery[0].blocks) == 0 and int(hostile.biome_mastery[0].bosses) == 0 and hostile.biome_mastery.size() == DataScript.BIOMES.size(), "maîtrise corrompue assainie et bornée")
	var v2: Dictionary = logic.sanitize_state({"version": 2, "shards": 50})
	_check(v2.biome_mastery.size() == DataScript.BIOMES.size() and logic.mastery_tier(v2, 0) == 0 and not logic.can_claim_any_mastery(v2), "maîtrise initialisée sur une sauvegarde v2")


func _test_eternal_challenges() -> void:
	print("• Défis éternels à modificateurs")
	var s := _fresh(0.0)
	var info0: Dictionary = logic.eternal_challenge_info(s, "fureur")
	_check(bool(info0.locked) and not bool(info0.claimable) and not logic.start_eternal_challenge(s, "fureur") and not bool(logic.claim_eternal_challenge(s).get("ok", false)), "défis éternels verrouillés avant l'Éveil de la Faille")
	s.seals["eveil_faille"] = 1
	s.biomes_unlocked[5] = true
	_check(DataScript.ETERNAL_CHALLENGES.size() >= 5 and logic.start_eternal_challenge(s, "fureur") and logic.eternal_challenge_active_id(s) == "fureur", "défi éternel lancé après l'Éveil de la Faille")
	_check(not logic.start_eternal_challenge(s, "chasse") and logic.eternal_challenge_active_id(s) == "fureur", "un seul défi éternel actif à la fois")
	_check(_near(logic.fever_duration(s), DataScript.FEVER_DURATION - 3.0) and _near(logic.etern_challenge_fever_gain_mult(s), 1.5), "modificateur Marée de Ruée : Ruée plus brève et jauge accélérée")
	var ev_f: Dictionary = {}
	for i in 3:
		s.fever_end = 0.0
		logic._trigger_fever(s, 100.0 + float(i), ev_f)
	var f_info: Dictionary = logic.eternal_challenge_info(s, "fureur")
	_check(int(f_info.value) == 3 and bool(f_info.claimable) and int(f_info.target) == 3, "objectif Marée de Ruée suivi et prêt")
	var core0 := int(s.cores)
	var res0 := int(s.research)
	var cry0 := int(s.crystals)
	var cr: Dictionary = logic.claim_eternal_challenge(s)
	_check(bool(cr.ok) and String(cr.id) == "fureur" and logic.eternal_challenge_active_id(s) == "" and int(s.cores) == core0 + 8 and int(s.research) == res0 + 200 and int(s.crystals) == cry0 + 1 and logic.eternal_challenge_rank(s, "fureur") == 1 and int(s.stats.eternal_challenges_done) == 1, "défi éternel réclamé : récompenses et rang suivant")
	var next_info: Dictionary = logic.eternal_challenge_info(s, "fureur")
	_check(int(next_info.rank) == 1 and int(next_info.target) == 6 and int(next_info.cores) == 13 and int(next_info.research) == 310 and int(next_info.crystals) == 2, "objectif et récompenses croissants au rang suivant")
	logic.start_eternal_challenge(s, "fureur")
	logic._eternal_challenge_add(s, "fevers", 1)
	_check(int(logic.eternal_challenge_info(s, "fureur").value) == 1 and logic.abandon_eternal_challenge(s) and logic.eternal_challenge_active_id(s) == "" and int(s.eternal_challenges.abandoned) == 1 and logic.eternal_challenge_rank(s, "fureur") == 1, "abandon d'un défi éternel sans perdre le rang")
	# Chasse aux gardiens : PV des gardiens +30 % et progression des gardiens.
	var c := _fresh(2000.0)
	c.seals["eveil_faille"] = 1
	c.biomes_unlocked[5] = true
	var neutral_boss: Dictionary = logic._make_block(0, "boss", 1, 0, false, c)
	logic.start_eternal_challenge(c, "chasse")
	var hunt_boss: Dictionary = logic._make_block(0, "boss", 1, 0, false, c)
	_check(_near(float(hunt_boss.max_hp), float(neutral_boss.max_hp) * 1.3), "modificateur Chasse aux gardiens : PV +30 %")
	c.block = hunt_boss
	c.block.hp = 1.0
	logic.tap(c, 2000.0, rng)
	_check(int(logic.eternal_challenge_info(c, "chasse").value) == 1, "gardiens vaincus comptés dans Chasse aux gardiens")
	# Serment de disette : capacité -20 %, éclats +25 %.
	var d := _fresh(3000.0)
	d.seals["eveil_faille"] = 1
	d.biomes_unlocked[5] = true
	d.machines["reactor"] = 10
	var cap_neutral: float = logic.power_capacity(d)
	var sh_neutral: float = logic.shards_multiplier(d)
	logic.start_eternal_challenge(d, "disette")
	_check(_near(logic.power_capacity(d), cap_neutral * 0.8) and _near(logic.shards_multiplier(d), sh_neutral * 1.25), "modificateur Serment de disette : capacité -20 % et éclats +25 %")
	var sh_before := int(d.shards)
	logic._add_shards(d, 1000)
	_check(int(d.shards) == sh_before + 1000 and int(logic.eternal_challenge_info(d, "disette").value) == 1000, "éclats gagnés comptés dans Serment de disette")
	logic.abandon_eternal_challenge(d)
	# Descente sans filet : armure +10 et butin +20 % en profondeur, comptage des blocs profonds.
	var p := _fresh(4000.0)
	p.seals["eveil_faille"] = 1
	p.biomes_unlocked[5] = true
	var deep_neutral: Dictionary = logic._make_block(0, "normal", 1, 1, false, p)
	logic.start_eternal_challenge(p, "profondeur")
	var deep_ch: Dictionary = logic._make_block(0, "normal", 1, 1, false, p)
	var shallow_ch: Dictionary = logic._make_block(0, "normal", 1, 0, false, p)
	_check(_near(float(deep_ch.armor), float(deep_neutral.armor) + 0.10) and _near(float(deep_ch.reward), float(deep_neutral.reward) * 1.2) and _near(float(shallow_ch.armor), 0.0), "modificateur Descente sans filet : armure +10 et butin +20 % en profondeur seulement")
	p.block = deep_ch
	p.block.hp = 1.0
	logic.tap(p, 4000.0, rng)
	_check(int(logic.eternal_challenge_info(p, "profondeur").value) == 1, "blocs des profondeurs comptés dans Descente sans filet")
	logic.abandon_eternal_challenge(p)
	# Odyssée de la Faille : récompenses +30 %, PV +20 %, progression à la victoire.
	var o := _fresh(5000.0)
	o.seals["eveil_faille"] = 1
	o.biomes_unlocked[5] = true
	var scale_neutral: float = logic.expedition_reward_scale(o, 0, {})
	var hp_neutral: float = float(logic._make_block(0, "normal", 1, 0, false, o).max_hp)
	logic.start_eternal_challenge(o, "odyssee")
	_check(_near(logic.expedition_reward_scale(o, 0, {}), scale_neutral * 1.3), "modificateur Odyssée : récompenses d'expédition +30 %")
	_check(logic.expedition_start(o, 0, 42), "expédition lancée pendant Odyssée")
	var steps := 0
	while not logic.expedition_active(o).is_empty() and steps < 200:
		steps += 1
		var act: Dictionary = logic.expedition_active(o)
		if String(act.phase) == "buff":
			logic.expedition_choose_buff(o, 0)
		else:
			logic.expedition_strike(o, rng, 0.0)
	_check(steps < 200 and logic.expedition_wins(o) == 1 and int(logic.eternal_challenge_info(o, "odyssee").value) == 1 and bool(logic.eternal_challenge_info(o, "odyssee").claimable), "expédition terminée comptée dans Odyssée de la Faille")
	# Récompense finale d'expédition avec Odyssée : le butin est supérieur à la même expédition sans défi.
	var o_neutral := _fresh(5000.0)
	o_neutral.seals["eveil_faille"] = 1
	o_neutral.biomes_unlocked[5] = true
	logic.expedition_start(o_neutral, 0, 42)
	var ns := 0
	while not logic.expedition_active(o_neutral).is_empty() and ns < 200:
		ns += 1
		var na: Dictionary = logic.expedition_active(o_neutral)
		if String(na.phase) == "buff":
			logic.expedition_choose_buff(o_neutral, 0)
		else:
			logic.expedition_strike(o_neutral, rng, 0.0)
	_check(int(o.research) > int(o_neutral.research) and steps > ns, "Odyssée : ennemis plus résistants et butin plus riche")
	var cl: Dictionary = logic.claim_eternal_challenge(o)
	_check(bool(cl.ok) and int(cl.crystals) == 2 and logic.eternal_challenge_rank(o, "odyssee") == 1, "Odyssée réclamée")
	# Sauvegarde, assainissement et conservation à la Renaissance.
	var saved: Dictionary = logic.sanitize_state(JSON.parse_string(JSON.stringify(c)))
	_check(String(saved.eternal_challenges.active.id) == "chasse" and int(saved.eternal_challenges.active.value) == 1, "défi éternel actif relu depuis la sauvegarde JSON")
	var hostile: Dictionary = logic.sanitize_state({"version": 3, "seals": {"eveil_faille": 1}, "eternal_challenges": {"active": {"id": "inconnu", "value": -9}, "ranks": {"fureur": 999, "chasse": "bad"}, "done": "x"}})
	_check(logic.eternal_challenge_active_id(hostile) == "" and logic.eternal_challenge_rank(hostile, "fureur") == DataScript.ETERNAL_CHALLENGE_MAX_RANK and logic.eternal_challenge_rank(hostile, "chasse") == 0 and int(hostile.eternal_challenges.done) == 0, "défis éternels corrompus assainis et bornés")
	var locked_active: Dictionary = logic.sanitize_state({"version": 3, "eternal_challenges": {"active": {"id": "chasse", "value": 2, "rank": 0}}})
	_check(logic.eternal_challenge_active_id(locked_active) == "", "défi actif effacé si l'Éveil de la Faille manque")
	var locked := _fresh(0.0)
	locked.eternal_challenges.active = {"id": "chasse", "value": 2.0, "rank": 0}
	locked.run_shards_earned = logic.prestige_threshold(locked)
	logic.prestige(locked)
	_check(logic.eternal_challenge_active_id(locked) == "chasse" and int(locked.eternal_challenges.active.value) == 2, "défi éternel actif conservé à la Renaissance")


func _test_balance_progression() -> void:
	print("• Équilibrage de la première session")
	# Simule un joueur qui tape 3 fois par seconde pendant 3 minutes et achète dès que possible.
	var s := _fresh(0.0)
	var t := 1000.0
	var buy_order := ["pickaxe", "pickaxe", "pickaxe", "sentinel", "pickaxe", "resonance", "pickaxe", "fortune", "sentinel", "pickaxe"]
	var buy_idx := 0
	var broke := 0
	for step in 540:
		t += 1.0 / 3.0
		var ev: Dictionary = logic.tap(s, t, rng)
		if ev.broke:
			broke += 1
		if buy_idx < buy_order.size():
			var id: String = buy_order[buy_idx]
			var cost: int = logic.get_upgrade_cost(s, id)
			if int(s.shards) >= cost:
				logic.buy_upgrade(s, id)
				buy_idx += 1
	print("  (info) blocs brisés en 3 min : %d, améliorations achetées : %d" % [int(s.stats.blocks_broken), buy_idx])
	_check(broke >= 5, "progression : au moins 5 filons brisés en 3 minutes")
	_check(int(s.stats.blocks_broken) <= 260, "progression : pas trop rapide")
	_check(buy_idx >= 4, "progression : plusieurs améliorations achetées")
	# Un joueur passif avec Sentinelle progresse.
	var s2 := _fresh(0.0)
	s2.upgrades.sentinel = 5
	s2.block.hp = 1.0e9
	var total_events := 0
	for i in 60:
		total_events += logic.tick_auto(s2, 5000.0 + float(i), rng, 1.0).size()
	_check(total_events >= 25, "la Sentinelle frappe régulièrement")
	_check(int(s2.shards) > 0, "la Sentinelle rapporte des éclats")


func _test_active_continuous_production() -> void:
	print("• V4 : production continue active et ventilation hors-ligne")
	# Extracteur seul : éclats en continu, sans événement de frappe, sans perte d'arrondi.
	var ex := _fresh(0.0)
	ex.machines["extractor"] = 2
	var pps: float = logic.extractor_pps(ex)
	var rng_sim := RandomNumberGenerator.new()
	rng_sim.seed = 4242
	var auto_events: Array = []
	for i in 2400:
		auto_events.append_array(logic.tick_auto(ex, 10.0 + float(i + 1) * 0.25, rng_sim, 0.25))
	var expected_shards := int(floor(pps * 600.0))
	_check(expected_shards > 0 and int(ex.shards) == expected_shards and int(ex.stats.total_shards_earned) == expected_shards and int(ex.run_shards_earned) == expected_shards, "active : l'Extracteur produit des éclats en continu, comptés dans les statistiques")
	_check(auto_events.is_empty(), "active : la production continue ne crée pas de fausse frappe")
	_check(float(ex.extractor_acc) >= 0.0 and float(ex.extractor_acc) < 1.0, "active : report fractionnaire de l'Extracteur borné")
	# Drones seuls : Savoir en continu (sans le forfait hors-ligne, réservé à l'absence).
	var dr := _fresh(0.0)
	dr.machines["drone"] = 2
	var rps: float = logic.drone_rps(dr)
	for i in 2400:
		logic.tick_auto(dr, 10.0 + float(i + 1) * 0.25, rng_sim, 0.25)
	var expected_research := int(floor(rps * 600.0))
	_check(expected_research > 0 and int(dr.research) == expected_research and int(dr.stats.research_earned) == expected_research, "active : les Drones produisent du Savoir en continu")
	_check(_near(logic.offline_research_s(dr), rps + float(logic.machine_level(dr, "drone")) * float(GameData.DRONE_OFFLINE_FLAT)), "hors-ligne : les Drones gardent leur forfait propre en plus du taux actif")
	# Raffinerie seule : Noyaux en continu.
	var rf := _fresh(0.0)
	rf.machines["refinery"] = 2
	var cps: float = logic.refinery_cps(rf)
	for i in 2400:
		logic.tick_auto(rf, 10.0 + float(i + 1) * 0.25, rng_sim, 0.25)
	var expected_cores := int(floor(cps * 600.0))
	_check(expected_cores >= 1 and int(rf.cores) == expected_cores and int(rf.stats.cores_earned) == expected_cores, "active : la Raffinerie produit des Noyaux en continu")
	# Sans automatisation, aucune production continue.
	var none := _fresh(0.0)
	logic.tick_auto(none, 10.0, rng_sim, 5.0)
	_check(int(none.shards) == 0 and int(none.research) == 0 and int(none.cores) == 0, "sans machine ni Sentinelle : aucune production")
	# Ventilation hors-ligne : les parts affichées sont exactes et additives.
	var off := _fresh(0.0)
	off.machines["extractor"] = 1
	off.machines["drone"] = 1
	off.machines["refinery"] = 1
	off.upgrades["sentinel"] = 3
	off.machines["reactor"] = 20
	var sp: Dictionary = logic.offline_shards_parts(off)
	_check(float(sp.strikes) > 0.0 and float(sp.extractor) > 0.0 and _near(float(sp.total), float(sp.strikes) + float(sp.extractor)) and _near(logic.offline_sps(off), float(sp.total)), "hors-ligne : éclats ventilés entre frappes et Extracteur")
	var rp: Dictionary = logic.offline_research_parts(off)
	_check(float(rp.drones) > 0.0 and float(rp.breaks) > 0.0 and float(rp.drones) > logic.drone_rps(off) and _near(logic.offline_research_s(off), float(rp.total)), "hors-ligne : Savoir ventilé entre Drones (forfait inclus) et fractures")
	var cp: Dictionary = logic.offline_cores_parts(off)
	_check(float(cp.refinery) > 0.0 and float(cp.breaks) > 0.0 and _near(logic.offline_cores_s(off), float(cp.total)), "hors-ligne : Noyaux ventilés entre Raffinerie et fractures")
	off.last_seen = 0.0
	var res: Dictionary = logic.apply_offline(off, 3600.0)
	var bd: Dictionary = res.breakdown
	_check(int(bd.shards_strikes) + int(bd.shards_extractor) == int(res.shards) and int(bd.shards_extractor) > 0 and int(bd.shards_strikes) > 0, "hors-ligne : ventilation des éclats cohérente avec le total")
	_check(int(bd.research_drones) + int(bd.research_breaks) == int(res.research) and int(bd.research_drones) > 0, "hors-ligne : ventilation du Savoir cohérente avec le total")
	_check(int(bd.cores_refinery) + int(bd.cores_breaks) == int(res.cores), "hors-ligne : ventilation des Noyaux cohérente avec le total")
	var empty: Dictionary = logic.apply_offline(_fresh(0.0), 60.0)
	_check(empty.breakdown is Dictionary and int(empty.shards) == 0 and int(empty.breakdown.shards_extractor) == 0, "hors-ligne : moins d'une minute, ventilation à zéro")


func _test_economy_caps() -> void:
	print("• V4 : plafonds économiques")
	var cap := int(DataScript.MAX_ECONOMY_VALUE)
	var s := _fresh(0.0)
	s.shards = cap - 5
	s.crystals = cap - 5
	s.stardust = cap - 5
	s.research = cap - 5
	s.cores = cap - 5
	s.run_shards_earned = cap - 5
	s.stats.total_shards_earned = cap - 5
	s.stats.crystals_earned = cap - 5
	s.stats.research_earned = cap - 5
	s.stats.cores_earned = cap - 5
	s.stats.stardust_earned = cap - 5
	logic._add_shards(s, 100)
	logic._add_crystals(s, 100)
	logic._add_stardust(s, 100)
	logic._add_research(s, 100)
	logic._add_cores(s, 100)
	_check(int(s.shards) == cap and int(s.crystals) == cap and int(s.stardust) == cap and int(s.research) == cap and int(s.cores) == cap, "ajouts de monnaies plafonnés à MAX_ECONOMY_VALUE")
	_check(int(s.run_shards_earned) == cap and int(s.stats.best_run_shards) == cap and int(s.stats.total_shards_earned) == cap and int(s.stats.crystals_earned) == cap and int(s.stats.research_earned) == cap and int(s.stats.cores_earned) == cap and int(s.stats.stardust_earned) == cap, "statistiques de gains plafonnées")
	logic._add_shards(s, cap)
	_check(int(s.shards) == cap and int(s.run_shards_earned) == cap, "second ajout massif : plafond stable, aucun débordement négatif")
	var neg := _fresh(0.0)
	logic._add_shards(neg, -50)
	logic._add_cores(neg, -1)
	_check(int(neg.shards) == 0 and int(neg.cores) == 0 and int(neg.stats.total_shards_earned) == 0, "ajouts négatifs ignorés")
	_check(logic._saturating_add(cap - 1, cap) == cap and logic._saturating_add(cap, cap) == cap and logic._capped_gain(1.0e300, 3600.0) == cap and logic._capped_value(1.0e300, true) == cap and logic._capped_value(INF) == cap, "helpers de plafonnement : valeurs extrêmes et infinies bornées")
	# Coûts croissants.
	var c := _fresh(0.0)
	c.upgrades["pickaxe"] = 9999
	_check(logic.get_upgrade_cost(c, "pickaxe") == cap, "coût d'amélioration extrême plafonné")
	var m := _fresh(0.0)
	m.machines["drill"] = 9999
	m.empire_scale = 1.0e12
	_check(logic.machine_cost(m, "drill") == cap, "coût de machine extrême plafonné")
	var t := _fresh(0.0)
	t.techs["frappe"] = 0
	_check(int(logic.tech_cost_info(t, "frappe").research) == 160 and int(logic.tech_cost_info(t, "frappe").cores) == 0, "coût de technologie normal inchangé")
	# Renaissance au plafond.
	var p := _fresh(0.0)
	p.stardust = cap
	p.stats.stardust_earned = cap
	p.stats.prestiges = 1
	p.run_shards_earned = logic.prestige_threshold(p)
	var reward: int = logic.prestige(p)
	_check(reward > 0 and int(p.stardust) == cap and int(p.stats.stardust_earned) == cap, "récompense de Renaissance plafonnée sans dépassement")
	p.stats.prestiges = 100000
	_check(logic.prestige_threshold(p) == cap and logic.prestige_reward(p) == 0, "seuil de Renaissance extrême plafonné")
	# Quête, rituel et raffinage au plafond.
	var q := _fresh(0.0)
	q.shards = cap
	q.crystals = cap
	q.daily.taps = 999999
	q.quests = {"date": TODAY, "ids": ["taps", "blocks", "fevers"], "claimed": [false, false, false]}
	_check(logic.is_quest_claimable(q, 0) and bool(logic.claim_quest(q, 0).ok) and int(q.shards) == cap and int(q.crystals) == cap, "récompense de quête plafonnée")
	var b := _fresh(0.0)
	b.shards = cap
	b.crystals = cap
	b.blessing = {"streak": 6, "last_date": YESTERDAY}
	_check(bool(logic.claim_blessing(b, TODAY, YESTERDAY).ok) and int(b.shards) == cap and int(b.crystals) == cap, "rituel du jour plafonné")
	var rs := _fresh(0.0)
	rs.shards = cap
	rs.ore_stock["aube_0_0"] = 100
	rs.ore_stock["aube_0_1"] = 100
	var rr: Dictionary = logic.refine(rs, "eclats")
	_check(bool(rr.ok) and int(rs.shards) == cap and logic.ore_category_stock(rs, "commun") < 200, "raffinage d'éclats plafonné, minerais bien consommés")
	# Butin hors-ligne au plafond.
	var full := _fresh(0.0)
	full.machines["extractor"] = 5
	full.machines["drone"] = 5
	full.machines["refinery"] = 5
	full.upgrades["sentinel"] = 5
	full.machines["reactor"] = 20
	full.shards = cap
	full.research = cap
	full.cores = cap
	full.last_seen = 0.0
	var off: Dictionary = logic.apply_offline(full, 3600.0)
	_check(int(off.shards) > 0 and int(full.shards) == cap and int(full.research) == cap and int(full.cores) == cap, "butin hors-ligne plafonné sans dépassement")
	# Sauvegarde corrompue : valeurs énormes, négatives ou textuelles.
	var raw := {"version": 3, "shards": 1.0e30, "crystals": -5, "stardust": 2.0e19, "research": 9.5e18, "cores": "999999999999999999999999999999", "run_shards_earned": 1.0e30, "upgrades": {"pickaxe": 1.0e30}, "stats": {"total_shards_earned": 1.0e30, "prestiges": 1.0e30, "blocks_broken": -4}}
	var san: Dictionary = logic.sanitize_state(raw)
	_check(int(san.shards) == cap and int(san.stardust) == cap and int(san.research) == cap and int(san.run_shards_earned) == cap, "sauvegarde corrompue : monnaies énormes plafonnées à MAX")
	_check(int(san.crystals) == 0 and int(san.cores) >= 0 and int(san.cores) <= cap, "sauvegarde corrompue : monnaie négative ou textuelle bornée sans exception")
	_check(int(san.stats.total_shards_earned) == cap and int(san.stats.prestiges) == 100000 and int(san.stats.blocks_broken) == 0 and logic.upgrade_level(san, "pickaxe") == 9999, "sauvegarde corrompue : statistiques, Renaissances et améliorations bornées")
	_check(logic.prestige_threshold(san) == cap, "seuil de Renaissance d'une sauvegarde extrême plafonné")
	var json_round: Dictionary = logic.sanitize_state(JSON.parse_string(JSON.stringify(san)))
	_check(int(json_round.shards) == cap and int(json_round.stats.prestiges) == 100000 and logic.prestige_threshold(json_round) == cap, "sauvegarde extrême relue après JSON sans débordement")


func _test_contracts() -> void:
	print("• V4 : contrats d'exploitation")
	var s := _fresh(0.0)
	_check(not logic.contracts_unlocked(s) and logic.contract_unlock_reason(s, "veines") != "" and not logic.set_active_contract(s, "veines"), "contrats verrouillés sans installation")
	s.machines["drill"] = 1
	_check(logic.contracts_unlocked(s) and logic.contract_unlock_reason(s, "veines") == "" and logic.contract_unlock_reason(s, "tri") != "" and logic.contract_unlock_reason(s, "faille") != "" and logic.contract_unlock_reason(s, "expedition") != "", "contrats de base ouverts avec la première machine, contrats spéciaux verrouillés")
	_check(logic.set_active_contract(s, "veines") and String(s.contracts.active) == "veines", "contrat principal sélectionné")
	_check(not logic.set_active_contract(s, "veines") and not logic.set_active_contract(s, "inconnu"), "contrat déjà principal ou inconnu refusé")
	var info0: Dictionary = logic.contract_info(s, "veines")
	_check(int(info0.target) == 4 and int(info0.progress) == 0 and not bool(info0.claimable) and bool(info0.active) and int(info0.crystals) == 3 and int(info0.research) == 30 and int(info0.ores.get("rare", 0)) == 1, "premier palier : cible, récompenses et minerais rares")
	# Seul le contrat principal progresse : veines d'abord, les autres restent en pause.
	s.block = logic._make_block(0, "vein", 1, 0)
	s.block.hp = 1.0
	logic.tap(s, 100.0, rng)
	_check(logic.contract_progress_raw(s, "veines") == 1, "briser une grande veine alimente le contrat principal")
	s.block = logic._make_block(0, "boss", 2, 0)
	s.block.hp = 1.0
	logic.tap(s, 101.0, rng)
	_check(logic.contract_progress_raw(s, "gardien") == 0, "contrat non principal : aucune progression")
	# Changer de contrat principal rend gardien actif, puis profondeur.
	_check(logic.set_active_contract(s, "gardien"), "passage au contrat Gardien")
	s.block = logic._make_block(0, "boss", 3, 0)
	s.block.hp = 1.0
	logic.tap(s, 102.0, rng)
	_check(logic.contract_progress_raw(s, "gardien") == 1 and logic.contract_progress_raw(s, "veines") == 1, "vaincre un gardien alimente le contrat principal sans toucher aux autres")
	s.depths_unlocked[0][1] = true
	s.current_depth = 1
	logic.set_active_contract(s, "profondeur")
	s.block = logic._make_block(0, "normal", 4, 1)
	s.block.hp = 1.0
	logic.tap(s, 103.0, rng)
	_check(logic.contract_progress_raw(s, "profondeur") == 1, "briser un filon en profondeur alimente Grands fonds quand il est principal")
	var before_faille: int = logic.contract_progress_raw(s, "faille")
	logic._contract_add(s, "faille", 1)
	_check(logic.contract_progress_raw(s, "faille") == before_faille, "contrat verrouillé : aucune progression")
	s.machines["conveyor"] = 1
	_check(logic.set_active_contract(s, "tri"), "passage au contrat Tri sélectif")
	logic.set_machine_mode(s, "conveyor", "rapide")
	s.block = logic._make_block(0, "golden", 5, 0)
	s.block.hp = 1.0
	logic.tap(s, 104.0, rng)
	_check(logic.contract_progress_raw(s, "tri") == 0, "mode Transport rapide : Tri sélectif ne progresse pas")
	logic.set_machine_mode(s, "conveyor", "tri")
	s.block = logic._make_block(0, "golden", 6, 0)
	s.block.hp = 1.0
	logic.tap(s, 105.0, rng)
	_check(logic.contract_progress_raw(s, "tri") == 1, "mode Tri actif : les filons précieux alimentent Tri sélectif")
	# Atelier : deux raffinages, contrat Fonderie actif.
	logic.set_active_contract(s, "atelier")
	s.ore_stock["aube_0_0"] = 100
	s.ore_stock["aube_0_1"] = 100
	_check(logic.refine(s, "eclats").ok and logic.refine(s, "eclats").ok and logic.contract_progress_raw(s, "atelier") == 2, "raffinages à l'atelier : contrat Fonderie alimenté")
	# Réclamation d'un palier : récompenses, palier suivant, excédent conservé.
	s.contracts.progress["veines"] = 4
	var cry0 := int(s.crystals)
	var res0 := int(s.research)
	var rare0: int = logic.ore_category_stock(s, "rare")
	var info1: Dictionary = logic.contract_info(s, "veines")
	_check(bool(info1.claimable), "palier prêt à être réclamé")
	var claim: Dictionary = logic.claim_contract(s, "veines")
	_check(bool(claim.ok) and int(claim.tier) == 0 and logic.contract_tier(s, "veines") == 1 and logic.contract_progress_raw(s, "veines") == 0 and int(s.stats.contracts_claimed) == 1, "palier réclamé : rang suivant et compteur")
	_check(int(s.crystals) == cry0 + 3 and int(s.research) == res0 + 30 and logic.ore_category_stock(s, "rare") == rare0 + 1, "récompenses du contrat créditées (cristaux, Savoir, minerais rares)")
	var next_info: Dictionary = logic.contract_info(s, "veines")
	_check(int(next_info.target) > int(info1.target) and int(next_info.crystals) > int(info1.crystals) and int(next_info.research) > int(info1.research), "cible et récompenses croissantes au palier suivant")
	_check(not bool(logic.contract_info(s, "veines").claimable) and not bool(logic.claim_contract(s, "veines").ok), "palier suivant non réclamable sans progression")
	s.contracts.progress["veines"] = int(next_info.target) + 2
	_check(bool(logic.claim_contract(s, "veines").ok) and logic.contract_progress_raw(s, "veines") == 2, "excédent de progression conservé pour le palier suivant")
	# Kit de module au troisième palier du contrat Gardien (module_every = 3).
	s.contracts.tiers["gardien"] = 2
	s.contracts.progress["gardien"] = int(logic.contract_target(GameData.contract("gardien"), 2))
	var kits0 := int(s.module_kits)
	var g2: Dictionary = logic.contract_info(s, "gardien")
	_check(bool(g2.claimable) and int(g2.module_kits) == 1, "palier de contrat avec kit de module")
	_check(bool(logic.claim_contract(s, "gardien").ok) and int(s.module_kits) == kits0 + 1 and logic.contract_tier(s, "gardien") == 3, "kit de module crédité au palier")
	# Changer de contrat principal garde la progression.
	var prog_saved: int = logic.contract_progress_raw(s, "gardien")
	_check(logic.set_active_contract(s, "veines") and String(s.contracts.active) == "veines" and logic.contract_progress_raw(s, "gardien") == prog_saved, "changer de contrat principal conserve la progression")
	# Contrats de fin de partie : Faille et expéditions exigeantes.
	s.seals["eveil_faille"] = 1
	s.biomes_unlocked[5] = true
	s.current_biome = 5
	s.current_depth = 0
	_check(logic.contract_unlock_reason(s, "faille") == "" and logic.contract_unlock_reason(s, "expedition") == "", "Faille débloquée : contrats Faille et expéditions ouverts")
	_check(logic.set_active_contract(s, "faille"), "passage au contrat Faille")
	s.block = logic._make_block(5, "normal", 7, 0)
	s.block.hp = 1.0
	logic.tap(s, 106.0, rng)
	_check(logic.contract_progress_raw(s, "faille") == 1, "briser un filon dans la Faille alimente son contrat principal")
	_check(logic.set_active_contract(s, "expedition"), "passage au contrat Expéditions exigeantes")
	s.expeditions.wins = 0
	logic.expedition_start(s, 0, 12345)
	for i in 80:
		if logic.expedition_active(s).is_empty():
			break
		if String(logic.expedition_active(s).phase) == "buff":
			logic.expedition_choose_buff(s, 0)
		else:
			s.expeditions.active["hp"] = 1.0
			logic.expedition_strike(s, rng, 200.0)
	_check(logic.expedition_active(s).is_empty() and logic.expedition_wins(s) == 1 and logic.contract_progress_raw(s, "expedition") == 0, "expédition Exploration : le contrat exigeant ne progresse pas")
	s.expeditions.wins = 1
	logic.expedition_start(s, 1, 54321)
	for i in 120:
		if logic.expedition_active(s).is_empty():
			break
		if String(logic.expedition_active(s).phase) == "buff":
			logic.expedition_choose_buff(s, 0)
		else:
			s.expeditions.active["hp"] = 1.0
			logic.expedition_strike(s, rng, 300.0)
	_check(logic.expedition_active(s).is_empty() and logic.expedition_wins(s) == 2 and logic.contract_progress_raw(s, "expedition") == 1, "expédition Descente : le contrat Expéditions exigeantes progresse")
	var no_active := _fresh(0.0)
	no_active.machines["drill"] = 1
	_check(logic.recommended_action(no_active).contains("contrat principal"), "recommandation : choisir un contrat principal quand aucun n'est actif")
	logic.set_active_contract(no_active, "veines")
	_check(not logic.recommended_action(no_active).contains("contrat principal"), "recommandation : plus de rappel quand un contrat principal est actif")
	# Contrat maîtrisé : plus de progression ni de réclamation.
	s.contracts.tiers["gardien"] = GameData.CONTRACT_MAX_TIERS
	s.contracts.progress["gardien"] = 999999
	var maxed: Dictionary = logic.contract_info(s, "gardien")
	_check(bool(maxed.maxed) and not bool(maxed.claimable) and int(maxed.tier) == GameData.CONTRACT_MAX_TIERS and not bool(logic.claim_contract(s, "gardien").ok), "contrat maîtrisé : plus de palier ni de réclamation")
	# Recommandation contextuelle.
	var rec := _fresh(0.0)
	rec.machines["drill"] = 1
	rec.contracts.progress["gardien"] = 1
	_check(bool(logic.contract_info(rec, "gardien").claimable) and logic.recommended_action(rec).contains("contrat"), "recommandation : contrat prêt à être réclamé signalé")
	# Sauvegarde JSON et assainissement.
	var saved: Dictionary = logic.sanitize_state(JSON.parse_string(JSON.stringify(s)))
	_check(String(saved.contracts.active) == String(s.contracts.active) and logic.contract_tier(saved, "gardien") == GameData.CONTRACT_MAX_TIERS and logic.contract_progress_raw(saved, "expedition") == 1 and int(saved.stats.contracts_claimed) == int(s.stats.contracts_claimed), "contrats relus depuis la sauvegarde JSON")
	_check(not logic.claim_contract(rec, "veines").ok and int(rec.crystals) == 0, "contrat non prêt : réclamation refusée sans effet")


func _test_save_rotation() -> void:
	print("• Sauvegarde atomique, secours et hors-ligne")
	var dir := "user://block_miner_test_save"
	var base := ProjectSettings.globalize_path(dir)
	DirAccess.make_dir_recursive_absolute(base)
	for f in ["save.json", "save.bak", "save.tmp"]:
		var p := base.path_join(f)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var ok1: bool = GameScript.write_save_atomic(dir, "save.json", "save.bak", "save.tmp", "{\"a\":1}")
	_check(ok1 and FileAccess.file_exists(base.path_join("save.json")), "écriture initiale")
	_check(not FileAccess.file_exists(base.path_join("save.bak")), "pas de secours à la première écriture")
	var ok2: bool = GameScript.write_save_atomic(dir, "save.json", "save.bak", "save.tmp", "{\"a\":2}")
	_check(ok2, "deuxième écriture")
	var main_parsed = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("save.json")))
	var bak_parsed = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("save.bak")))
	_check(main_parsed is Dictionary and int(main_parsed.a) == 2, "sauvegarde principale à jour")
	_check(bak_parsed is Dictionary and int(bak_parsed.a) == 1, "secours = version précédente")
	# Sauvegarde principale corrompue : le chargement restaure le .bak.
	var wf := FileAccess.open(base.path_join("save.json"), FileAccess.WRITE)
	wf.store_string("[\"corrompu\"]")
	wf.close()
	var loaded: Dictionary = GameScript.read_save_with_backup(dir, "save.json", "save.bak")
	_check(bool(loaded.get("restored", false)) and int(loaded.get("data", {}).get("a", 0)) == 1, "secours restauré si principal corrompu")
	# Après restauration, une nouvelle écriture ne doit pas écraser le .bak valide par le fichier corrompu.
	var ok3: bool = GameScript.write_save_atomic(dir, "save.json", "save.bak", "save.tmp", "{\"a\":3}")
	_check(ok3, "écriture après restauration")
	var main3 = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("save.json")))
	var bak3 = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("save.bak")))
	_check(main3 is Dictionary and int(main3.a) == 3, "nouvelle sauvegarde principale valide")
	_check(bak3 is Dictionary and int(bak3.a) == 1, "secours valide conservé après restauration")
	# last_seen absent : aucun butin hors-ligne abusif.
	var s := _fresh(1000.0)
	s.upgrades.sentinel = 3
	s.last_seen = 0.0
	var raw: Dictionary = JSON.parse_string(JSON.stringify(s))
	raw.erase("last_seen")
	var prepared: Dictionary = GameScript.apply_loaded_state(raw, 5000.0, TODAY, YESTERDAY, logic)
	_check(int(prepared.offline.shards) == 0, "last_seen absent : pas de butin hors-ligne")
	_check(_near(float(prepared.state.last_seen), 5000.0), "last_seen réparé avant calcul hors-ligne")
	# last_seen valide il y a 2 h : butin hors-ligne normal.
	var s2 := _fresh(1000.0)
	s2.upgrades.sentinel = 3
	var t2 := 10000.0
	s2.last_seen = t2 - 7200.0
	var prepared2: Dictionary = GameScript.apply_loaded_state(JSON.parse_string(JSON.stringify(s2)), t2, TODAY, YESTERDAY, logic)
	_check(int(prepared2.offline.shards) > 0 and int(prepared2.offline.seconds) == 7200, "hors-ligne normal avec last_seen valide")
	for f in ["save.json", "save.bak", "save.tmp"]:
		var p := base.path_join(f)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	DirAccess.remove_absolute(base)
