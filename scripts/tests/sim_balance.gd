extends SceneTree
## Simulateur d'équilibrage multi-profils (outil de développement).
## godot --headless --path . --script res://scripts/tests/sim_balance.gd
## Durées : 1 h, 24 h, 7 jours + cycles de Renaissance (3 renaissances max, 30 jours max).

const LogicScript = preload("res://scripts/game_logic.gd")
const TODAY := "2026-12-17"
const YESTERDAY := "2026-12-16"

const PROFILES := {
	"active": {"session": 1800.0, "taps": 3.0, "gap": 19800.0},
	"hybrid": {"session": 300.0, "taps": 2.0, "gap": 14100.0},
	"occasional": {"session": 240.0, "taps": 2.0, "gap": 42720.0},
	"idle": {"initial": 120.0, "initial_taps": 2.0, "session": 30.0, "taps": 0.0, "gap": 42470.0},
}

const DURATIONS := {"1h": 3600.0, "24h": 86400.0, "7d": 604800.0}
const PROFILE_DOCTRINES := {"active": "destructeur", "hybrid": "alchimiste", "occasional": "prospecteur", "idle": "industriel"}

var logic
var rng: RandomNumberGenerator


func _initialize() -> void:
	logic = LogicScript.new()
	var out := {"generated_for": TODAY, "runs": {}}
	var profiles := ["active", "hybrid", "occasional", "idle"]
	var quick := OS.get_environment("SIM_QUICK") == "1"
	var dur_keys := ["1h", "24h"] if quick else ["1h", "24h", "7d"]
	for pname in profiles:
		for dname in dur_keys:
			rng = RandomNumberGenerator.new()
			rng.seed = 20261217 + hash(pname) % 1000 + int(DURATIONS[dname])
			var rec: Dictionary = _simulate(pname, float(DURATIONS[dname]), 0)
			out.runs["%s_%s" % [pname, dname]] = rec
		if not quick:
			rng = RandomNumberGenerator.new()
			rng.seed = 20261217 + hash(pname) % 1000 + 999
			out.runs["%s_cycles" % pname] = _simulate(pname, 30.0 * 86400.0, 3)
	# Couche Monte-Carlo reproductible : 50 graines par profil sur 6 h (les runs longs restent déterministes).
	var seeds := 50
	var env_seeds := OS.get_environment("SIM_SEEDS")
	if env_seeds != "":
		seeds = int(env_seeds)
	elif quick:
		seeds = 0
	var mc_hours := 6.0
	var env_mc_hours := OS.get_environment("SIM_MC_HOURS")
	if env_mc_hours != "":
		mc_hours = float(env_mc_hours)
	if seeds > 0:
		var mc_out := {"seeds": seeds, "horizon_hours": mc_hours, "profiles": {}}
		for pname in profiles:
			var samples: Array = []
			for i in seeds:
				rng = RandomNumberGenerator.new()
				rng.seed = 20261218 + i * 7919 + absi(hash(pname)) % 100003
				samples.append(_simulate(pname, mc_hours * 3600.0, 0))
			var agg: Dictionary = _aggregate_samples(samples)
			mc_out.profiles[pname] = agg
			var m: Dictionary = agg.metrics
			printerr("MC %-10s n=%2d h=%.0f biome p10/p50/p90=%s/%s/%s depth=%s/%s/%s techs=%s/%s/%s collection=%s/%s/%s first_prestige p50=%s (%.0f%%) exp p50=%s blocage max p50=%ss sans achat p50=%ss" % [
				pname, seeds, mc_hours, str(m.max_biome.p10), str(m.max_biome.p50), str(m.max_biome.p90),
				str(m.max_depth.p10), str(m.max_depth.p50), str(m.max_depth.p90),
				str(m.techs.p10), str(m.techs.p50), str(m.techs.p90),
				str(m.collection.p10), str(m.collection.p50), str(m.collection.p90),
				str(m.first_prestige_s.p50), 100.0 * float(m.first_prestige_s.reached) / float(seeds),
				str(m.expeditions_done.p50), str(m.stall_max_s.p50), str(m.no_purchase_s.p50)
			])
			printerr("   contrats p10/p50/p90=%s/%s/%s  modules=%s/%s/%s  minerais raffinés=%s/%s/%s  hors-ligne éclats p50=%s" % [
				str(m.contracts_claimed.p10), str(m.contracts_claimed.p50), str(m.contracts_claimed.p90),
				str(m.modules_installed.p10), str(m.modules_installed.p50), str(m.modules_installed.p90),
				str(m.ores_refined.p10), str(m.ores_refined.p50), str(m.ores_refined.p90), str(m.offline_shards.p50)
			])
		out["multi_seed"] = mc_out
	# Tableau lisible sur stderr pour ne pas polluer le JSON.
	var keys: Array = out.runs.keys()
	for k in keys:
		var r: Dictionary = out.runs[k]
		printerr("%-18s sim=%7.1fh prest=%2d first=%7.1fs biome=%d depth=%d techs=%2d mach=%2d forge=%2d defis=%2d puits=%2d savoir=%s noyaux=%s hors-ligne=%s doc=%s exp=%d modules=%d blocage=%.0fs" % [
			k, float(r.simulated_seconds) / 3600.0, int(r.prestiges), float(r.first_prestige_s),
			int(r.max_biome), int(r.max_depth), int(r.techs), int(r.machines),
			int(r.eternal_level), int(r.challenge_tier), int(r.stardust_well_level), str(r.research), str(r.cores), str(r.offline_shards),
			str(r.doctrine), int(r.expeditions_done), int(r.modules_installed), float(r.stall_max_s)
		])
		if r.has("contracts_claimed"):
			printerr("    contrats=%d  minerais_raffines=%d  stock_minerais=%d  modes=%s" % [int(r.get("contracts_claimed", 0)), int(r.get("ores_refined", 0)), int(r.get("ore_stock_end", 0)), str(r.get("machine_modes", {}))])
	print(JSON.stringify(out, "  "))
	quit(0)


