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
	_test_balance_progression()

	print("\nRÉSULTAT LOGIQUE: %d réussis, %d échoués" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			push_error("Test échoué : " + f)
		quit(1)
	else:
		quit(0)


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
	_check(s.block.hp > 0.0 and s.block.kind != "boss" and int(s.block.biome) == 0, "nouveau filon de départ")
	_check(_near(float(s.fever_end), 0.0) and int(s.combo) == 0, "Ruée et combo réinitialisés")
	# Héritage.
	s.constellations.heritage = 2
	s.run_shards_earned = logic.prestige_threshold(s) * 5
	var r2: int = logic.prestige(s)
	_check(r2 == int(floor(3.0 * pow(5.0, 0.55))), "récompense croissante")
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
	_check(_near(logic.power_capacity(e), 25.0) and _near(logic.power_efficiency(e), 1.0), "centrales : énergie suffisante et efficacité 100 %")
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
	_check(int(s.version) == DataScript.SAVE_VERSION, "sauvegarde marquée version 2")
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
