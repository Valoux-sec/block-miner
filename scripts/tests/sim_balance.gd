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
	# Tableau lisible sur stderr pour ne pas polluer le JSON.
	var keys: Array = out.runs.keys()
	for k in keys:
		var r: Dictionary = out.runs[k]
		printerr("%-18s sim=%7.1fh prest=%2d first=%7.1fs biome=%d depth=%d techs=%2d mach=%2d forge=%2d defis=%2d puits=%2d savoir=%s noyaux=%s hors-ligne=%s" % [
			k, float(r.simulated_seconds) / 3600.0, int(r.prestiges), float(r.first_prestige_s),
			int(r.max_biome), int(r.max_depth), int(r.techs), int(r.machines),
			int(r.eternal_level), int(r.challenge_tier), int(r.stardust_well_level), str(r.research), str(r.cores), str(r.offline_shards)
		])
	print(JSON.stringify(out, "  "))
	quit(0)


func _new_profile_state(profile: String) -> Dictionary:
	var s: Dictionary = logic.new_state(0.0, TODAY, YESTERDAY)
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
	_observe(s, observe)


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
				_spend(s, profile, rec)
				rec.max_power_eff = minf(float(rec.max_power_eff), logic.power_efficiency(s))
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
