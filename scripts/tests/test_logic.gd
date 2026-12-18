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
	_check(s.biomes_unlocked.size() == 5 and s.biomes_unlocked[0] and not s.biomes_unlocked[1], "un seul biome au départ")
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
	_check(s.biomes_unlocked == [true, false, false, false, false] and int(s.current_biome) == 0, "biomes remis à zéro")
	_check(logic.upgrade_level(s, "pickaxe") == 0 and logic.upgrade_level(s, "sentinel") == 0, "améliorations remises à zéro")
	_check(int(s.stats.prestiges) == 1 and int(s.stats.best_run_shards) >= DataScript.PRESTIGE_THRESHOLD, "statistiques de Renaissance")
	_check(s.block.hp > 0.0 and s.block.kind != "boss" and int(s.block.biome) == 0, "nouveau filon de départ")
	_check(_near(float(s.fever_end), 0.0) and int(s.combo) == 0, "Ruée et combo réinitialisés")
	# Héritage.
	s.constellations.heritage = 2
	s.run_shards_earned = DataScript.PRESTIGE_THRESHOLD * 5
	var r2: int = logic.prestige(s)
	_check(r2 == int(floor(3.0 * pow(5.0, 0.55))), "récompense croissante")
	_check(logic.upgrade_level(s, "pickaxe") == 6 and logic.upgrade_level(s, "sentinel") == 2, "Héritage offre des niveaux de départ")
	_check(int(s.stardust) == 3 + r2, "poussière cumulée")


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
	_check(p3.claimable and int(p3.streak) == 1 and int(p3.cycle_day) == 1, "série interrompue : retour au jour 1")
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
	s.biomes_unlocked = [true, true, true, true, false]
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