func _percentile(sorted_vals: Array, p: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx := clampi(int(round(float(sorted_vals.size() - 1) * p)), 0, sorted_vals.size() - 1)
	return float(sorted_vals[idx])


func _metric_stats(samples: Array, field: String, time_metric: bool = false) -> Dictionary:
	var vals: Array = []
	for sample in samples:
		var v := float((sample as Dictionary).get(field, -1.0))
		if time_metric and v < 0.0:
			continue
		vals.append(v)
	vals.sort()
	var mean := 0.0
	for v in vals:
		mean += float(v)
	if not vals.is_empty():
		mean /= float(vals.size())
	return {
		"n": vals.size(), "reached": vals.size(), "mean": snappedf(mean, 0.1),
		"p10": snappedf(_percentile(vals, 0.10), 0.1), "p25": snappedf(_percentile(vals, 0.25), 0.1),
		"p50": snappedf(_percentile(vals, 0.50), 0.1), "p75": snappedf(_percentile(vals, 0.75), 0.1),
		"p90": snappedf(_percentile(vals, 0.90), 0.1),
	}


func _aggregate_samples(samples: Array) -> Dictionary:
	var metrics := {}
	for field in ["max_biome", "max_depth", "collection", "techs", "machines", "prestiges", "research", "cores", "expeditions_done", "mastery_tiers", "eternal_challenges_done", "stall_max_s", "stall_total_s", "no_purchase_s", "offline_shards", "ores_refined", "modules_installed", "contracts_claimed"]:
		metrics[field] = _metric_stats(samples, field)
	for field in ["first_prestige_s", "first_biome_s", "first_depth_s"]:
		metrics[field] = _metric_stats(samples, field, true)
	return {"metrics": metrics}


func _new_profile_state(profile: String) -> Dictionary:
	var s: Dictionary = logic.new_state(0.0, TODAY, YESTERDAY)
	logic.choose_doctrine(s, String(PROFILE_DOCTRINES.get(profile, "")))
	return s


func _machine_priority(profile: String) -> Array:
	if profile == "active":
		return ["reactor", "drill", "extractor", "conveyor", "drone", "refinery"]
	if profile == "idle":
		return ["reactor", "extractor", "drill", "refinery", "drone", "conveyor"]
	return ["reactor", "drill", "extractor", "drone", "conveyor", "refinery"]


func _tech_priority(profile: String) -> Array:
	if profile == "active":
		return ["frappe", "precision", "triage", "cadence", "prospection", "veines", "elan", "profondeur", "fureur", "moteurs", "lien", "pompes", "reseau", "optimisation", "recyclage", "surcharge", "essaim", "execution", "autonomie", "singularite"]
	if profile == "idle":
		return ["moteurs", "reseau", "pompes", "optimisation", "recyclage", "essaim", "lien", "autonomie", "surcharge", "triage", "veines", "frappe", "prospection", "profondeur", "precision", "cadence", "fureur", "elan", "execution", "singularite"]
	return ["frappe", "moteurs", "triage", "reseau", "precision", "lien", "optimisation", "veines", "pompes", "prospection", "elan", "recyclage", "essaim", "autonomie", "surcharge", "fureur", "profondeur", "cadence", "execution", "singularite"]


func _constellation_priority(profile: String) -> Array:
	if profile == "idle":
		return ["heritage", "maree", "clarte", "ruee", "etoile", "puissance", "assistance"]
	return ["clarte", "puissance", "ruee", "heritage", "maree", "etoile", "assistance"]


func _seal_priority(profile: String) -> Array:
	if profile == "idle":
		return ["cartographie", "eveil_faille", "voie_automatisation", "memoire_empire", "voie_extraction", "voie_destruction"]
	if profile == "active":
		return ["cartographie", "eveil_faille", "voie_destruction", "voie_extraction", "memoire_empire", "voie_automatisation"]
	return ["cartographie", "eveil_faille", "voie_extraction", "voie_destruction", "memoire_empire", "voie_automatisation"]


func _spend(s: Dictionary, profile: String, observe: Dictionary) -> void:
	# 0. Chroniques, exploits, quêtes et affinage des reliques (un joueur réel les récupère).
	for def in GameData.MILESTONES:
		if logic.is_milestone_claimable(s, def):
			logic.claim_milestone(s, String(def.id))
	for def in GameData.ACHIEVEMENTS:
		if logic.is_achievement_claimable(s, def):
			logic.claim_achievement(s, String(def.id))
	for qi in 3:
		if logic.is_quest_claimable(s, qi):
			logic.claim_quest(s, qi)
	for ch_guard in 8:
		if not logic.is_challenge_claimable(s) or not bool(logic.claim_challenge(s).get("ok", false)):
			break
	# Maîtrise par biome : réclame les paliers atteints (récompenses et bonus permanents).
	for b in GameData.BIOMES.size():
		for _mg in 5:
			if not bool(logic.mastery_info(s, b).get("claimable", false)) or not bool(logic.claim_biome_mastery(s, b).get("ok", false)):
				break
	# Défis éternels : réclame le défi prêt, puis lance le premier défi non terminé.
	if logic.challenges_unlocked(s):
		if logic.can_claim_any_eternal_challenge(s):
			logic.claim_eternal_challenge(s)
		if logic.eternal_challenge_active(s).is_empty():
			for ec_def in GameData.ETERNAL_CHALLENGES:
				var ec_id := String(ec_def.id)
				if logic.eternal_challenge_rank(s, ec_id) < GameData.ETERNAL_CHALLENGE_MAX_RANK:
					logic.start_eternal_challenge(s, ec_id)
					break
	for def in GameData.RELICS:
		var rid := String(def.id)
		var refine_guard := 0
		while refine_guard < 5 and logic.refine_relic(s, rid):
			refine_guard += 1
	# 1. Sceaux prioritaires (poussière) : réserve d'abord pour Cartes éternelles puis Éveil de la Faille.
	var reserve_dust := 0
	for gate_id in ["cartographie", "eveil_faille"]:
		if logic.seal_level(s, gate_id) <= 0:
			var gate_cost: int = logic.seal_cost(s, gate_id)
			if gate_cost >= 0:
				var req_ok: bool = logic.seal_requirements_met(s, gate_id)
				var req_def := GameData.seal(gate_id)
				if req_ok and int(s.stardust) >= gate_cost:
					logic.buy_seal(s, gate_id)
				elif int(s.stats.prestiges) >= int(req_def.get("prestige_req", 0)) - 1:
					reserve_dust = gate_cost
			break
	for sid in _seal_priority(profile):
		var scost: int = logic.seal_cost(s, sid)
		if scost >= 0 and logic.can_buy_seal(s, sid) and int(s.stardust) - scost >= reserve_dust:
			logic.buy_seal(s, sid)
	for cid in _constellation_priority(profile):
		var ccost: int = logic.constellation_cost(s, cid)
		if ccost < 0:
			continue
		if int(s.stardust) - ccost >= reserve_dust:
			logic.buy_constellation(s, cid)
	# Puits de poussière stellaire : absorbe la poussière une fois sceaux et constellations complets.
	var well_guard := 0
	while well_guard < 8 and logic.buy_stardust_well(s):
		well_guard += 1
	# 2. Technologies (savoir + noyaux).
	for tid in _tech_priority(profile):
		var guard := 0
		while guard < 3 and logic.can_buy_tech(s, tid):
			if not logic.buy_tech(s, tid):
				break
			guard += 1
	# 3. Objectif de déblocage : le moins cher entre la prochaine profondeur du biome courant
	# et le prochain biome accessible.
	var goal := 0
	for unlock_pass in 2:
		var opt := _next_unlock(s)
		if opt.is_empty():
			goal = 0
			break
		var ocost := int(opt.cost)
		if int(s.shards) >= ocost:
			if String(opt.kind) == "depth":
				logic.unlock_depth(s, int(opt.biome), int(opt.depth))
			else:
				logic.unlock_biome(s, int(opt.biome))
		else:
			goal = ocost
			break
	var floor_keep := int(float(goal) * 0.5) if goal > 0 else 0
	# 4. Énergie : construire une centrale si l'efficacité chute.
	if logic.power_efficiency(s) < 0.999:
		var rcost: int = logic.machine_cost(s, "reactor")
		if rcost >= 0 and int(s.shards) >= rcost and (int(s.shards) - rcost >= floor_keep or profile != "active"):
			logic.buy_machine(s, "reactor")
	# 5. Machines : la moins chère disponible parmi les priorités (hors centrale si énergie suffisante).
	var m_order := _machine_priority(profile)
	for pass_i in 2:
		var best_id := ""
		var best_cost := 0
		for mid in m_order:
			if mid == "reactor" and logic.power_efficiency(s) >= 0.999:
				continue
			var mc: int = logic.machine_cost(s, mid)
			if mc < 0 or int(s.shards) < mc:
				continue
			if best_id == "" or mc < best_cost:
				best_id = mid
				best_cost = mc
		if best_id == "":
			break
		var allow := int(s.shards) - best_cost >= floor_keep
		if not allow and (profile != "active" and logic.machines_total(s) == 0 and best_cost <= 700):
			allow = true
		if not allow:
			break
		logic.buy_machine(s, best_id)
	# 6. Améliorations Forge.
	var sent_lvl: int = logic.upgrade_level(s, "sentinel")
	if sent_lvl == 0 and profile != "active":
		var scost: int = logic.get_upgrade_cost(s, "sentinel")
		if scost >= 0 and int(s.shards) >= scost:
			logic.buy_upgrade(s, "sentinel")
	var wants := ["pickaxe"]
	if profile == "idle":
		wants = ["sentinel", "sentinel", "pickaxe", "resonance", "sentinel", "pickaxe", "fortune"]
	elif profile == "active":
		wants = ["pickaxe", "sentinel", "pickaxe", "resonance", "pickaxe", "fortune", "pickaxe"]
	else:
		wants = ["pickaxe", "sentinel", "resonance", "pickaxe", "fortune", "sentinel"]
	for attempt in 4:
		var target := ""
		var up: int = logic.upgrade_level(s, "pickaxe")
		var us: int = logic.upgrade_level(s, "sentinel")
		var uf: int = logic.upgrade_level(s, "fortune")
		var ur: int = logic.upgrade_level(s, "resonance")
		if profile == "idle":
			if us <= up + 2:
				target = "sentinel"
			elif uf < us / 3:
				target = "fortune"
			elif ur < us / 3:
				target = "resonance"
			else:
				target = "pickaxe"
		elif profile == "active":
			if us < mini(14, 1 + up / 4):
				target = "sentinel"
			elif uf < mini(12, up / 5):
				target = "fortune"
			elif ur < mini(12, up / 5):
				target = "resonance"
			else:
				target = "pickaxe"
		else:
			if us < 1 + up / 3:
				target = "sentinel"
			elif uf < mini(10, up / 5):
				target = "fortune"
			elif ur < mini(10, up / 5):
				target = "resonance"
			else:
				target = "pickaxe"
		var cost: int = logic.get_upgrade_cost(s, target)
		if cost < 0 or int(s.shards) < cost:
			# Repli : prendre l'amélioration la moins chère parmi les 4.
			target = ""
			cost = 0
			for uid in ["pickaxe", "sentinel", "resonance", "fortune"]:
				var c2: int = logic.get_upgrade_cost(s, uid)
				if c2 >= 0 and (target == "" or c2 < cost):
					target = uid
					cost = c2
			if target == "" or int(s.shards) < cost:
				break
		var allow_u := int(s.shards) - cost >= floor_keep
		if not allow_u and (logic.upgrade_level(s, "sentinel") == 0 and target == "sentinel"):
			allow_u = true
		if not allow_u and cost <= int(float(goal) * 0.10):
			allow_u = true
		if not allow_u:
			break
		logic.buy_upgrade(s, target)
	# 7. Éternité : fondre les Noyaux et le Savoir excédentaires dans la Forge primordiale.
	var eternal_guard := 0
	while eternal_guard < 3 and logic.buy_eternal(s):
		eternal_guard += 1
	# 8. V3 : modes de machines, atelier, modules et spécialisations éternelles.
	_apply_profile_setup(s, profile, observe)
	# 9. V3 : une expédition résolue par demi-heure simulée une fois la Faille ouverte.
	_run_expedition_if_ready(s, profile, observe)
	# 10. V4 : contrat principal et réclamations des contrats terminés.
	_handle_contracts(s, profile, observe)
	_observe(s, observe)


func _handle_contracts(s: Dictionary, profile: String, observe: Dictionary) -> void:
	if not logic.contracts_unlocked(s):
		return
	var order := ["veines", "atelier", "profondeur", "gardien", "tri", "expedition", "faille"]
	if profile == "idle":
		order = ["atelier", "tri", "veines", "profondeur", "gardien", "expedition", "faille"]
	elif profile == "occasional":
		order = ["profondeur", "veines", "atelier", "gardien", "tri", "expedition", "faille"]
	var active := String((s.get("contracts", {}) as Dictionary).get("active", ""))
	var active_valid: bool = active != "" and logic.contract_unlock_reason(s, active) == "" and logic.contract_tier(s, active) < GameData.CONTRACT_MAX_TIERS
	if not active_valid:
		for cid in order:
			if logic.contract_unlock_reason(s, String(cid)) == "" and logic.contract_tier(s, String(cid)) < GameData.CONTRACT_MAX_TIERS:
				logic.set_active_contract(s, String(cid))
				break
	for def in GameData.CONTRACTS:
		var cid := String(def.id)
		var info: Dictionary = logic.contract_info(s, cid)
		if not bool(info.get("claimable", false)):
			continue
		var res: Dictionary = logic.claim_contract(s, cid)
		if bool(res.get("ok", false)):
			observe["contracts_claimed"] = int(observe.get("contracts_claimed", 0)) + 1


func _apply_profile_setup(s: Dictionary, profile: String, observe: Dictionary) -> void:
	# Modes de machines choisis selon le profil (coût d'opportunité réel).
	var modes := {
		"active": {"drill": "perforation", "extractor": "rendement", "conveyor": "rapide", "refinery": "noyaux", "drone": "recherche", "reactor": "capacite"},
		"hybrid": {"drill": "brise_armure", "extractor": "rendement", "conveyor": "optimisation", "refinery": "rendement", "drone": "recherche", "reactor": "capacite"},
		"occasional": {"drill": "brise_armure", "extractor": "rendement", "conveyor": "tri", "refinery": "rendement", "drone": "recherche", "reactor": "rendement"},
		"idle": {"drill": "brise_armure", "extractor": "rendement", "conveyor": "optimisation", "refinery": "noyaux", "drone": "recherche", "reactor": "rendement"},
	}
	var profile_modes: Dictionary = modes.get(profile, {})
	for mid in profile_modes.keys():
		if logic.machine_level(s, String(mid)) > 0 and logic.machine_mode(s, String(mid)) != String(profile_modes[mid]):
			logic.set_machine_mode(s, String(mid), String(profile_modes[mid]))
	# Atelier : assembler des modules dès que possible, puis les installer.
	var kit_goal := 1 + int(logic.machines_total(s)) / 2
	var craft_guard := 0
	while craft_guard < 2 and int(s.get("module_kits", 0)) < kit_goal and logic.can_refine(s, "module"):
		logic.refine(s, "module")
		craft_guard += 1
	for mid in ["drill", "extractor", "refinery", "drone", "conveyor", "reactor"]:
		if int(s.get("module_kits", 0)) > 0 and logic.machine_level(s, mid) > 0 and not logic.machine_has_module(s, mid):
			if logic.install_module(s, mid):
				observe["modules_installed"] = int(observe.get("modules_installed", 0)) + 1
	if logic.can_refine(s, "primordiale"):
		logic.refine(s, "primordiale")
	# Fonte du surplus de cristaux communs uniquement (pour ne pas assécher les modules).
	var refine_guard := 0
	while refine_guard < 2 and logic.can_refine(s, "eclats") and logic.ore_category_stock(s, "commun") >= 60:
		logic.refine(s, "eclats")
		refine_guard += 1
	# Spécialisations éternelles : achat seulement avec un excédent confortable.
	var spec_order := ["origine"]
	if profile == "active":
		spec_order = ["destruction", "origine", "exploration", "industrie"]
	elif profile == "idle":
		spec_order = ["industrie", "origine", "destruction", "exploration"]
	elif profile == "occasional":
		spec_order = ["exploration", "industrie", "origine", "destruction"]
	else:
		spec_order = ["origine", "exploration", "industrie", "destruction"]
	for sid in spec_order:
		if not logic.eternal_spec_unlocked(s, String(sid)) or not logic.can_buy_eternal_spec(s, String(sid)):
			continue
		var info: Dictionary = logic.eternal_spec_cost_info(s, String(sid))
		if int(s.research) >= int(info.research) * 3 and int(s.cores) >= int(info.cores) * 3:
			if logic.buy_eternal_spec(s, String(sid)):
				observe["specs_bought"] = int(observe.get("specs_bought", 0)) + 1
				break


func _run_expedition_if_ready(s: Dictionary, _profile: String, observe: Dictionary) -> void:
	if not logic.expeditions_unlocked(s):
		return
	if clock_now < float(observe.get("next_expedition_t", 0.0)):
		return
	if not logic.expedition_active(s).is_empty():
		return
	var diff_idx := 0
	for i in GameData.EXPEDITION_DIFFICULTIES.size():
		if logic.expedition_difficulty_unlocked(s, i):
			diff_idx = i
	var seed_value := 730000 + int(observe.get("expeditions_done", 0)) * 97 + int(clock_now) % 100000
	if not logic.expedition_start(s, diff_idx, seed_value):
		return
	var guard := 0
	while guard < 400 and not logic.expedition_active(s).is_empty():
		guard += 1
		var act: Dictionary = logic.expedition_active(s)
		if String(act.get("phase", "")) == "buff":
			logic.expedition_choose_buff(s, 0)
		else:
			logic.expedition_strike(s, rng, clock_now + 1.0)
	if logic.expedition_active(s).is_empty():
		observe["expeditions_done"] = int(observe.get("expeditions_done", 0)) + 1
	else:
		logic.expedition_abandon(s)
	observe["next_expedition_t"] = clock_now + 1800.0


func _has_affordable_action(s: Dictionary) -> bool:
	## Action d'achat ou d'objectif accessible immédiatement (hors simple raffinage).
	if logic.can_buy_any_upgrade(s) or logic.can_buy_any_machine(s) or logic.can_buy_any_tech(s) or logic.can_buy_eternal(s) or logic.can_claim_any_contract(s):
		return true
	if logic.can_unlock_any_biome(s):
		return true
	var b := int(s.current_biome)
	for d in range(1, GameData.depth_count(b)):
		if not logic.depth_unlocked(s, b, d):
			if logic.depth_unlock_cost(s, b, d) >= 0 and int(s.shards) >= logic.depth_unlock_cost(s, b, d):
				return true
			break
	for idx in range(1, GameData.BIOMES.size()):
		if bool(s.biomes_unlocked[idx]):
			continue
		var req := String(GameData.biome(idx).get("requires_seal", ""))
		if req == "" or logic.seal_level(s, req) > 0:
			if int(s.shards) >= int(GameData.biome(idx).unlock_cost):
				return true
		break
	return false


func _progress_sig(s: Dictionary) -> String:
	var parts: Array = [
		int(s.stats.prestiges), int(s.biomes_unlocked.count(true)), logic.depths_owned(s), logic.collection_count(s),
		logic.techs_total(s), logic.machines_total(s), logic.eternal_level(s), logic.challenge_tier(s),
		logic.stardust_well_level(s), logic.seals_owned_total(s), logic.relics_owned(s),
		logic.expedition_wins(s), int(s.module_kits), int(s.stats.ores_refined), int(s.stats.contracts_claimed),
		logic.total_mastery_tiers(s), int(s.stats.eternal_challenges_done), logic.eternal_challenge_rank(s, logic.eternal_challenge_active_id(s)) if logic.eternal_challenge_active_id(s) != "" else 0,
		logic.upgrade_level(s, "pickaxe") + logic.upgrade_level(s, "sentinel") + logic.upgrade_level(s, "resonance") + logic.upgrade_level(s, "fortune"),
	]
	for sid in ["origine", "destruction", "industrie", "exploration"]:
		parts.append(logic.eternal_spec_level(s, sid))
	for mid in ["drill", "extractor", "conveyor", "refinery", "drone", "reactor"]:
		parts.append(logic.machine_level(s, mid))
	var out_parts: Array = []
	for p in parts:
		out_parts.append(str(p))
	return "|".join(out_parts)


func _next_unlock(s: Dictionary) -> Dictionary:
	var best := {}
	var b := int(s.current_biome)
	for d in range(1, GameData.depth_count(b)):
		if not logic.depth_unlocked(s, b, d):
			var dcost: int = logic.depth_unlock_cost(s, b, d)
			if dcost >= 0:
				best = {"kind": "depth", "cost": dcost, "biome": b, "depth": d}
			break
	for idx in range(1, GameData.BIOMES.size()):
		if bool(s.biomes_unlocked[idx]):
			continue
		var req := String(GameData.biome(idx).get("requires_seal", ""))
		if req != "" and logic.seal_level(s, req) <= 0:
			continue
		var bcost := int(GameData.biome(idx).unlock_cost)
		if bcost > 0 and (best.is_empty() or bcost < int(best.cost)):
			best = {"kind": "biome", "cost": bcost, "biome": idx, "depth": 0}
		break
	return best


func _should_prestige(s: Dictionary) -> bool:
	if not logic.can_prestige(s):
		return false
	var opt := _next_unlock(s)
	if opt.is_empty():
		return true
	var horizon := int(logic.prestige_threshold(s)) * 2
	return int(opt.cost) > horizon


func _observe(s: Dictionary, rec: Dictionary) -> void:
	rec.max_biome = maxi(int(rec.max_biome), int(s.current_biome))
	rec.max_depth = maxi(int(rec.max_depth), int(s.current_depth))
	for b in GameData.BIOMES.size():
		if bool(s.biomes_unlocked[b]):
			var key := str(b)
			if not (rec.unlock_biome_times as Dictionary).has(key):
				(rec.unlock_biome_times as Dictionary)[key] = snappedf(float(clock_now), 0.1)
		for d in GameData.depth_count(b):
			if logic.depth_unlocked(s, b, d):
				var dkey := "%d:%d" % [b, d]
				if not (rec.unlock_depth_times as Dictionary).has(dkey):
					(rec.unlock_depth_times as Dictionary)[dkey] = snappedf(float(clock_now), 0.1)


var clock_now := 0.0


func _roll_day(s: Dictionary, day_idx: int) -> void:
	var today := TODAY if day_idx <= 0 else "J%d" % day_idx
	var yesterday := YESTERDAY if day_idx <= 0 else (TODAY if day_idx == 1 else "J%d" % (day_idx - 1))
	logic.ensure_daily(s, today, yesterday)
	var preview: Dictionary = logic.blessing_preview(s, today, yesterday)
	if bool(preview.get("claimable", false)):
		logic.claim_blessing(s, today, yesterday)


func _simulate(profile: String, duration: float, stop_at_prestiges: int) -> Dictionary:
	var s: Dictionary = _new_profile_state(profile)
	var cfg: Dictionary = PROFILES[profile]
	var rec := {
		"profile": profile, "target_seconds": duration, "simulated_seconds": 0.0,
		"taps": 0, "blocks": 0, "prestiges": 0, "prestige_times": [], "first_prestige_s": -1.0,
		"max_biome": 0, "max_depth": 0, "unlock_biome_times": {}, "unlock_depth_times": {},
		"session_seconds": 0.0, "offline_seconds": 0.0, "offline_shards": 0,
		"offline_research": 0, "offline_cores": 0, "max_power_eff": 1.0,
		"doctrine": String(PROFILE_DOCTRINES.get(profile, "")), "expeditions_done": 0, "next_expedition_t": 0.0,
		"modules_installed": 0, "specs_bought": 0, "ores_refined": 0,
		"stall_max_s": 0.0, "stall_total_s": 0.0, "no_purchase_s": 0.0, "contracts_claimed": 0,
	}
	var t := 1000.0
	clock_now = 0.0
	s.last_seen = t
	var end_t := t + duration
	var first_session := true
	var spend_acc := 0.0
	var session_seconds := 0.0
	while t < end_t - 0.001:
		# Pré-session : jour, achats, Renaissance si prête.
		clock_now = t - 1000.0
		_roll_day(s, int(clock_now / 86400.0))
		_spend(s, profile, rec)
		if _should_prestige(s):
			_do_prestige(s, rec)
		var session_len := float(cfg.session)
		var taps := float(cfg.taps)
		if first_session and profile == "idle":
			session_len = float(cfg.initial)
			taps = float(cfg.initial_taps)
		if profile == "active" and duration <= 3600.0:
			session_len = duration
			taps = 3.0
		first_session = false
		var sess_dur: float = minf(session_len, end_t - t)
		var dt := 1.0 / maxf(0.5, taps) if taps > 0.0 else 1.0
		var sess_steps := int(round(sess_dur / dt))
		var check_clock := clock_now
		var progress_sig := _progress_sig(s)
		var stall_acc := 0.0
		for step in sess_steps:
			t += dt
			session_seconds += dt
			clock_now = t - 1000.0
			rec.simulated_seconds = maxf(float(rec.simulated_seconds), t - 1000.0)
			if taps > 0.0:
				var ev: Dictionary = logic.tap(s, t, rng)
				rec.taps = int(rec.taps) + 1
				if bool(ev.get("broke", false)):
					rec.blocks = int(rec.blocks) + 1
			if logic.automation_active(s) or logic.needs_tick(s):
				logic.tick_auto(s, t, rng, dt)
			if _should_prestige(s):
				_do_prestige(s, rec)
			spend_acc += dt
			if spend_acc >= 0.75:
				spend_acc = 0.0
				var delta_check: float = clampf(clock_now - check_clock, 0.0, 3.0)
				check_clock = clock_now
				_spend(s, profile, rec)
				rec.max_power_eff = minf(float(rec.max_power_eff), logic.power_efficiency(s))
				var new_sig := _progress_sig(s)
				if new_sig != progress_sig:
					progress_sig = new_sig
					stall_acc = 0.0
				else:
					rec.stall_total_s = float(rec.stall_total_s) + delta_check
					stall_acc += delta_check
					if stall_acc > float(rec.stall_max_s):
						rec.stall_max_s = stall_acc
				if not _has_affordable_action(s):
					rec.no_purchase_s = float(rec.no_purchase_s) + delta_check
			if int(stop_at_prestiges) > 0 and int(rec.prestiges) >= int(stop_at_prestiges):
				break
		# Fin de session.
		_roll_day(s, int(clock_now / 86400.0))
		rec.max_power_eff = minf(float(rec.max_power_eff), logic.power_efficiency(s))
		_spend(s, profile, rec)
		if _should_prestige(s):
			_do_prestige(s, rec)
		if int(stop_at_prestiges) > 0 and int(rec.prestiges) >= int(stop_at_prestiges):
			break
		if t >= end_t - 0.001:
			break
		# Période hors-ligne (appli fermée) : gains réels via apply_offline.
		var gap: float = minf(float(cfg.gap), end_t - t)
		s.last_seen = t
		var t_new := t + gap
		var off: Dictionary = logic.apply_offline(s, t_new)
		t = t_new
		clock_now = t - 1000.0
		rec.simulated_seconds = maxf(float(rec.simulated_seconds), t - 1000.0)
		rec.offline_seconds = float(rec.offline_seconds) + float(off.get("seconds", 0))
		rec.offline_shards = int(rec.offline_shards) + int(off.get("shards", 0))
		rec.offline_research = int(rec.offline_research) + int(off.get("research", 0))
		rec.offline_cores = int(rec.offline_cores) + int(off.get("cores", 0))
		_observe(s, rec)
	rec.session_seconds = snappedf(session_seconds, 0.1)
	rec.simulated_seconds = snappedf(float(rec.simulated_seconds), 0.1)
	rec.offline_seconds = snappedf(float(rec.offline_seconds), 0.1)
	rec.max_power_eff = snappedf(float(rec.max_power_eff), 0.01)
	rec["shards_total_earned"] = int(s.stats.total_shards_earned)
	rec["shards_now"] = int(s.shards)
	rec["run_shards"] = int(s.run_shards_earned)
	rec["research"] = int(s.research)
	rec["cores"] = int(s.cores)
	rec["stardust"] = int(s.stardust)
	rec["collection"] = logic.collection_count(s)
	rec["collections_done"] = logic.collection_completed_count(s)
	rec["techs"] = logic.techs_total(s)
	rec["eternal_level"] = logic.eternal_level(s)
	rec["challenge_tier"] = logic.challenge_tier(s)
	rec["mastery_tiers"] = logic.total_mastery_tiers(s)
	rec["eternal_challenges_done"] = int(s.stats.eternal_challenges_done)
	rec["stardust_well_level"] = logic.stardust_well_level(s)
	rec["machines"] = logic.machines_total(s)
	rec["seals"] = logic.seals_owned_total(s)
	rec["relics"] = logic.relics_owned(s)
	rec["machines_levels"] = s.machines.duplicate()
	rec["upgrades"] = s.upgrades.duplicate()
	rec["biome_end"] = int(s.current_biome)
	rec["depth_end"] = int(s.current_depth)
	rec["offline_sps_end"] = snappedf(logic.offline_sps(s), 0.01)
	rec["pickaxe_damage_end"] = snappedf(logic.pickaxe_damage(s), 0.1)
	rec["cores_earned"] = int(s.stats.cores_earned)
	rec["research_earned"] = int(s.stats.research_earned)
	rec["legendary_bosses"] = int(s.stats.legendary_bosses)
	rec["seals_levels"] = s.seals.duplicate()
	rec["constellations"] = s.constellations.duplicate()
	rec["stardust_earned"] = int(s.stats.stardust_earned)
	rec["extractor_pps_end"] = snappedf(logic.extractor_pps(s), 0.01)
	rec["sentinel_dps_end"] = snappedf(logic.sentinel_dps(s), 0.01)
	rec["drill_dps_end"] = snappedf(logic.drill_dps(s), 0.01)
	rec["doctrine"] = String(s.get("doctrine", ""))
	rec["expeditions_done"] = int(rec.get("expeditions_done", 0))
	rec["expeditions_wins"] = logic.expedition_wins(s)
	rec["expeditions_unlocked"] = logic.expeditions_unlocked(s)
	rec["modules_installed"] = int(rec.get("modules_installed", 0))
	rec["specs_bought"] = int(rec.get("specs_bought", 0))
	rec["eternal_specs"] = s.eternal_specs.duplicate()
	rec["machine_modes"] = s.machine_modes.duplicate()
	rec["machine_modules"] = s.machine_modules.duplicate()
	rec["ores_refined"] = int(s.stats.ores_refined)
	rec["ore_stock_end"] = logic.ore_stock_total(s)
	rec["contracts_claimed"] = int(s.stats.contracts_claimed)
	rec["contracts_tiers"] = (s.contracts.tiers as Dictionary).duplicate()
	rec["contracts_active"] = String(s.contracts.active)
	rec["first_biome_s"] = snappedf(float((rec.unlock_biome_times as Dictionary).get("1", -1.0)), 0.1)
	rec["first_depth_s"] = snappedf(float((rec.unlock_depth_times as Dictionary).get("0:1", -1.0)), 0.1)
	rec["stall_max_s"] = snappedf(float(rec.get("stall_max_s", 0.0)), 0.1)
	rec["stall_total_s"] = snappedf(float(rec.get("stall_total_s", 0.0)), 0.1)
	rec["no_purchase_s"] = snappedf(float(rec.get("no_purchase_s", 0.0)), 0.1)
	rec["weak_points_hit"] = int(s.stats.weak_points_hit)
	rec.erase("next_expedition_t")
	return rec


func _do_prestige(s: Dictionary, rec: Dictionary) -> void:
	var elapsed := clock_now
	var reward: int = logic.prestige(s)
	if reward <= 0:
		return
	rec.prestiges = int(rec.prestiges) + 1
	(rec.prestige_times as Array).append(snappedf(elapsed, 0.1))
	if float(rec.first_prestige_s) < 0.0:
		rec.first_prestige_s = snappedf(elapsed, 0.1)
	s.last_seen = 1000.0 + clock_now
