class_name GameLogic
extends RefCounted
## Règles pures du jeu, sans dépendance à la scène ni au système de fichiers.
## Toutes les fonctions reçoivent un état (Dictionary) et un temps (secondes).

const RELIC_KEYS := ["plume", "graine", "boussole", "comete", "oeil", "primordial"]
const UPGRADE_KEYS := ["pickaxe", "resonance", "sentinel", "fortune"]
const MACHINE_KEYS := ["drill", "extractor", "conveyor", "refinery", "drone", "reactor"]
const BLOCK_KINDS_VALID := ["normal", "golden", "ore", "vein", "boss"]


# ---------------------------------------------------------------------------
# Création et normalisation de l'état
# ---------------------------------------------------------------------------

func _fresh_depths() -> Array:
	var out: Array = []
	for b in GameData.BIOMES.size():
		var row: Array = []
		for d in GameData.depth_count(b):
			row.append(d == 0)
		out.append(row)
	return out


func _fresh_machines() -> Dictionary:
	var out := {}
	for id in MACHINE_KEYS:
		out[id] = 0
	return out


func new_state(now: float = 0.0, today: String = "", yesterday: String = "") -> Dictionary:
	var s := {
		"version": GameData.SAVE_VERSION,
		"shards": 0,
		"crystals": 0,
		"stardust": 0,
		"research": 0,
		"cores": 0,
		"current_biome": 0,
		"current_depth": 0,
		"biomes_unlocked": [true, false, false, false, false, false],
		"depths_unlocked": _fresh_depths(),
		"per_biome": _fresh_per_biome(),
		"biome_mastery": _fresh_biome_mastery(),
		"block": _make_block(0, "normal", 0),
		"block_serial": 1,
		"upgrades": {"pickaxe": 0, "resonance": 0, "sentinel": 0, "fortune": 0},
		"machines": _fresh_machines(),
		"empire_scale": 1.0,
		"techs": {},
		"seals": {},
		"eternal_level": 0,
		"challenge_tier": 0,
		"eternal_challenges": {"active": {}, "ranks": {}, "done": 0, "abandoned": 0},
		"stardust_well_level": 0,
		"relics": {},
		"constellations": {"clarte": 0, "puissance": 0, "heritage": 0, "maree": 0, "etoile": 0, "ruee": 0, "assistance": 0},
		"assisted_prestige": {"enabled": false, "threshold_pct": GameData.ASSISTED_PRESTIGE_DEFAULT_PCT, "confirm": true},
		"doctrine": "",
		"next_doctrine": "",
		"eternal_specs": {"origine": 0, "destruction": 0, "industrie": 0, "exploration": 0},
		"ore_stock": {},
		"ore_mined": {},
		"module_kits": 0,
		"machine_modes": {},
		"machine_modules": {},
		"expeditions": {"wins": 0, "active": {}},
		"contracts": {"active": "", "progress": {}, "tiers": {}},
		"last_now": 0.0,
		"collection": {},
		"collection_completed": {},
		"milestones_claimed": {},
		"active_event": {"id": "", "ends_at": 0.0},
		"event_cooldown_until": 0.0,
		"combo": 0,
		"last_hit_time": -1000.0,
		"last_tap_time": -1000.0,
		"fever_meter": 0.0,
		"fever_end": 0.0,
		"auto_timer": 0.0,
		"drill_timer": 0.0,
		"extractor_acc": 0.0,
		"drone_acc": 0.0,
		"refinery_acc": 0.0,
		"run_shards_earned": 0,
		"stats": _fresh_stats(),
		"daily": _fresh_daily(""),
		"quests": {"date": "", "ids": [], "claimed": []},
		"blessing": {"streak": 0, "last_date": ""},
		"achievements_claimed": {},
		"settings": {"sfx": true, "music": true, "vibrations": true},
		"onboarding_step": 0,
		"onboarding_skipped": false,
		"hint_forge_seen": false,
		"hint_relic_seen": false,
		"last_seen": now,
		"created_at": now
	}
	if today != "":
		ensure_daily(s, today, yesterday)
	return s


func _fresh_per_biome() -> Array:
	var arr := []
	for i in GameData.BIOMES.size():
		arr.append({"blocks_broken": 0, "bosses": 0, "blocks_since_boss": 0})
	return arr


func _fresh_biome_mastery() -> Array:
	var arr := []
	for i in GameData.BIOMES.size():
		arr.append({"blocks": 0, "bosses": 0, "tier": 0})
	return arr


func _sanitize_eternal_challenges(raw) -> Dictionary:
	var out := {"active": {}, "ranks": {}, "done": 0, "abandoned": 0}
	if not (raw is Dictionary):
		return out
	var raw_ranks = raw.get("ranks", {})
	if raw_ranks is Dictionary:
		for def in GameData.ETERNAL_CHALLENGES:
			var id := String(def.id)
			var r := clampi(_safe_int(raw_ranks.get(id, 0)), 0, GameData.ETERNAL_CHALLENGE_MAX_RANK)
			if r > 0:
				out.ranks[id] = r
	out.done = maxi(0, _safe_int(raw.get("done", 0)))
	out.abandoned = maxi(0, _safe_int(raw.get("abandoned", 0)))
	var ra = raw.get("active", {})
	if ra is Dictionary:
		var aid := String(ra.get("id", ""))
		if not GameData.eternal_challenge(aid).is_empty():
			var base_rank := int(out.ranks.get(aid, 0))
			out.active = {
				"id": aid,
				"value": _safe_float(ra.get("value", 0.0), 0.0, 0.0, 1.0e18),
				"rank": clampi(_safe_int(ra.get("rank", base_rank), base_rank), 0, GameData.ETERNAL_CHALLENGE_MAX_RANK),
			}
	return out


func _sanitize_contracts(raw) -> Dictionary:
	## Migration v3 → v4 : les contrats absents démarrent à zéro sans toucher aux acquis.
	var out := {"active": "", "progress": {}, "tiers": {}}
	if not (raw is Dictionary):
		return out
	var active := String(raw.get("active", ""))
	if not GameData.contract(active).is_empty():
		out.active = active
	var raw_prog = raw.get("progress", {})
	var raw_tiers = raw.get("tiers", {})
	for def in GameData.CONTRACTS:
		var cid := String(def.id)
		if raw_prog is Dictionary:
			var p := clampi(_safe_int(raw_prog.get(cid, 0)), 0, GameData.MAX_ECONOMY_VALUE)
			if p > 0:
				out.progress[cid] = p
		if raw_tiers is Dictionary:
			var t := clampi(_safe_int(raw_tiers.get(cid, 0)), 0, GameData.CONTRACT_MAX_TIERS)
			if t > 0:
				out.tiers[cid] = t
	return out


func _fresh_stats() -> Dictionary:
	return {
		"taps": 0, "crits": 0, "blocks_broken": 0, "bosses_defeated": 0,
		"goldens": 0, "fevers_triggered": 0, "total_shards_earned": 0,
		"crystals_earned": 0, "prestiges": 0, "stardust_earned": 0,
		"upgrades_bought": 0, "quests_claimed": 0, "achievements_claimed": 0,
		"blessings_claimed": 0, "best_run_shards": 0, "damage_dealt": 0.0,
		"relics_found": 0, "ores_discovered": 0, "rare_blocks": 0, "veins_broken": 0,
		"events_experienced": 0, "machines_bought": 0, "techs_bought": 0,
		"cores_earned": 0, "research_earned": 0, "legendary_bosses": 0,
		"milestones_claimed": 0, "expeditions_started": 0, "expeditions_completed": 0,
		"ores_refined": 0, "specs_bought": 0, "weak_points_hit": 0, "doctrines_chosen": 0,
		"mastery_tiers_claimed": 0, "eternal_challenges_done": 0, "contracts_claimed": 0
	}


func _fresh_daily(date: String) -> Dictionary:
	return {"date": date, "taps": 0, "blocks": 0, "fevers": 0, "bosses": 0, "goldens": 0, "crits": 0, "rares": 0, "veins": 0}


func _safe_int(value, fallback: int = 0) -> int:
	if value is int:
		return int(value)
	if value is float:
		if not is_finite(value):
			return fallback
		# Un flottant hors de la plage des entiers 64 bits ne doit jamais déborder à la conversion.
		if value >= 9.0e18:
			return 9000000000000000000
		if value <= -9.0e18:
			return -9000000000000000000
		return int(value)
	if value is bool:
		return 1 if value else 0
	if value is String:
		# Conversion manuelle : is_valid_int()/int() écrivent une erreur moteur sur un texte hors plage 64 bits.
		var txt := String(value).strip_edges()
		var neg := txt.begins_with("-")
		var digits := txt.substr(1) if neg or txt.begins_with("+") else txt
		if digits == "" or digits.length() > 19:
			return fallback
		for i in digits.length():
			var ch := digits[i]
			if ch < "0" or ch > "9":
				return fallback
		if digits.length() == 19 and digits > "9223372036854775807":
			return -9000000000000000000 if neg else 9000000000000000000
		return int(txt)
	return fallback


func _saturating_add(current: int, amount: int) -> int:
	## Addition plafonnée à MAX_ECONOMY_VALUE : aucun débordement d'entier 64 bits possible.
	if amount <= 0:
		return clampi(current, 0, GameData.MAX_ECONOMY_VALUE)
	var base := clampi(current, 0, GameData.MAX_ECONOMY_VALUE)
	if base >= GameData.MAX_ECONOMY_VALUE:
		return int(GameData.MAX_ECONOMY_VALUE)
	var add := mini(amount, int(GameData.MAX_ECONOMY_VALUE))
	if add >= GameData.MAX_ECONOMY_VALUE - base:
		return int(GameData.MAX_ECONOMY_VALUE)
	return base + add


func _capped_gain(rate: float, seconds: float) -> int:
	## Convertit un taux × une durée en entier plafonné, sans conversion flottante hors plage.
	var raw := rate * seconds
	if not is_finite(raw) or raw >= float(GameData.MAX_ECONOMY_VALUE):
		return int(GameData.MAX_ECONOMY_VALUE)
	return maxi(0, int(floor(raw)))


func _safe_float(value, fallback: float = 0.0, lo: float = -1.0e18, hi: float = 1.0e18) -> float:
	if value == null or value is Dictionary or value is Array:
		return fallback
	if not (value is float or value is int or value is bool or value is String):
		return fallback
	if value is String and not String(value).is_valid_float():
		return fallback
	var v := float(value)
	if not is_finite(v):
		v = fallback
	return clampf(v, lo, hi)


func _as_bool(value, fallback: bool = false) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return value != 0
	if value is String:
		var s := String(value).to_lower()
		if s in ["true", "1", "oui", "yes", "on"]:
			return true
		if s in ["false", "0", "non", "no", "off"]:
			return false
	return fallback


func sanitize_state(raw: Dictionary) -> Dictionary:
	## Répare et complète une sauvegarde ancienne ou partiellement corrompue.
	## Migration v1 → v2 : les nouveaux champs (profondeurs, empire, technologies,
	## codex, événements) prennent leurs valeurs par défaut sans toucher aux acquis.
	var s := new_state()
	if raw.is_empty():
		return s
	var defaults: Dictionary = s
	var raw_version := _safe_int(raw.get("version", 1), 1)
	s.version = GameData.SAVE_VERSION

	s.shards = clampi(_safe_int(raw.get("shards", 0)), 0, GameData.MAX_ECONOMY_VALUE)
	s.crystals = clampi(_safe_int(raw.get("crystals", 0)), 0, GameData.MAX_ECONOMY_VALUE)
	s.stardust = clampi(_safe_int(raw.get("stardust", 0)), 0, GameData.MAX_ECONOMY_VALUE)
	s.research = clampi(_safe_int(raw.get("research", 0)), 0, GameData.MAX_ECONOMY_VALUE)
	s.cores = clampi(_safe_int(raw.get("cores", 0)), 0, GameData.MAX_ECONOMY_VALUE)
	s.current_biome = clampi(_safe_int(raw.get("current_biome", 0)), 0, GameData.BIOMES.size() - 1)
	s.run_shards_earned = clampi(_safe_int(raw.get("run_shards_earned", 0)), 0, GameData.MAX_ECONOMY_VALUE)
	s.block_serial = maxi(1, _safe_int(raw.get("block_serial", 1), 1))
	s.combo = clampi(_safe_int(raw.get("combo", 0)), 0, 9999)
	s.last_hit_time = _safe_float(raw.get("last_hit_time", -1000.0), -1000.0, -1.0e12, 1.0e12)
	s.last_tap_time = _safe_float(raw.get("last_tap_time", -1000.0), -1000.0, -1.0e12, 1.0e12)
	s.fever_meter = _safe_float(raw.get("fever_meter", 0.0), 0.0, 0.0, 100.0)
	s.fever_end = _safe_float(raw.get("fever_end", 0.0), 0.0, 0.0, 1.0e12)
	s.auto_timer = _safe_float(raw.get("auto_timer", 0.0), 0.0, 0.0, 100.0)
	s.drill_timer = _safe_float(raw.get("drill_timer", 0.0), 0.0, 0.0, 100.0)
	s.event_cooldown_until = _safe_float(raw.get("event_cooldown_until", 0.0), 0.0, 0.0, 1.0e12)
	s.last_seen = _safe_float(raw.get("last_seen", 0.0), 0.0, 0.0, 1.0e12)
	s.created_at = _safe_float(raw.get("created_at", 0.0), 0.0, 0.0, 1.0e12)
	s.last_now = _safe_float(raw.get("last_now", 0.0), 0.0, 0.0, 1.0e12)

	# V3 : doctrines, spécialisations éternelles, stock de minerais, modules et expéditions.
	var raw_doctrine := str(raw.get("doctrine", ""))
	s.doctrine = raw_doctrine if not GameData.doctrine(raw_doctrine).is_empty() else ""
	var raw_next_doctrine := str(raw.get("next_doctrine", s.doctrine))
	s.next_doctrine = raw_next_doctrine if not GameData.doctrine(raw_next_doctrine).is_empty() else s.doctrine
	var raw_specs: Dictionary = raw.get("eternal_specs", {}) if raw.get("eternal_specs", {}) is Dictionary else {}
	for def in GameData.ETERNAL_SPECS:
		s.eternal_specs[String(def.id)] = clampi(_safe_int(raw_specs.get(def.id, 0)), 0, int(def.max_level))
	var raw_stock: Dictionary = raw.get("ore_stock", {}) if raw.get("ore_stock", {}) is Dictionary else {}
	var raw_mined: Dictionary = raw.get("ore_mined", {}) if raw.get("ore_mined", {}) is Dictionary else {}
	for def in GameData.ORES:
		var oid := String(def.id)
		var q := clampi(_safe_int(raw_stock.get(oid, 0)), 0, 1000000000)
		if q > 0:
			s.ore_stock[oid] = q
		var mined := clampi(_safe_int(raw_mined.get(oid, 0)), 0, 1000000000)
		if mined > 0:
			s.ore_mined[oid] = mined
	s.module_kits = clampi(_safe_int(raw.get("module_kits", 0)), 0, 9999)
	var raw_modes: Dictionary = raw.get("machine_modes", {}) if raw.get("machine_modes", {}) is Dictionary else {}
	for mid in GameData.MACHINE_MODES.keys():
		var def := GameData.machine_mode_def(String(mid), String(raw_modes.get(mid, "")))
		if not def.is_empty():
			s.machine_modes[String(mid)] = String(def.id)
	var raw_modules: Dictionary = raw.get("machine_modules", {}) if raw.get("machine_modules", {}) is Dictionary else {}
	for mid in MACHINE_KEYS:
		if _as_bool(raw_modules.get(mid, false)):
			s.machine_modules[mid] = true
	s.expeditions = _sanitize_expeditions(raw.get("expeditions", {}))
	s.extractor_acc = clampf(_safe_float(raw.get("extractor_acc", 0.0), 0.0, 0.0, 1.0), 0.0, 0.999999)
	s.drone_acc = clampf(_safe_float(raw.get("drone_acc", 0.0), 0.0, 0.0, 1.0), 0.0, 0.999999)
	s.refinery_acc = clampf(_safe_float(raw.get("refinery_acc", 0.0), 0.0, 0.0, 1.0), 0.0, 0.999999)

	var raw_unlocked = raw.get("biomes_unlocked", [])
	if raw_unlocked is Array:
		for i in GameData.BIOMES.size():
			s.biomes_unlocked[i] = true if i == 0 else (_as_bool(raw_unlocked[i]) if i < raw_unlocked.size() else false)

	# Sceaux (avant de valider la Faille).
	var raw_seals: Dictionary = raw.get("seals", {}) if raw.get("seals", {}) is Dictionary else {}
	for def in GameData.SEALS:
		var lvl := clampi(_safe_int(raw_seals.get(def.id, 0)), 0, int(def.max_level))
		if lvl > 0:
			s.seals[def.id] = lvl
	if bool(s.biomes_unlocked[5]) and seal_level(s, "eveil_faille") <= 0:
		s.biomes_unlocked[5] = false

	# Profondeurs débloquées.
	for b in GameData.BIOMES.size():
		s.depths_unlocked[b][0] = true
		for d in range(1, GameData.depth_count(b)):
			s.depths_unlocked[b][d] = false
	var raw_depths = raw.get("depths_unlocked", [])
	if raw_depths is Array:
		for b in GameData.BIOMES.size():
			if b < raw_depths.size() and raw_depths[b] is Array:
				var row: Array = raw_depths[b]
				for d in range(1, GameData.depth_count(b)):
					var unlocked_prev := bool(s.depths_unlocked[b][d - 1])
					s.depths_unlocked[b][d] = unlocked_prev and bool(s.biomes_unlocked[b]) and d < row.size() and _as_bool(row[d])
	s.current_depth = clampi(_safe_int(raw.get("current_depth", 0)), 0, GameData.depth_count(s.current_biome) - 1)
	if not bool(s.depths_unlocked[s.current_biome][s.current_depth]):
		s.current_depth = 0

	var raw_pb = raw.get("per_biome", [])
	if raw_pb is Array:
		for i in GameData.BIOMES.size():
			if i < raw_pb.size() and raw_pb[i] is Dictionary:
				var d: Dictionary = raw_pb[i]
				s.per_biome[i] = {
					"blocks_broken": maxi(0, _safe_int(d.get("blocks_broken", 0))),
					"bosses": maxi(0, _safe_int(d.get("bosses", 0))),
					"blocks_since_boss": clampi(_safe_int(d.get("blocks_since_boss", 0)), 0, GameData.BOSS_EVERY)
				}

	if not bool(s.biomes_unlocked[s.current_biome]):
		s.current_biome = 0
		s.current_depth = 0

	# Maîtrise permanente des sanctuaires (absente des anciennes sauvegardes).
	var raw_bm = raw.get("biome_mastery", [])
	if raw_bm is Array:
		for i in GameData.BIOMES.size():
			if i < raw_bm.size() and raw_bm[i] is Dictionary:
				var md: Dictionary = raw_bm[i]
				s.biome_mastery[i] = {
					"blocks": maxi(0, _safe_int(md.get("blocks", 0))),
					"bosses": maxi(0, _safe_int(md.get("bosses", 0))),
					"tier": clampi(_safe_int(md.get("tier", 0)), 0, GameData.BIOME_MASTERY_MAX_TIER),
				}

	var raw_up: Dictionary = raw.get("upgrades", {}) if raw.get("upgrades", {}) is Dictionary else {}
	for id in UPGRADE_KEYS:
		s.upgrades[id] = clampi(_safe_int(raw_up.get(id, 0)), 0, 9999)

	var raw_machines: Dictionary = raw.get("machines", {}) if raw.get("machines", {}) is Dictionary else {}
	for id in MACHINE_KEYS:
		s.machines[id] = clampi(_safe_int(raw_machines.get(id, 0)), 0, 9999)

	# Contrats : assainis après les machines, sceaux et sanctuaires pour valider le contrat principal.
	s.contracts = _sanitize_contracts(raw.get("contracts", {}))
	if String(s.contracts.active) != "":
		var active_contract := String(s.contracts.active)
		if contract_unlock_reason(s, active_contract) != "" or contract_tier(s, active_contract) >= GameData.CONTRACT_MAX_TIERS:
			s.contracts.active = ""

	var raw_techs: Dictionary = raw.get("techs", {}) if raw.get("techs", {}) is Dictionary else {}
	for def in GameData.TECHS:
		var lvl := clampi(_safe_int(raw_techs.get(def.id, 0)), 0, int(def.max_level))
		if lvl > 0:
			s.techs[String(def.id)] = lvl

	# Éternité : absents des anciennes sauvegardes, ils démarrent à zéro.
	s.eternal_level = clampi(_safe_int(raw.get("eternal_level", 0)), 0, GameData.ETERNAL_MAX_LEVEL)
	s.challenge_tier = clampi(_safe_int(raw.get("challenge_tier", 0)), 0, GameData.CHALLENGE_MAX_TIER)
	s.eternal_challenges = _sanitize_eternal_challenges(raw.get("eternal_challenges", {}))
	if not challenges_unlocked(s):
		s.eternal_challenges.active = {}
	s.stardust_well_level = clampi(_safe_int(raw.get("stardust_well_level", 0)), 0, GameData.STARDUST_WELL_MAX_LEVEL)

	var raw_relics: Dictionary = raw.get("relics", {}) if raw.get("relics", {}) is Dictionary else {}
	s.relics = {}
	for id in RELIC_KEYS:
		var lvl := clampi(_safe_int(raw_relics.get(id, 0)), 0, GameData.RELIC_MAX_LEVEL)
		if lvl > 0:
			s.relics[id] = lvl

	var raw_const: Dictionary = raw.get("constellations", {}) if raw.get("constellations", {}) is Dictionary else {}
	for def in GameData.CONSTELLATIONS:
		s.constellations[def.id] = clampi(_safe_int(raw_const.get(def.id, 0)), 0, int(def.max_level))

	# Compatibilité : une sauvegarde antérieure à la Renaissance assistée qui avait
	# terminé les constellations historiques ou ouvert le puits reçoit Boucle maîtrisée.
	if not raw_const.has("assistance"):
		var legacy_const_maxed := true
		for def in GameData.CONSTELLATIONS:
			if String(def.id) == "assistance":
				continue
			if int(s.constellations[String(def.id)]) < int(def.max_level):
				legacy_const_maxed = false
				break
		var legacy_seals_maxed := true
		var raw_seals_legacy: Dictionary = raw.get("seals", {}) if raw.get("seals", {}) is Dictionary else {}
		for def in GameData.SEALS:
			if clampi(_safe_int(raw_seals_legacy.get(def.id, 0)), 0, int(def.max_level)) < int(def.max_level):
				legacy_seals_maxed = false
				break
		if int(s.stardust_well_level) > 0 or (legacy_const_maxed and legacy_seals_maxed):
			s.constellations["assistance"] = 1

	# Renaissance assistée : option de confort, désactivée si sa constellation manque.
	var raw_assist: Dictionary = raw.get("assisted_prestige", {}) if raw.get("assisted_prestige", {}) is Dictionary else {}
	s.assisted_prestige = {
		"enabled": _as_bool(raw_assist.get("enabled", false)) and constellation_level(s, "assistance") > 0,
		"threshold_pct": _snap_assisted_pct(_safe_int(raw_assist.get("threshold_pct", GameData.ASSISTED_PRESTIGE_DEFAULT_PCT), GameData.ASSISTED_PRESTIGE_DEFAULT_PCT)),
		"confirm": _as_bool(raw_assist.get("confirm", true), true),
	}

	# Codex des minerais.
	var raw_col: Dictionary = raw.get("collection", {}) if raw.get("collection", {}) is Dictionary else {}
	s.collection = {}
	for def in GameData.ORES:
		var count := maxi(0, _safe_int(raw_col.get(def.id, 0)))
		if count > 0:
			s.collection[String(def.id)] = count
	var raw_done: Dictionary = raw.get("collection_completed", {}) if raw.get("collection_completed", {}) is Dictionary else {}
	s.collection_completed = {}
	for key in raw_done.keys():
		var k := String(key)
		var parts := k.split(":")
		if parts.size() == 2 and _as_bool(raw_done[key]):
			if parts[0] == "b" and int(parts[1]) >= 0 and int(parts[1]) < GameData.BIOMES.size():
				s.collection_completed[k] = true
			elif parts[0].is_valid_int() and parts[1].is_valid_int():
				var b := int(parts[0])
				var d := int(parts[1])
				if b >= 0 and b < GameData.BIOMES.size() and d >= 0 and d < GameData.depth_count(b):
					s.collection_completed[k] = true

	var raw_mil: Dictionary = raw.get("milestones_claimed", {}) if raw.get("milestones_claimed", {}) is Dictionary else {}
	for def in GameData.MILESTONES:
		if _as_bool(raw_mil.get(def.id, false)):
			s.milestones_claimed[String(def.id)] = true

	var raw_event: Dictionary = raw.get("active_event", {}) if raw.get("active_event", {}) is Dictionary else {}
	var event_ends := _safe_float(raw_event.get("ends_at", 0.0), 0.0, 0.0, 1.0e12)
	if not GameData.event_def(String(raw_event.get("id", ""))).is_empty() and event_ends > 0.0:
		s.active_event = {"id": String(raw_event.id), "ends_at": event_ends}

	var raw_stats: Dictionary = raw.get("stats", {}) if raw.get("stats", {}) is Dictionary else {}
	for key in defaults.stats.keys():
		if key == "damage_dealt":
			s.stats[key] = _safe_float(raw_stats.get(key, 0.0), 0.0, 0.0, 1.0e18)
		else:
			s.stats[key] = clampi(_safe_int(raw_stats.get(key, 0)), 0, GameData.MAX_ECONOMY_VALUE)
	# Un compteur de Renaissances corrompu ne doit pas rendre les formules exponentielles infinies.
	s.stats.prestiges = clampi(int(s.stats.prestiges), 0, 100000)
	s.stats.ores_discovered = clampi(maxi(int(s.stats.ores_discovered), collection_count(s)), 0, GameData.MAX_ECONOMY_VALUE)

	# Onboarding progressif : une ancienne sauvegarde déjà avancée ne rejoue pas le guide.
	var inferred_onboarding := _infer_onboarding_step(s)
	var has_onboarding := raw.has("onboarding_step") or raw.has("onboarding_skipped")
	if has_onboarding:
		s.onboarding_step = clampi(_safe_int(raw.get("onboarding_step", inferred_onboarding), inferred_onboarding), 0, GameData.ONBOARDING_STEPS.size())
		s.onboarding_skipped = _as_bool(raw.get("onboarding_skipped", false), false)
		if inferred_onboarding > int(s.onboarding_step):
			s.onboarding_step = inferred_onboarding
	else:
		var legacy_tutorial_seen := _as_bool(raw.get("tutorial_seen", false))
		s.onboarding_step = GameData.ONBOARDING_STEPS.size() if legacy_tutorial_seen else inferred_onboarding
		s.onboarding_skipped = false
	# Indices : une ancienne sauvegarde déjà avancée ne doit pas les rejouer.
	var forge_hint_default := int(s.stats.blocks_broken) > 0
	s.hint_forge_seen = _as_bool(raw.get("hint_forge_seen", forge_hint_default), forge_hint_default)
	var relic_hint_default := relics_owned(s) > 0
	s.hint_relic_seen = _as_bool(raw.get("hint_relic_seen", relic_hint_default), relic_hint_default)

	var raw_daily: Dictionary = raw.get("daily", {}) if raw.get("daily", {}) is Dictionary else {}
	var daily := _fresh_daily(String(raw_daily.get("date", "")))
	for key in ["taps", "blocks", "fevers", "bosses", "goldens", "crits", "rares", "veins"]:
		daily[key] = maxi(0, _safe_int(raw_daily.get(key, 0)))
	s.daily = daily

	var raw_quests: Dictionary = raw.get("quests", {}) if raw.get("quests", {}) is Dictionary else {}
	var q_ids = raw_quests.get("ids", [])
	var q_claimed = raw_quests.get("claimed", [])
	var valid_quests: bool = q_ids is Array and q_ids.size() > 0 and q_claimed is Array and q_claimed.size() == q_ids.size()
	if valid_quests:
		for qid in q_ids:
			if GameData.quest(String(qid)).is_empty():
				valid_quests = false
				break
	if valid_quests:
		var claimed_arr := []
		for i in q_ids.size():
			claimed_arr.append(_as_bool(q_claimed[i]))
		s.quests = {"date": String(raw_quests.get("date", "")), "ids": q_ids.duplicate(), "claimed": claimed_arr}

	var raw_blessing: Dictionary = raw.get("blessing", {}) if raw.get("blessing", {}) is Dictionary else {}
	s.blessing = {
		"streak": maxi(0, _safe_int(raw_blessing.get("streak", 0))),
		"last_date": String(raw_blessing.get("last_date", ""))
	}

	var raw_ach: Dictionary = raw.get("achievements_claimed", {}) if raw.get("achievements_claimed", {}) is Dictionary else {}
	for def in GameData.ACHIEVEMENTS:
		if _as_bool(raw_ach.get(def.id, false)):
			s.achievements_claimed[def.id] = true

	var raw_settings: Dictionary = raw.get("settings", {}) if raw.get("settings", {}) is Dictionary else {}
	for key in ["sfx", "music", "vibrations"]:
		s.settings[key] = _as_bool(raw_settings.get(key, true), true)

	var raw_block = raw.get("block", null)
	var block_valid := raw_block is Dictionary
	if block_valid:
		var rb: Dictionary = raw_block
		var b_idx := int(rb.get("biome", -1))
		var d_idx := int(rb.get("depth", 0))
		var kind := String(rb.get("kind", ""))
		block_valid = b_idx >= 0 and b_idx < GameData.BIOMES.size() and bool(s.biomes_unlocked[b_idx]) \
			and d_idx >= 0 and d_idx < GameData.depth_count(b_idx) and bool(s.depths_unlocked[b_idx][d_idx]) \
			and BLOCK_KINDS_VALID.has(kind) and float(rb.get("max_hp", 0.0)) > 0.0
		if block_valid:
			var max_hp := float(rb.get("max_hp", 1.0))
			var cycle := clampi(int(rb.get("cycle", s.block_serial)), 0, 100000000)
			var fallback := _make_block(b_idx, kind, cycle, d_idx, _as_bool(rb.get("legendary", false)), s)
			var phases := maxi(1, int(rb.get("phases", fallback.phases)))
			if kind != "boss":
				phases = 0
			s.block = {
				"biome": b_idx,
				"depth": d_idx,
				"kind": kind,
				"name": String(rb.get("name", fallback.name)),
				"hp": clampf(float(rb.get("hp", max_hp)), 0.01, max_hp),
				"max_hp": max_hp,
				"reward": maxf(1.0, float(rb.get("reward", fallback.reward))),
				"cycle": cycle,
				"ore_id": String(rb.get("ore_id", fallback.ore_id)),
				"armor": clampf(float(rb.get("armor", fallback.armor)), 0.0, 0.75),
				"hits_taken": clampi(int(rb.get("hits_taken", 0)), 0, 9999),
				"phase": clampi(int(rb.get("phase", 0)), 0, maxi(0, phases - 1)),
				"phases": phases,
				"mechanic": String(rb.get("mechanic", fallback.mechanic)),
				"legendary": _as_bool(rb.get("legendary", false)) if kind == "boss" else false
			}
			if float(s.block.hp) <= 0.01:
				s.block = _make_block(s.current_biome, "normal", s.block_serial, s.current_depth, false, s)
			else:
				s.current_biome = int(s.block.biome)
				s.current_depth = int(s.block.depth)
	if not block_valid:
		s.block = _make_block(s.current_biome, "normal", s.block_serial, s.current_depth, false, s)
	# Échelle persistante de l'empire : le coût des machines suit la frontière atteinte.
	s.empire_scale = _safe_float(raw.get("empire_scale", 1.0), 1.0, 1.0, 1.0e12)
	if block_valid:
		s.current_biome = int(s.block.biome)
		s.current_depth = int(s.block.depth)
	s.empire_scale = maxf(float(s.empire_scale), float(GameData.biome(int(s.current_biome)).reward_mult) * float(GameData.depth_def(int(s.current_biome), int(s.current_depth)).reward_mult))
	if raw_version < GameData.SAVE_VERSION:
		pass
	return s


# ---------------------------------------------------------------------------
# Blocs et progression
# ---------------------------------------------------------------------------

func _make_block(biome_idx: int, kind: String, cycle: int, depth_idx: int = 0, legendary: bool = false, state: Dictionary = {}) -> Dictionary:
	var b := GameData.biome(biome_idx)
	var dep := GameData.depth_def(biome_idx, depth_idx)
	var hp := GameData.BASE_BLOCK_HP * float(b.hp_mult) * float(dep.hp_mult)
	var reward := GameData.BASE_BLOCK_REWARD * float(b.reward_mult) * float(dep.reward_mult)
	var kinds: Dictionary = GameData.BLOCK_KINDS
	var kdef: Dictionary = kinds.get(kind, kinds.normal)
	hp *= float(kdef.hp)
	reward *= float(kdef.reward)
	var block_name := ""
	var ore_id := ""
	var armor := float(dep.armor)
	var phases := 0
	var mechanic := ""
	var is_legendary := false
	var ores: Dictionary = GameData.ores_for_depth(biome_idx, depth_idx)
	var rare_id := String(ores.get("rare", ""))
	match kind:
		"boss":
			block_name = String(b.guardian_name)
			phases = maxi(1, int(b.get("boss_phases", 2)))
			mechanic = String(b.get("boss_mechanic", "voile"))
			armor = 0.0
			if legendary:
				is_legendary = true
				hp *= 1.6
				reward *= 2.5
				block_name = "Gardien légendaire · " + block_name
		"golden":
			block_name = "Filon doré"
			armor = maxf(armor, float(dep.armor) + 0.05)
		"ore":
			ore_id = rare_id
			var ore_def := GameData.ore(rare_id)
			block_name = String(ore_def.get("name", "Minerai rare"))
			armor = clampf(float(dep.armor) + 0.08, 0.0, 0.65)
		"vein":
			ore_id = rare_id
			var vein_def := GameData.ore(rare_id)
			block_name = "Grande veine · " + String(vein_def.get("name", "Minerai rare"))
			armor = clampf(float(dep.armor) + 0.05, 0.0, 0.65)
		_:
			var common: Array = ores.get("common", [])
			if not common.is_empty():
				ore_id = String(common[posmod(cycle, common.size())])
				var common_def := GameData.ore(ore_id)
				block_name = String(common_def.get("name", ""))
			if block_name == "":
				var names: Array = b.block_names
				block_name = String(names[posmod(cycle, names.size())])
	var active_ch := eternal_challenge_active_id(state) if not state.is_empty() else ""
	if active_ch == "profondeur" and depth_idx >= 1:
		reward *= 1.20
		if kind != "boss":
			armor = clampf(armor + 0.10, 0.0, 0.75)
	if active_ch == "chasse" and kind == "boss":
		hp *= 1.30
	return {
		"biome": biome_idx, "depth": clampi(depth_idx, 0, GameData.depth_count(biome_idx) - 1), "kind": kind, "name": block_name,
		"hp": hp, "max_hp": hp, "reward": reward, "cycle": cycle, "ore_id": ore_id,
		"armor": armor, "hits_taken": 0, "phase": 0, "phases": phases, "mechanic": mechanic, "legendary": is_legendary
	}


func _spawn_next(state: Dictionary, biome_idx: int, rng: RandomNumberGenerator, forced_kind: String = "", depth_idx: int = -1, now: float = -1.0) -> Dictionary:
	var pb: Dictionary = state.per_biome[biome_idx]
	var depth := int(state.current_depth) if depth_idx < 0 else clampi(depth_idx, 0, GameData.depth_count(biome_idx) - 1)
	var kind := forced_kind
	var legendary := false
	if kind == "":
		if int(pb.blocks_since_boss) >= GameData.BOSS_EVERY:
			kind = "boss"
			if rng != null and int(pb.bosses) >= 1 and int(state.stats.prestiges) >= 1 and rng.randf() < legendary_chance(state, depth):
				legendary = true
		elif rng != null:
			var roll := rng.randf()
			var vc := vein_chance(state, depth, now)
			var rc := rare_chance(state, depth, now)
			var gc := golden_chance(state)
			if roll < vc:
				kind = "vein"
			elif roll < vc + rc:
				kind = "ore"
			elif roll < vc + rc + gc:
				kind = "golden"
			else:
				kind = "normal"
		else:
			kind = "normal"
	var cycle := int(state.block_serial)
	state.block_serial = cycle + 1
	state.block = _make_block(biome_idx, kind, cycle, depth, legendary, state)
	return state.block


func normal_reward(state: Dictionary, biome_idx: int = -1, depth_idx: int = -1) -> float:
	var idx := int(state.current_biome) if biome_idx < 0 else biome_idx
	var dep_idx := int(state.current_depth) if depth_idx < 0 else depth_idx
	return GameData.BASE_BLOCK_REWARD * float(GameData.biome(idx).reward_mult) * float(GameData.depth_def(idx, dep_idx).reward_mult)


func normal_hp(state: Dictionary, biome_idx: int = -1, depth_idx: int = -1) -> float:
	var idx := int(state.current_biome) if biome_idx < 0 else biome_idx
	var dep_idx := int(state.current_depth) if depth_idx < 0 else depth_idx
	return GameData.BASE_BLOCK_HP * float(GameData.biome(idx).hp_mult) * float(GameData.depth_def(idx, dep_idx).hp_mult)


func zone_reward_multiplier(state: Dictionary, biome_idx: int = -1, depth_idx: int = -1) -> float:
	var idx := int(state.current_biome) if biome_idx < 0 else biome_idx
	var dep_idx := int(state.current_depth) if depth_idx < 0 else depth_idx
	return float(GameData.biome(idx).reward_mult) * float(GameData.depth_def(idx, dep_idx).reward_mult)


func zone_hp_multiplier(state: Dictionary, biome_idx: int = -1, depth_idx: int = -1) -> float:
	var idx := int(state.current_biome) if biome_idx < 0 else biome_idx
	var dep_idx := int(state.current_depth) if depth_idx < 0 else depth_idx
	return float(GameData.biome(idx).hp_mult) * float(GameData.depth_def(idx, dep_idx).hp_mult)


func empire_scale(state: Dictionary) -> float:
	## Facteur de coût persistant des machines (frontière la plus lointaine atteinte).
	return maxf(1.0, maxf(float(state.get("empire_scale", 1.0)), zone_reward_multiplier(state)))


func current_depth_def(state: Dictionary) -> Dictionary:
	return GameData.depth_def(int(state.current_biome), int(state.get("current_depth", 0)))


func depth_unlocked(state: Dictionary, biome_idx: int, depth_idx: int) -> bool:
	if biome_idx < 0 or biome_idx >= GameData.BIOMES.size() or depth_idx < 0 or depth_idx >= GameData.depth_count(biome_idx):
		return false
	if not bool(state.biomes_unlocked[biome_idx]):
		return false
	var rows: Array = state.get("depths_unlocked", [])
	return biome_idx < rows.size() and depth_idx < (rows[biome_idx] as Array).size() and bool(rows[biome_idx][depth_idx])


func depths_owned(state: Dictionary) -> int:
	var n := 0
	for b in GameData.BIOMES.size():
		for d in GameData.depth_count(b):
			if depth_unlocked(state, b, d):
				n += 1
	return n


func block_phase_for_hp(block: Dictionary) -> int:
	var phases := int(block.get("phases", 0))
	if String(block.get("kind", "")) != "boss" or phases <= 1:
		return 0
	var frac := clampf(float(block.get("hp", 0.0)) / maxf(1.0, float(block.get("max_hp", 1.0))), 0.0, 1.0)
	var phase := 0
	for i in range(1, phases):
		if frac <= 1.0 - float(i) / float(phases):
			phase = i
	return phase


func boss_mechanic_name(mechanic: String) -> String:
	var def: Dictionary = GameData.BOSS_MECHANICS.get(mechanic, {})
	return String(def.get("name", "") )


func boss_mechanic_desc(mechanic: String) -> String:
	var def: Dictionary = GameData.BOSS_MECHANICS.get(mechanic, {})
	return String(def.get("desc", "") )


# ---------------------------------------------------------------------------
# Statistiques du joueur, technologies, machines et événements
# ---------------------------------------------------------------------------

func upgrade_level(state: Dictionary, id: String) -> int:
	return int(state.upgrades.get(id, 0))


func constellation_level(state: Dictionary, id: String) -> int:
	return int(state.constellations.get(id, 0))


func relic_level(state: Dictionary, id: String) -> int:
	return int(state.relics.get(id, 0))


func machine_level(state: Dictionary, id: String) -> int:
	return int(state.get("machines", {}).get(id, 0))


func tech_level(state: Dictionary, id: String) -> int:
	return int(state.get("techs", {}).get(id, 0))


func seal_level(state: Dictionary, id: String) -> int:
	return int(state.get("seals", {}).get(id, 0))


func relics_owned(state: Dictionary) -> int:
	var n := 0
	for id in RELIC_KEYS:
		if relic_level(state, id) > 0:
			n += 1
	return n


func seals_owned_total(state: Dictionary) -> int:
	var n := 0
	for def in GameData.SEALS:
		n += seal_level(state, String(def.id))
	return n


# ---------------------------------------------------------------------------
# Éternité : Forge primordiale et défis de rendement
# ---------------------------------------------------------------------------

func _capped_value(raw: float, rounded: bool = false) -> int:
	if not is_finite(raw) or raw >= float(GameData.MAX_ECONOMY_VALUE):
		return int(GameData.MAX_ECONOMY_VALUE)
	return maxi(1, int(round(raw)) if rounded else int(ceil(raw)))


func eternal_unlocked(state: Dictionary) -> bool:
	## La Forge primordiale et les défis de rendement s'ouvrent avec la Faille Primordiale.
	return seal_level(state, "eveil_faille") > 0


func eternal_level(state: Dictionary) -> int:
	return clampi(int(state.get("eternal_level", 0)), 0, GameData.ETERNAL_MAX_LEVEL)


func eternal_multiplier(state: Dictionary) -> float:
	return 1.0 + float(GameData.ETERNAL_BONUS_PER_LEVEL) * float(eternal_level(state))


func eternal_cost_info(state: Dictionary) -> Dictionary:
	var lvl := eternal_level(state)
	if lvl >= GameData.ETERNAL_MAX_LEVEL:
		return {"level": lvl, "next_level": lvl, "cores": 0, "research": 0, "maxed": true}
	var factor := pow(float(GameData.ETERNAL_COST_GROWTH), float(lvl))
	return {
		"level": lvl, "next_level": lvl + 1,
		"cores": _capped_value(float(GameData.ETERNAL_BASE_CORES) * factor, true),
		"research": _capped_value(float(GameData.ETERNAL_BASE_RESEARCH) * factor, true),
		"maxed": false,
	}


func can_buy_eternal(state: Dictionary) -> bool:
	if not eternal_unlocked(state):
		return false
	var info := eternal_cost_info(state)
	if bool(info.maxed):
		return false
	return int(state.get("cores", 0)) >= int(info.cores) and int(state.get("research", 0)) >= int(info.research)


func buy_eternal(state: Dictionary) -> bool:
	if not can_buy_eternal(state):
		return false
	var info := eternal_cost_info(state)
	state.cores = int(state.cores) - int(info.cores)
	state.research = int(state.research) - int(info.research)
	state.eternal_level = int(info.next_level)
	return true


func challenge_tier(state: Dictionary) -> int:
	return clampi(int(state.get("challenge_tier", 0)), 0, GameData.CHALLENGE_MAX_TIER)


func challenges_unlocked(state: Dictionary) -> bool:
	## Les défis de rendement s'ouvrent avec la Faille Primordiale : ils visent la fin de partie.
	return eternal_unlocked(state)


func challenge_info(state: Dictionary, tier_idx: int = -1) -> Dictionary:
	var t := challenge_tier(state)
	var maxed := false
	if tier_idx >= 0:
		t = clampi(tier_idx, 0, GameData.CHALLENGE_MAX_TIER)
	else:
		maxed = t >= GameData.CHALLENGE_MAX_TIER
	var moisson := (t % 2) == 0
	var k := int(t / 2)
	var growth := pow(float(GameData.CHALLENGE_TARGET_GROWTH), float(k))
	var def: Dictionary = GameData.CHALLENGE_KINDS[0 if moisson else 1]
	var target_raw := 0.0
	var current := 0.0
	if moisson:
		target_raw = float(GameData.CHALLENGE_SHARD_BASE) * growth
		current = float(maxi(0, int(state.get("run_shards_earned", 0))))
	else:
		target_raw = float(GameData.CHALLENGE_RATE_BASE) * growth
		current = offline_sps(state)
	var target := _capped_value(target_raw)
	var ratio := clampf(current / float(target), 0.0, 1.0)
	var value := mini(target, maxi(0, int(floor(minf(current, float(target))))))
	var reward_growth := pow(float(GameData.CHALLENGE_REWARD_GROWTH), float(t))
	var locked := not challenges_unlocked(state)
	return {
		"tier": t, "kind": String(def.id), "title": String(def.title),
		"desc": String(def.desc) % GameData.format_number(target),
		"icon": String(def.icon), "color": String(def.color),
		"target": target, "value": value, "ratio": ratio, "locked": locked,
		"claimable": not locked and not maxed and current >= float(target), "maxed": maxed,
		"cores": _capped_value(float(GameData.CHALLENGE_REWARD_CORES) * reward_growth),
		"research": _capped_value(float(GameData.CHALLENGE_REWARD_RESEARCH) * reward_growth),
	}


func is_challenge_claimable(state: Dictionary) -> bool:
	return bool(challenge_info(state).get("claimable", false))


func claim_challenge(state: Dictionary) -> Dictionary:
	var info := challenge_info(state)
	if bool(info.get("locked", false)) or bool(info.get("maxed", false)) or not bool(info.get("claimable", false)):
		return {"ok": false}
	var tier := int(info.tier)
	var cores := int(info.cores)
	var research := int(info.research)
	_add_cores(state, cores)
	_add_research(state, research)
	state.challenge_tier = mini(GameData.CHALLENGE_MAX_TIER, tier + 1)
	return {"ok": true, "tier": tier, "cores": cores, "research": research}


# --- Maîtrise par biome -----------------------------------------------------

func mastery_points(state: Dictionary, biome_idx: int) -> int:
	var b := clampi(biome_idx, 0, GameData.BIOMES.size() - 1)
	if not (state.get("biome_mastery", null) is Array) or b >= state.biome_mastery.size():
		return 0
	var m = state.biome_mastery[b]
	if not (m is Dictionary):
		return 0
	return maxi(0, _safe_int(m.get("blocks", 0))) + GameData.BIOME_MASTERY_BOSS_POINTS * maxi(0, _safe_int(m.get("bosses", 0)))


func mastery_tier(state: Dictionary, biome_idx: int) -> int:
	var b := clampi(biome_idx, 0, GameData.BIOMES.size() - 1)
	if not (state.get("biome_mastery", null) is Array) or b >= state.biome_mastery.size():
		return 0
	var m = state.biome_mastery[b]
	if not (m is Dictionary):
		return 0
	return clampi(_safe_int(m.get("tier", 0)), 0, GameData.BIOME_MASTERY_MAX_TIER)


func biome_mastery_bonus(state: Dictionary, biome_idx: int = -1) -> float:
	var b := int(state.get("current_biome", 0)) if biome_idx < 0 else biome_idx
	return 1.0 + GameData.BIOME_MASTERY_BONUS_PER_TIER * float(mastery_tier(state, b))


func total_mastery_tiers(state: Dictionary) -> int:
	var n := 0
	for b in GameData.BIOMES.size():
		n += mastery_tier(state, b)
	return n


func _mastery_reward(biome_idx: int, tier_idx: int) -> Dictionary:
	var b := clampi(biome_idx, 0, GameData.BIOMES.size() - 1)
	var t := clampi(tier_idx, 0, GameData.BIOME_MASTERY_MAX_TIER - 1)
	return {
		"crystals": _capped_value(float(2 + int(b / 2) + t), true),
		"cores": _capped_value(float(2 + b + t * 2)),
		"research": _capped_value(float(40 * (b + 1) * (t + 1))),
	}


func mastery_info(state: Dictionary, biome_idx: int) -> Dictionary:
	var b := clampi(biome_idx, 0, GameData.BIOMES.size() - 1)
	var bdef := GameData.biome(b)
	var tier := mastery_tier(state, b)
	var points := mastery_points(state, b)
	var maxed := tier >= GameData.BIOME_MASTERY_MAX_TIER
	var threshold := int(GameData.BIOME_MASTERY_THRESHOLDS[clampi(tier, 0, GameData.BIOME_MASTERY_THRESHOLDS.size() - 1)]) if not maxed else int(GameData.BIOME_MASTERY_THRESHOLDS[GameData.BIOME_MASTERY_THRESHOLDS.size() - 1])
	var reward := _mastery_reward(b, clampi(tier, 0, GameData.BIOME_MASTERY_MAX_TIER - 1))
	var bonus_pct := float(tier) * GameData.BIOME_MASTERY_BONUS_PER_TIER * 100.0
	return {
		"biome": b, "name": String(bdef.short), "full_name": String(bdef.name), "color": String(bdef.get("colors", {}).get("primary", "#5FF3E0")),
		"tier": tier, "max_tier": GameData.BIOME_MASTERY_MAX_TIER, "points": points, "threshold": threshold,
		"ratio": clampf(float(points) / float(maxi(1, threshold)), 0.0, 1.0), "maxed": maxed,
		"claimable": not maxed and points >= threshold, "bonus_pct": bonus_pct,
		"crystals": int(reward.crystals), "cores": int(reward.cores), "research": int(reward.research),
	}


func claim_biome_mastery(state: Dictionary, biome_idx: int) -> Dictionary:
	var info := mastery_info(state, biome_idx)
	if not bool(info.get("claimable", false)):
		return {"ok": false}
	var b := int(info.biome)
	var crystals := int(info.crystals)
	var cores := int(info.cores)
	var research := int(info.research)
	_add_crystals(state, crystals)
	_add_cores(state, cores)
	_add_research(state, research)
	state.biome_mastery[b].tier = mini(GameData.BIOME_MASTERY_MAX_TIER, int(state.biome_mastery[b].tier) + 1)
	state.stats.mastery_tiers_claimed = int(state.get("stats", {}).get("mastery_tiers_claimed", 0)) + 1
	return {"ok": true, "biome": b, "tier": int(info.tier) + 1, "crystals": crystals, "cores": cores, "research": research}


func can_claim_any_mastery(state: Dictionary) -> bool:
	for b in GameData.BIOMES.size():
		if bool(mastery_info(state, b).get("claimable", false)):
			return true
	return false


# --- Défis éternels à modificateurs ---------------------------------------

func eternal_challenge_active(state: Dictionary) -> Dictionary:
	var ec = state.get("eternal_challenges", {})
	if ec is Dictionary and ec.get("active", {}) is Dictionary:
		return ec.active
	return {}


func eternal_challenge_active_id(state: Dictionary) -> String:
	var a := eternal_challenge_active(state)
	var id := String(a.get("id", ""))
	return id if not GameData.eternal_challenge(id).is_empty() else ""


func eternal_challenge_rank(state: Dictionary, id: String) -> int:
	var ec = state.get("eternal_challenges", {})
	var ranks = ec.get("ranks", {}) if ec is Dictionary else {}
	var r := clampi(_safe_int(ranks.get(id, 0)) if ranks is Dictionary else 0, 0, GameData.ETERNAL_CHALLENGE_MAX_RANK)
	var a := eternal_challenge_active(state)
	if String(a.get("id", "")) == id:
		r = clampi(_safe_int(a.get("rank", r), r), 0, GameData.ETERNAL_CHALLENGE_MAX_RANK)
	return r


func _eternal_challenge_target(def: Dictionary, rank: int) -> int:
	return _capped_value(float(def.target) * pow(float(GameData.ETERNAL_CHALLENGE_TARGET_GROWTH), float(rank)))


func _eternal_challenge_reward(def: Dictionary, rank: int) -> Dictionary:
	var scale := pow(float(GameData.ETERNAL_CHALLENGE_REWARD_GROWTH), float(rank))
	return {
		"cores": _capped_value(float(def.cores) * scale),
		"research": _capped_value(float(def.research) * scale),
		"crystals": _capped_value(float(def.crystals) * scale, true),
	}


func eternal_challenge_info(state: Dictionary, id: String) -> Dictionary:
	var def := GameData.eternal_challenge(id)
	if def.is_empty():
		return {}
	var active := eternal_challenge_active(state)
	var is_active := String(active.get("id", "")) == id
	var rank := eternal_challenge_rank(state, id)
	var locked := not challenges_unlocked(state)
	var maxed := not is_active and not locked and rank >= GameData.ETERNAL_CHALLENGE_MAX_RANK
	var target := _eternal_challenge_target(def, rank)
	var value := clampf(_safe_float(active.get("value", 0.0), 0.0, 0.0, 1.0e18), 0.0, float(target)) if is_active else 0.0
	var reward := _eternal_challenge_reward(def, rank)
	return {
		"id": id, "name": String(def.name), "desc": String(def.desc) % GameData.format_number(target),
		"modifier": String(def.modifier), "icon": String(def.icon), "color": String(def.color), "metric": String(def.metric),
		"locked": locked, "active": is_active, "maxed": maxed, "rank": rank,
		"target": target, "value": int(floor(value)), "ratio": clampf(value / float(maxi(1, target)), 0.0, 1.0),
		"claimable": not locked and is_active and value >= float(target),
		"cores": int(reward.cores), "research": int(reward.research), "crystals": int(reward.crystals),
	}


func start_eternal_challenge(state: Dictionary, id: String) -> bool:
	if not challenges_unlocked(state) or not eternal_challenge_active(state).is_empty():
		return false
	var def := GameData.eternal_challenge(id)
	if def.is_empty() or eternal_challenge_rank(state, id) >= GameData.ETERNAL_CHALLENGE_MAX_RANK:
		return false
	var ec: Dictionary = state.eternal_challenges
	ec.active = {"id": id, "value": 0.0, "rank": eternal_challenge_rank(state, id)}
	return true


func claim_eternal_challenge(state: Dictionary) -> Dictionary:
	var id := eternal_challenge_active_id(state)
	if id == "":
		return {"ok": false}
	var info := eternal_challenge_info(state, id)
	if not bool(info.get("claimable", false)):
		return {"ok": false}
	var rank := int(info.rank)
	var cores := int(info.cores)
	var research := int(info.research)
	var crystals := int(info.crystals)
	_add_cores(state, cores)
	_add_research(state, research)
	_add_crystals(state, crystals)
	var ec: Dictionary = state.eternal_challenges
	var ranks = ec.get("ranks", {}) if ec.get("ranks", {}) is Dictionary else {}
	ranks[id] = mini(GameData.ETERNAL_CHALLENGE_MAX_RANK, rank + 1)
	ec.ranks = ranks
	ec.active = {}
	ec.done = int(ec.get("done", 0)) + 1
	state.stats.eternal_challenges_done = int(state.get("stats", {}).get("eternal_challenges_done", 0)) + 1
	return {"ok": true, "id": id, "rank": rank, "cores": cores, "research": research, "crystals": crystals}


func abandon_eternal_challenge(state: Dictionary) -> bool:
	if eternal_challenge_active_id(state) == "":
		return false
	var ec: Dictionary = state.eternal_challenges
	ec.active = {}
	ec.abandoned = int(ec.get("abandoned", 0)) + 1
	return true


func can_claim_any_eternal_challenge(state: Dictionary) -> bool:
	if eternal_challenge_active_id(state) == "":
		return false
	return bool(eternal_challenge_info(state, eternal_challenge_active_id(state)).get("claimable", false))


func eternal_challenges_done(state: Dictionary) -> int:
	var ec = state.get("eternal_challenges", {})
	if not (ec is Dictionary):
		return 0
	return maxi(0, _safe_int(ec.get("done", 0)))


func _eternal_challenge_add(state: Dictionary, metric: String, amount: float) -> void:
	if amount <= 0.0:
		return
	var id := eternal_challenge_active_id(state)
	if id == "":
		return
	var def := GameData.eternal_challenge(id)
	if String(def.get("metric", "")) != metric:
		return
	var ec = state.get("eternal_challenges", {})
	if not (ec is Dictionary) or not (ec.get("active", {}) is Dictionary):
		return
	var active: Dictionary = ec.active
	var rank := _safe_int(active.get("rank", 0))
	var target := _eternal_challenge_target(def, rank)
	active["value"] = minf(float(target), _safe_float(active.get("value", 0.0), 0.0, 0.0, 1.0e18) + amount)
	ec.active = active


func techs_total(state: Dictionary) -> int:
	var n := 0
	for def in GameData.TECHS:
		n += tech_level(state, String(def.id))
	return n


func machines_total(state: Dictionary) -> int:
	var n := 0
	for id in MACHINE_KEYS:
		n += machine_level(state, id)
	return n


func can_buy_any_upgrade(state: Dictionary) -> bool:
	var shards := int(state.shards)
	for def in GameData.UPGRADES:
		var cost := get_upgrade_cost(state, String(def.id))
		if cost >= 0 and shards >= cost:
			return true
	return false


func can_refine_any_relic(state: Dictionary) -> bool:
	var crystals := int(state.crystals)
	for id in RELIC_KEYS:
		var cost := relic_refine_cost(state, String(id))
		if cost >= 0 and crystals >= cost:
			return true
	return false


func can_unlock_any_biome(state: Dictionary) -> bool:
	var shards := int(state.shards)
	for i in GameData.BIOMES.size():
		if i == 0 or bool(state.biomes_unlocked[i]):
			continue
		var req := String(GameData.biome(i).get("requires_seal", ""))
		if req != "" and seal_level(state, req) <= 0:
			continue
		if shards >= int(GameData.biome(i).unlock_cost):
			return true
	return false


func can_buy_any_machine(state: Dictionary) -> bool:
	var shards := int(state.shards)
	for def in GameData.MACHINES:
		var cost := machine_cost(state, String(def.id))
		if cost >= 0 and shards >= cost:
			return true
	return false


func can_buy_any_tech(state: Dictionary) -> bool:
	for def in GameData.TECHS:
		if can_buy_tech(state, String(def.id)):
			return true
	return false


func can_buy_any_seal(state: Dictionary) -> bool:
	for def in GameData.SEALS:
		if can_buy_seal(state, String(def.id)):
			return true
	return false


func onboarding_total() -> int:
	return GameData.ONBOARDING_STEPS.size()


func onboarding_step_index(state: Dictionary) -> int:
	return clampi(_safe_int(state.get("onboarding_step", 0)), 0, onboarding_total())


func onboarding_skipped(state: Dictionary) -> bool:
	return _as_bool(state.get("onboarding_skipped", false))


func onboarding_completed(state: Dictionary) -> bool:
	return onboarding_step_index(state) >= onboarding_total()


func onboarding_active(state: Dictionary) -> bool:
	return not onboarding_skipped(state) and not onboarding_completed(state)


func onboarding_step_def(state: Dictionary) -> Dictionary:
	var idx := onboarding_step_index(state)
	if idx >= onboarding_total():
		return {}
	return GameData.ONBOARDING_STEPS[idx]


func _infer_onboarding_step(state: Dictionary) -> int:
	## Étape suivante déduite de la progression réelle (sert aussi à migrer les anciennes sauvegardes).
	var stats = state.get("stats", {})
	if not (stats is Dictionary):
		return 0
	if _safe_int(stats.get("prestiges", 0)) > 0:
		return onboarding_total()
	if _safe_int(stats.get("taps", 0)) < 1:
		return 0
	var upgrade_sum := 0
	for id in UPGRADE_KEYS:
		upgrade_sum += upgrade_level(state, String(id))
	if _safe_int(stats.get("upgrades_bought", 0)) < 1 and upgrade_sum <= 0:
		return 1
	if upgrade_level(state, "sentinel") <= 0:
		return 2
	if _safe_int(stats.get("machines_bought", 0)) < 1 and machines_total(state) <= 0:
		return 3
	return 4


func onboarding_sync(state: Dictionary) -> bool:
	## Avance le guide dès que l'étape courante (ou une étape ultérieure) est validée.
	var before := onboarding_step_index(state)
	if before >= onboarding_total():
		return false
	var inferred := _infer_onboarding_step(state)
	if inferred > before:
		state.onboarding_step = inferred
		return true
	return false


func onboarding_skip(state: Dictionary) -> bool:
	if not onboarding_active(state):
		return false
	state.onboarding_skipped = true
	return true


func onboarding_resume(state: Dictionary) -> bool:
	if not onboarding_skipped(state) or onboarding_completed(state):
		return false
	state.onboarding_skipped = false
	onboarding_sync(state)
	return true


func take_hints(state: Dictionary) -> Array:
	## Renvoie les indices à montrer une seule fois, puis les marque comme vus.
	var due: Array = []
	if not _as_bool(state.get("hint_forge_seen", false)) and int(state.stats.blocks_broken) >= 1:
		state.hint_forge_seen = true
		due.append("forge")
	if not _as_bool(state.get("hint_relic_seen", false)) and relics_owned(state) >= 1:
		state.hint_relic_seen = true
		due.append("relic")
	return due


func biomes_owned(state: Dictionary) -> int:
	var n := 0
	for v in state.biomes_unlocked:
		if bool(v):
			n += 1
	return n


func relic_bonus(state: Dictionary, id: String) -> float:
	return GameData.relic_bonus_fraction(id, relic_level(state, id))


func pickaxe_damage(state: Dictionary) -> float:
	var lvl := float(upgrade_level(state, "pickaxe"))
	var base := GameData.PICKAXE_BASE_DAMAGE + GameData.PICKAXE_LEVEL_DAMAGE * lvl
	var mult := 1.0 + relic_bonus(state, "graine") + 0.12 * float(constellation_level(state, "puissance"))
	mult *= 1.0 + 0.15 * float(tech_level(state, "frappe"))
	mult *= 1.0 + 0.25 * float(seal_level(state, "voie_destruction"))
	if tech_level(state, "singularite") > 0:
		mult *= 1.20
	mult *= 1.0 + 0.08 * float(eternal_spec_level(state, "destruction"))
	mult *= doctrine_mod(state, "damage_mult", 1.0)
	return base * mult


func crit_multiplier(state: Dictionary) -> float:
	var m := GameData.CRIT_MULT + 0.35 * float(tech_level(state, "execution")) + 0.15 * float(seal_level(state, "voie_destruction"))
	m += 0.10 * float(eternal_spec_level(state, "destruction")) + doctrine_mod(state, "crit_mult_add", 0.0)
	if int(state.current_biome) == 0 and int(state.get("current_depth", 0)) >= 2:
		m += 0.10
	return m


func combo_step(state: Dictionary) -> float:
	var base := GameData.COMBO_BASE_STEP + GameData.COMBO_LEVEL_STEP * float(upgrade_level(state, "resonance"))
	return base * (1.0 + 0.10 * float(tech_level(state, "cadence")))


func combo_max(state: Dictionary) -> int:
	return GameData.COMBO_BASE_MAX + GameData.COMBO_LEVEL_MAX * upgrade_level(state, "resonance")


func combo_window(state: Dictionary) -> float:
	return GameData.COMBO_BASE_WINDOW + GameData.COMBO_LEVEL_WINDOW * float(upgrade_level(state, "resonance")) + 0.02 * float(tech_level(state, "cadence"))


func combo_active(state: Dictionary, now: float) -> bool:
	return int(state.combo) > 0 and (now - float(state.last_hit_time)) <= combo_window(state)


func combo_multiplier(state: Dictionary, now: float = -1.0) -> float:
	if now >= 0.0 and not combo_active(state, now):
		return 1.0
	if int(state.combo) <= 0:
		return 1.0
	return 1.0 + float(mini(int(state.combo), combo_max(state))) * combo_step(state)


func crit_chance(state: Dictionary) -> float:
	var c := GameData.BASE_CRIT_CHANCE + relic_bonus(state, "comete") + 0.04 * float(constellation_level(state, "etoile"))
	c += 0.03 * float(tech_level(state, "precision"))
	c += 0.01 * float(eternal_spec_level(state, "destruction")) + doctrine_mod(state, "crit_add", 0.0)
	if int(state.current_biome) == 0 and int(state.get("current_depth", 0)) >= 1:
		c += 0.03
	return clampf(c, 0.0, GameData.MAX_CRIT_CHANCE)


func shards_multiplier(state: Dictionary) -> float:
	var fortune := 1.0 + 0.12 * float(upgrade_level(state, "fortune"))
	var plume := 1.0 + relic_bonus(state, "plume")
	var clarte := 1.0 + 0.15 * float(constellation_level(state, "clarte"))
	var triage := 1.0 + 0.10 * float(tech_level(state, "triage"))
	var seal := 1.0 + 0.20 * float(seal_level(state, "voie_extraction"))
	var deep := 1.0 + 0.10 * float(tech_level(state, "profondeur")) if int(state.get("current_depth", 0)) >= 1 else 1.0
	var fusion := 1.10 if tech_level(state, "singularite") > 0 else 1.0
	var spec := 1.0 + 0.06 * float(eternal_spec_level(state, "origine"))
	var mastery := biome_mastery_bonus(state)
	var challenge := 1.25 if eternal_challenge_active_id(state) == "disette" else 1.0
	return fortune * plume * clarte * triage * seal * deep * fusion * eternal_multiplier(state) * spec * doctrine_mod(state, "shard_mult", 1.0) * mastery * challenge


func golden_chance(state: Dictionary) -> float:
	return minf(0.35, GameData.GOLDEN_BASE_CHANCE + 0.004 * float(upgrade_level(state, "fortune")))


func crystal_multiplier(state: Dictionary) -> float:
	var m := 1.0 + relic_bonus(state, "oeil") + 0.10 * float(constellation_level(state, "etoile"))
	m *= 1.0 + 0.06 * float(eternal_spec_level(state, "exploration"))
	m *= doctrine_mod(state, "crystal_mult", 1.0)
	return m


func rare_chance(state: Dictionary, depth_idx: int = -1, now: float = -1.0) -> float:
	var idx := int(state.get("current_depth", 0)) if depth_idx < 0 else depth_idx
	var dep := GameData.depth_def(int(state.current_biome), idx)
	var c := float(dep.rare_chance) + 0.02 * float(tech_level(state, "prospection")) + 0.01 * float(tech_level(state, "essaim"))
	c += 0.03 * float(seal_level(state, "voie_extraction"))
	c += 0.015 * float(eternal_spec_level(state, "exploration")) + doctrine_mod(state, "rare_add", 0.0)
	for mid in ["extractor", "drone"]:
		c += float(GameData.machine_mode_def(mid, machine_mode(state, String(mid))).get("rare_add", 0.0))
	if now >= 0.0:
		var ev: Dictionary = active_event(state, now)
		c += float(ev.get("rare_add", 0.0))
	return clampf(c, 0.0, 0.60)


func vein_chance(state: Dictionary, depth_idx: int = -1, _now: float = -1.0) -> float:
	var idx := int(state.get("current_depth", 0)) if depth_idx < 0 else depth_idx
	var dep := GameData.depth_def(int(state.current_biome), idx)
	var vc := float(dep.vein_chance) + 0.004 * float(tech_level(state, "prospection"))
	vc += 0.003 * float(eternal_spec_level(state, "exploration")) + doctrine_mod(state, "vein_add", 0.0)
	return clampf(vc, 0.0, 0.35)


func legendary_chance(state: Dictionary, depth_idx: int = 0) -> float:
	return clampf(0.06 + 0.03 * float(depth_idx) + 0.03 * float(seal_level(state, "eveil_faille")), 0.0, 0.35)


func _event_scale(state: Dictionary) -> float:
	return 1.0 + 0.10 * float(tech_level(state, "veines")) + 0.15 * float(tech_level(state, "surcharge"))


func active_event(state: Dictionary, now: float) -> Dictionary:
	## Renvoie l'événement en cours avec ses effets mis à l'échelle, ou {} si aucun.
	var raw = state.get("active_event", {})
	if not (raw is Dictionary):
		return {}
	var def := GameData.event_def(String(raw.get("id", "")))
	if def.is_empty():
		return {}
	var ends_at := float(raw.get("ends_at", 0.0))
	if ends_at <= now:
		return {}
	var scale := _event_scale(state)
	var out: Dictionary = def.duplicate()
	out["time_left"] = ends_at - now
	out["ends_at"] = ends_at
	out["scale"] = scale
	out["shard_add"] = float(def.get("shard_mult", 0.0)) * scale
	out["speed_add"] = float(def.get("speed_mult", 0.0)) * scale
	out["research_add"] = float(def.get("research_mult", 0.0)) * scale
	out["core_add"] = float(def.get("core_mult", 0.0)) * scale
	out["crit_add"] = float(def.get("crit_add", 0.0)) * scale
	out["rare_add"] = float(def.get("rare_add", 0.0)) * scale
	out["combo_add"] = float(def.get("combo_mult", 0.0)) * scale
	out["core_per_break"] = int(round(float(def.get("core_per_break", 0.0)) * scale))
	return out


func event_shard_multiplier(state: Dictionary, now: float) -> float:
	var ev: Dictionary = active_event(state, now)
	return 1.0 + float(ev.get("shard_add", 0.0))


func event_speed_multiplier(state: Dictionary, now: float) -> float:
	var ev: Dictionary = active_event(state, now)
	return 1.0 + float(ev.get("speed_add", 0.0))


func event_research_multiplier(state: Dictionary, now: float) -> float:
	var ev: Dictionary = active_event(state, now)
	return 1.0 + float(ev.get("research_add", 0.0))


func event_core_multiplier(state: Dictionary, now: float) -> float:
	var ev: Dictionary = active_event(state, now)
	return 1.0 + float(ev.get("core_add", 0.0))


func effective_crit_chance(state: Dictionary, now: float) -> float:
	var ev: Dictionary = active_event(state, now)
	return clampf(crit_chance(state) + float(ev.get("crit_add", 0.0)), 0.0, GameData.MAX_CRIT_CHANCE)


func _maybe_start_event(state: Dictionary, now: float, rng: RandomNumberGenerator, events: Dictionary) -> void:
	if rng == null or int(state.stats.blocks_broken) < 6:
		return
	if now < float(state.get("event_cooldown_until", 0.0)) or not active_event(state, now).is_empty():
		return
	if rng.randf() >= 0.10:
		return
	var biome := int(state.current_biome)
	var candidates: Array = []
	for def in GameData.EVENTS:
		var b := int(def.biome)
		if b == -1 or b == biome:
			candidates.append(def)
	if candidates.is_empty():
		return
	var picked: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
	var duration := float(picked.duration) * (1.0 + 0.04 * float(tech_level(state, "veines") + tech_level(state, "surcharge")))
	state.active_event = {"id": String(picked.id), "ends_at": now + duration}
	state.event_cooldown_until = now + duration + 55.0
	state.stats.events_experienced = int(state.stats.events_experienced) + 1
	events["event_started"] = String(picked.id)


func sentinel_active(state: Dictionary) -> bool:
	return upgrade_level(state, "sentinel") > 0


func drill_active(state: Dictionary) -> bool:
	return machine_level(state, "drill") > 0


func automation_active(state: Dictionary) -> bool:
	if sentinel_active(state) or drill_active(state):
		return true
	return machine_level(state, "extractor") > 0 or machine_level(state, "refinery") > 0 or machine_level(state, "drone") > 0


func has_any_machine(state: Dictionary) -> bool:
	return machines_total(state) > 0


func needs_tick(state: Dictionary) -> bool:
	if automation_active(state):
		return true
	var b = state.get("block", {})
	if b is Dictionary and String(b.get("kind", "")) == "boss":
		var mech := String(b.get("mechanic", ""))
		if mech in ["regeneration", "primordiale"] and int(b.get("phase", 0)) >= (1 if mech == "regeneration" else 2):
			return true
	return false


func _sentinel_flat_damage(state: Dictionary) -> float:
	var lvl := float(upgrade_level(state, "sentinel"))
	var base := 5.0 + 2.4 * lvl
	return base * (1.0 + 0.03 * maxf(0.0, lvl - 1.0))


func _sentinel_base_damage(state: Dictionary) -> float:
	var mult := 1.0 + 0.15 * float(tech_level(state, "lien"))
	mult *= 1.0 + 0.20 * float(seal_level(state, "voie_automatisation"))
	mult *= 1.0 + relic_bonus(state, "primordial")
	if tech_level(state, "singularite") > 0:
		mult *= 1.20
	return _sentinel_flat_damage(state) * mult


func sentinel_damage(state: Dictionary) -> float:
	# Les dégâts suivent la résistance de la zone : la Sentinelle garde son utilité en profondeur.
	return _sentinel_base_damage(state) * zone_hp_multiplier(state)


func sentinel_interval(state: Dictionary) -> float:
	var lvl := upgrade_level(state, "sentinel")
	var base := maxf(0.55, 2.2 - 0.05 * float(lvl))
	var speed := 1.0 + relic_bonus(state, "boussole") + 0.10 * float(constellation_level(state, "maree"))
	speed *= 1.0 + 0.05 * float(tech_level(state, "lien"))
	return base / speed


func sentinel_dps(state: Dictionary) -> float:
	if not sentinel_active(state):
		return 0.0
	return sentinel_damage(state) / sentinel_interval(state)


# --- Machines de l'empire --------------------------------------------------

func reactor_mode_def(state: Dictionary) -> Dictionary:
	return active_machine_mode_def(state, "reactor")


func power_capacity(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "reactor"))
	var cap := GameData.POWER_BASE + GameData.POWER_BASE_PER_LEVEL * lvl
	cap *= 1.0 + 0.10 * float(tech_level(state, "reseau"))
	if tech_level(state, "singularite") > 0:
		cap *= 1.20
	cap *= 1.0 + 0.05 * float(eternal_spec_level(state, "industrie"))
	cap *= doctrine_mod(state, "power_cap_mult", 1.0)
	if lvl > 0.0:
		cap *= float(reactor_mode_def(state).get("capacity_mult", 1.0))
		cap *= machine_module_output(state, "reactor")
	if eternal_challenge_active_id(state) == "disette":
		cap *= 0.80
	return cap


func power_demand(state: Dictionary) -> float:
	var raw := 0.0
	for def in GameData.MACHINES:
		var id := String(def.id)
		var lvl := float(machine_level(state, id))
		if lvl <= 0.0:
			continue
		var md := active_machine_mode_def(state, id)
		raw += float(def.power) * lvl * float(md.get("power_mult", 1.0)) * machine_module_power(state, id)
	var reduction := minf(0.30, 0.04 * float(tech_level(state, "recyclage")))
	raw *= 1.0 - reduction
	if machine_level(state, "reactor") > 0:
		raw *= float(reactor_mode_def(state).get("global_demand_mult", 1.0))
	if int(state.current_biome) == 3:
		raw *= 1.08
	return raw


func power_ratio(state: Dictionary) -> float:
	var demand := power_demand(state)
	if demand <= 0.0001:
		return 1.0
	return clampf(power_capacity(state) / demand, 0.0, 1.0)


func power_efficiency(state: Dictionary) -> float:
	return clampf(power_ratio(state), GameData.POWER_MIN_EFFICIENCY, 1.0)


func power_breakdown(state: Dictionary) -> Array:
	## Détail lisible de la consommation par machine, pour l'interface.
	var out: Array = []
	var total := 0.0
	for def in GameData.MACHINES:
		var id := String(def.id)
		var lvl := float(machine_level(state, id))
		if lvl <= 0.0:
			continue
		var md := active_machine_mode_def(state, id)
		var demand := float(def.power) * lvl * float(md.get("power_mult", 1.0)) * machine_module_power(state, id)
		total += demand
		out.append({"id": id, "name": String(def.name), "level": int(lvl), "base": float(def.power) * lvl, "demand": demand, "mode": String(machine_mode(state, id))})
	var reduction := minf(0.30, 0.04 * float(tech_level(state, "recyclage")))
	if machine_level(state, "reactor") > 0:
		reduction = 1.0 - (1.0 - reduction) * float(reactor_mode_def(state).get("global_demand_mult", 1.0))
	for row in out:
		var d: Dictionary = row
		d["demand"] = float(d.demand) * (1.0 - reduction) * (1.08 if int(state.current_biome) == 3 else 1.0)
		var cap := maxf(0.0001, power_capacity(state))
		d["share"] = clampf(float(d.demand) / cap, 0.0, 9.0)
	return out


func machine_power_multiplier(state: Dictionary) -> float:
	var mult := power_efficiency(state)
	mult *= 1.0 + 0.10 * float(tech_level(state, "optimisation"))
	mult *= 1.0 + 0.20 * float(seal_level(state, "voie_automatisation"))
	mult *= 1.0 + relic_bonus(state, "primordial")
	if tech_level(state, "singularite") > 0:
		mult *= 1.20
	mult *= 1.0 + 0.08 * float(eternal_spec_level(state, "industrie"))
	mult *= doctrine_mod(state, "machine_mult", 1.0)
	mult *= biome_machine_multiplier(state)
	return mult


func _drill_base_damage(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "drill"))
	var base := (8.0 + 5.0 * lvl) * (1.0 + 0.02 * lvl)
	base *= 1.0 + 0.15 * float(tech_level(state, "moteurs"))
	base *= float(active_machine_mode_def(state, "drill").get("damage_mult", 1.0))
	base *= machine_module_output(state, "drill")
	return base * machine_power_multiplier(state)


func drill_damage(state: Dictionary) -> float:
	# Comme la Sentinelle, la Foreuse suit l'échelle de résistance de la zone.
	return _drill_base_damage(state) * zone_hp_multiplier(state)


func drill_interval(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "drill"))
	return maxf(0.30, 1.6 / (1.0 + 0.025 * lvl))


func drill_dps(state: Dictionary) -> float:
	if not drill_active(state):
		return 0.0
	return drill_damage(state) / drill_interval(state)


func conveyor_break_multiplier(state: Dictionary) -> float:
	var md := active_machine_mode_def(state, "conveyor")
	return 1.0 + 0.06 * float(machine_level(state, "conveyor")) * float(md.get("break_bonus_mult", 1.0))


func extractor_pps(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "extractor"))
	if lvl <= 0.0:
		return 0.0
	var md := active_machine_mode_def(state, "extractor")
	var mode_mult := float(md.get("pps_mult", 1.0))
	if md.has("pps_depth"):
		mode_mult = float(md.pps_depth) if int(state.get("current_depth", 0)) >= 1 else float(md.get("pps_surface", 0.85))
	var conveyor_bonus := 0.05 * float(machine_level(state, "conveyor"))
	if machine_level(state, "conveyor") > 0:
		conveyor_bonus *= float(active_machine_mode_def(state, "conveyor").get("extractor_mult", 1.0))
	return lvl * float(GameData.EXTRACTOR_RATE) * normal_reward(state) * shards_multiplier(state) * (1.0 + 0.15 * float(tech_level(state, "pompes"))) * (1.0 + conveyor_bonus) * mode_mult * machine_module_output(state, "extractor") * machine_power_multiplier(state)


func refinery_cps(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "refinery"))
	if lvl <= 0.0:
		return 0.0
	var mult := 1.0 + 0.20 * float(tech_level(state, "recyclage"))
	mult *= 1.0 + 0.20 * float(seal_level(state, "memoire_empire"))
	mult *= eternal_multiplier(state)
	mult *= float(active_machine_mode_def(state, "refinery").get("cps_mult", 1.0))
	mult *= machine_module_output(state, "refinery")
	return lvl * float(GameData.REFINERY_RATE) * mult * machine_power_multiplier(state)


func drone_rps(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "drone"))
	if lvl <= 0.0:
		return 0.0
	var mult := 1.0 + 0.15 * float(tech_level(state, "essaim"))
	mult *= 1.0 + 0.20 * float(seal_level(state, "memoire_empire"))
	mult *= eternal_multiplier(state)
	mult *= float(active_machine_mode_def(state, "drone").get("rps_mult", 1.0))
	mult *= machine_module_output(state, "drone")
	return lvl * float(GameData.DRONE_RATE) * mult * machine_power_multiplier(state)


func research_break_gain(state: Dictionary, biome_idx: int, depth_idx: int) -> int:
	var base := 1 + (1 if depth_idx >= 2 else 0) + (1 if biome_idx >= 4 else 0)
	var mult := 1.0 + 0.20 * float(seal_level(state, "memoire_empire"))
	mult *= eternal_multiplier(state)
	if biome_idx == 1:
		mult *= 1.15 + 0.05 * float(depth_idx)
	mult *= biome_mastery_bonus(state, biome_idx)
	return maxi(1, int(round(float(base) * mult)))


func offline_multiplier(state: Dictionary) -> float:
	var mult := 1.0 + relic_bonus(state, "boussole") + 0.15 * float(constellation_level(state, "maree"))
	mult *= 1.0 + 0.10 * float(tech_level(state, "autonomie"))
	mult *= 1.0 + 0.15 * float(seal_level(state, "voie_automatisation"))
	mult *= 1.0 + relic_bonus(state, "primordial")
	mult *= 1.0 + 0.06 * float(eternal_spec_level(state, "industrie"))
	mult *= doctrine_mod(state, "offline_mult", 1.0)
	return mult


func offline_cap_seconds(state: Dictionary) -> int:
	return GameData.OFFLINE_CAP_SECONDS + int(tech_level(state, "autonomie")) * 3600


func _auto_mix_weights(state: Dictionary, depth: int) -> Dictionary:
	## Probabilités réelles des filons tirés par _spawn_next (10 filons puis un gardien).
	var vc := clampf(vein_chance(state, depth), 0.0, 1.0)
	var rc := clampf(rare_chance(state, depth), 0.0, 1.0 - vc)
	var gc := clampf(golden_chance(state), 0.0, 1.0 - vc - rc)
	var p_norm := maxf(0.0, 1.0 - vc - rc - gc)
	var boss_p := 1.0 / float(int(GameData.BOSS_EVERY) + 1)
	var non_boss := 1.0 - boss_p
	return {
		"normal": non_boss * p_norm, "golden": non_boss * gc, "ore": non_boss * rc,
		"vein": non_boss * vc, "boss": boss_p,
	}


func _auto_block_armor(state: Dictionary, kind: String, depth: int) -> float:
	## Armure réelle d'un filon en automatique (les gardiens ignorent l'armure de zone).
	var dep := GameData.depth_def(int(state.current_biome), depth)
	var armor := float(dep.armor)
	match kind:
		"boss":
			armor = 0.0
		"golden", "vein":
			armor = float(dep.armor) + 0.05
		"ore":
			armor = clampf(float(dep.armor) + 0.08, 0.0, 0.65)
	if eternal_challenge_active_id(state) == "profondeur" and depth >= 1 and kind != "boss":
		armor = clampf(armor + 0.10, 0.0, 0.75)
	return clampf(armor, 0.0, 0.75)


func _auto_block_mix(state: Dictionary, depth: int) -> Dictionary:
	## Mélange de récompenses des filons : poids par type et facteur de butin correspondant.
	var weights := _auto_mix_weights(state, depth)
	var special_mult := 1.0 + 0.12 * float(tech_level(state, "veines"))
	var deep_reward := (eternal_challenge_active_id(state) == "profondeur" and depth >= 1)
	var rewards := {}
	var exp_reward := 0.0
	for kind in ["normal", "golden", "ore", "vein", "boss"]:
		var r := float(GameData.BLOCK_KINDS[kind].reward)
		if kind in ["golden", "ore", "vein"]:
			r *= special_mult
		if deep_reward:
			r *= 1.20
		rewards[kind] = r
		exp_reward += float(weights[kind]) * r
	return {"weights": weights, "rewards": rewards, "reward_mult": exp_reward}


func _boss_auto_phase_multiplier(state: Dictionary) -> float:
	## Équivalent de PV d'un gardien lié aux phases où les frappes automatiques sont bridées.
	var idx := int(state.current_biome)
	var phases := clampi(int(GameData.biome(idx).get("boss_phases", 2)), 1, 5)
	var mech := String(GameData.biome(idx).boss_mechanic)
	if phases <= 1 or mech == "regeneration":
		return 1.0
	if mech == "nova":
		return 1.0 / 1.175
	var acc := 0.0
	for i in phases:
		var dm := boss_damage_mult(state, {"kind": "boss", "biome": idx, "phase": i, "mechanic": mech}, "auto", false, 5.0)
		if dm <= 0.01:
			dm = 1.0
		acc += (1.0 / float(phases)) / dm
	return maxf(0.5, acc)


func _boss_regen_extra_multiplier(state: Dictionary) -> float:
	## Régénération en phase finale (Sève régénérante de Jade, Écho primitif de la Faille) :
	## 2 % des PV max/s soignés en phase finale. Si f est la part de PV de cette phase et m
	## le multiplicateur de dégâts automatiques de la phase, le temps final passe de
	## f·PV/(m·DPS) à f·PV/(m·DPS − régénération). Le facteur de PV équivalent ajouté est
	## donc (f/m)·régénération/(m·DPS − régénération), avec le DPS automatique combiné.
	var idx := int(state.current_biome)
	var mech := String(GameData.biome(idx).boss_mechanic)
	if not (mech in ["regeneration", "primordiale"]):
		return 0.0
	var phases := clampi(int(GameData.biome(idx).get("boss_phases", 2)), 1, 5)
	if phases <= 1:
		return 0.0
	var boss_hp := GameData.BASE_BLOCK_HP * float(GameData.BLOCK_KINDS.boss.hp)
	if eternal_challenge_active_id(state) == "chasse":
		boss_hp *= 1.30
	var dps := 0.0
	if sentinel_active(state):
		dps += _sentinel_base_damage(state) / sentinel_interval(state)
	if drill_active(state):
		var bm := float(active_machine_mode_def(state, "drill").get("boss_mult", 1.0))
		dps += (_drill_base_damage(state) * bm) / drill_interval(state)
	if dps <= 0.001:
		return 0.0
	var last_phase := phases - 1
	var dm := boss_damage_mult(state, {"kind": "boss", "biome": idx, "phase": last_phase, "mechanic": mech}, "auto", false, 5.0)
	dm = maxf(0.05, dm)
	var regen := boss_hp * 0.02
	var denom := dm * dps - regen
	if denom <= 0.0001:
		# Le gardien se soigne plus vite que les machines ne le blessent : il ne tombe pas.
		return 1000.0
	return (1.0 / float(phases)) / dm * regen / denom


func _boss_regen_hp_multiplier(state: Dictionary) -> float:
	return 1.0 + _boss_regen_extra_multiplier(state)


func _boss_auto_hp_multiplier(state: Dictionary) -> float:
	return maxf(0.5, _boss_auto_phase_multiplier(state) + _boss_regen_extra_multiplier(state))


func _source_auto_info(state: Dictionary, depth: int, base_damage: float, armor_ignore: float, boss_mult: float, boss_hp_mult: float, weights: Dictionary, rewards: Dictionary) -> Dictionary:
	## Frappes moyennes par fracture et mélange de récompenses réellement touché par une source.
	if base_damage <= 0.001:
		return {"hits": 999.0, "hit_reward": 0.0, "kind_hits": {}}
	var chasse_boss := eternal_challenge_active_id(state) == "chasse"
	var total_hits := 0.0
	var weighted_reward := 0.0
	var kind_hits := {}
	for kind in ["normal", "golden", "ore", "vein", "boss"]:
		var w := float(weights.get(kind, 0.0))
		if w <= 0.0:
			continue
		var armor := _auto_block_armor(state, kind, depth)
		var dmg := base_damage * (1.0 - armor * (1.0 - armor_ignore))
		var hp := GameData.BASE_BLOCK_HP * float(GameData.BLOCK_KINDS[kind].hp)
		if kind == "boss":
			hp *= boss_hp_mult * (1.30 if chasse_boss else 1.0)
			dmg *= boss_mult
		var hits := maxf(1.0, ceilf(hp / maxf(0.0001, dmg)))
		kind_hits[kind] = hits
		total_hits += w * hits
		weighted_reward += w * hits * float(rewards.get(kind, 1.0))
	total_hits = maxf(1.0, total_hits)
	return {"hits": total_hits, "hit_reward": weighted_reward / total_hits, "kind_hits": kind_hits}


func _auto_break_rates(state: Dictionary) -> Dictionary:
	var depth := int(state.get("current_depth", 0))
	var mix := _auto_block_mix(state, depth)
	var weights: Dictionary = mix.weights
	var rewards: Dictionary = mix.rewards
	var boss_hp_mult := _boss_auto_hp_multiplier(state)
	var sentinel_strikes := 0.0
	var drill_strikes := 0.0
	var sentinel_hit_reward := 0.0
	var drill_hit_reward := 0.0
	var skh := {}
	var dkh := {}
	if sentinel_active(state):
		sentinel_strikes = 1.0 / sentinel_interval(state)
		var sinfo := _source_auto_info(state, depth, _sentinel_base_damage(state), 0.0, 1.0, boss_hp_mult, weights, rewards)
		sentinel_hit_reward = float(sinfo.hit_reward)
		skh = sinfo.kind_hits
	if drill_active(state):
		drill_strikes = 1.0 / drill_interval(state)
		var md := active_machine_mode_def(state, "drill")
		var dinfo := _source_auto_info(state, depth, _drill_base_damage(state), float(md.get("armor_ignore", 0.0)), float(md.get("boss_mult", 1.0)), boss_hp_mult, weights, rewards)
		drill_hit_reward = float(dinfo.hit_reward)
		dkh = dinfo.kind_hits
	var breaks_s := 0.0
	if sentinel_strikes > 0.0001 or drill_strikes > 0.0001:
		# Temps moyen par filon : les deux sources se partagent un filon à PV multiples.
		# Si une source le brise en un coup et que l'autre a besoin de plusieurs coups, seule la
		# source rapide détermine le temps (les coups partiels de l'autre ne raccourcissent rien).
		var total_time := 0.0
		for kind in ["normal", "golden", "ore", "vein", "boss"]:
			var w := float(weights.get(kind, 0.0))
			if w <= 0.0:
				continue
			var rs := sentinel_strikes / maxf(1.0, float(skh.get(kind, 999.0))) if sentinel_active(state) else 0.0
			var rd := drill_strikes / maxf(1.0, float(dkh.get(kind, 999.0))) if drill_active(state) else 0.0
			var hs := float(skh.get(kind, 999.0)) if sentinel_active(state) else 999.0
			var hd := float(dkh.get(kind, 999.0)) if drill_active(state) else 999.0
			var kind_rate := rs + rd
			if minf(hs, hd) <= 1.0 and maxf(hs, hd) > 1.0:
				kind_rate = maxf(rs, rd)
			total_time += w / maxf(0.0001, kind_rate)
		breaks_s = 1.0 / maxf(0.0001, total_time)
	return {
		"breaks_s": breaks_s, "sentinel_strikes": sentinel_strikes, "drill_strikes": drill_strikes,
		"reward_mult": float(mix.reward_mult), "sentinel_hit_reward": sentinel_hit_reward, "drill_hit_reward": drill_hit_reward,
	}


func expected_cores_per_break(state: Dictionary) -> float:
	var b := int(state.current_biome)
	var weights := _auto_mix_weights(state, int(state.get("current_depth", 0)))
	var base_boss := 1.0 + (1.0 if b >= 4 else 0.0)
	return float(weights.boss) * base_boss + float(weights.vein) * 1.5


func _offline_fever_factor(state: Dictionary, rates: Dictionary) -> float:
	## Part moyenne du temps passée en Ruée pendant une session automatique.
	var fg := etern_challenge_fever_gain_mult(state)
	var sentinel_strikes := float(rates.get("sentinel_strikes", 0.0))
	var drill_strikes := float(rates.get("drill_strikes", 0.0))
	var total_strikes := sentinel_strikes + drill_strikes
	if total_strikes <= 0.0001:
		return 1.0
	# Un coup qui fracture un filon rapporte FEVER_BREAK_GAIN au lieu du gain de frappe.
	var hit_gain := (sentinel_strikes * float(GameData.FEVER_AUTO_HIT_GAIN) + drill_strikes * 2.0) / total_strikes
	var meter_s := (sentinel_strikes * float(GameData.FEVER_AUTO_HIT_GAIN) + drill_strikes * 2.0
		+ float(rates.get("breaks_s", 0.0)) * (float(GameData.FEVER_BREAK_GAIN) - hit_gain)) * fg
	if meter_s <= 0.0001:
		return 1.0
	var dur := fever_duration(state)
	var duty := dur / (100.0 / meter_s + dur)
	return 1.0 + duty * (fever_multiplier(state) - 1.0)


func offline_shards_parts(state: Dictionary) -> Dictionary:
	## Ventilation des éclats hors-ligne : frappes automatiques (Sentinelle + Foreuse) et
	## production continue de l'Extracteur. Les deux parts incluent le multiplicateur hors-ligne.
	if not automation_active(state):
		return {"strikes": 0.0, "extractor": 0.0, "total": 0.0}
	var idx := int(state.current_biome)
	var depth := int(state.get("current_depth", 0))
	var n_reward := normal_reward(state, idx, depth)
	var sm := shards_multiplier(state)
	var auto_sps := 0.0
	var rates := _auto_break_rates(state)
	var exp_reward := float(rates.reward_mult)
	var conveyor_mult := conveyor_break_multiplier(state)
	var fever_factor := _offline_fever_factor(state, rates)
	# Les frappes automatiques utilisent l'espérance des filons (dorés, rares, veines, gardiens),
	# le mélange de récompenses réellement touché par chaque source, le multiplicateur de fracture
	# du convoyeur et une estimation de la Ruée.
	var auto_rate := float(rates.breaks_s) * exp_reward * conveyor_mult
	if sentinel_active(state):
		auto_rate += float(rates.sentinel_strikes) * float(rates.sentinel_hit_reward) * float(GameData.SENTINEL_AUTO_HIT_FRACTION)
	if drill_active(state):
		auto_rate += float(rates.drill_strikes) * float(rates.drill_hit_reward) * float(GameData.DRILL_AUTO_HIT_FRACTION)
	auto_sps = auto_rate * n_reward * sm * fever_factor
	var om := offline_multiplier(state)
	var strikes := auto_sps * om
	var extractor := extractor_pps(state) * om
	return {"strikes": strikes, "extractor": extractor, "total": strikes + extractor}


func offline_sps(state: Dictionary) -> float:
	return float(offline_shards_parts(state).total)


func offline_research_parts(state: Dictionary) -> Dictionary:
	## Ventilation du Savoir hors-ligne : Drones (dont le bonus forfaitaire hors-ligne) et fractures.
	var om := offline_multiplier(state)
	var drones := drone_rps(state) * om + float(machine_level(state, "drone")) * float(GameData.DRONE_OFFLINE_FLAT)
	var rates := _auto_break_rates(state)
	var break_gain := float(research_break_gain(state, int(state.current_biome), int(state.get("current_depth", 0))))
	var breaks := float(rates.breaks_s) * break_gain * om
	return {"drones": drones, "breaks": breaks, "total": drones + breaks}


func offline_research_s(state: Dictionary) -> float:
	return float(offline_research_parts(state).total)


func offline_cores_parts(state: Dictionary) -> Dictionary:
	## Ventilation des Noyaux hors-ligne : Raffinerie et fractures (gardiens et grandes veines).
	var om := offline_multiplier(state)
	var rates := _auto_break_rates(state)
	var refinery := refinery_cps(state) * om
	var breaks := float(rates.breaks_s) * expected_cores_per_break(state) * om
	return {"refinery": refinery, "breaks": breaks, "total": refinery + breaks}


func offline_cores_s(state: Dictionary) -> float:
	return float(offline_cores_parts(state).total)


func etern_challenge_fever_gain_mult(state: Dictionary) -> float:
	return 1.5 if eternal_challenge_active_id(state) == "fureur" else 1.0


func fever_duration(state: Dictionary) -> float:
	var dur := GameData.FEVER_DURATION + 2.0 * float(constellation_level(state, "ruee"))
	if eternal_challenge_active_id(state) == "fureur":
		dur = maxf(2.0, dur - 3.0)
	return dur


func fever_multiplier(state: Dictionary) -> float:
	return GameData.FEVER_MULT + 0.25 * float(constellation_level(state, "ruee"))


func is_fever(state: Dictionary, now: float) -> bool:
	return float(state.fever_end) > now


func fever_time_left(state: Dictionary, now: float) -> float:
	return maxf(0.0, float(state.fever_end) - now)


# ---------------------------------------------------------------------------
# Monnaies et codex
# ---------------------------------------------------------------------------

func _add_shards(state: Dictionary, amount: int) -> void:
	## Toutes les monnaies passent par les ajouts saturants : plafond MAX_ECONOMY_VALUE,
	## aucun débordement d'entier 64 bits ni résultat négatif, même sur une valeur corrompue.
	if amount <= 0:
		return
	var gain := mini(amount, int(GameData.MAX_ECONOMY_VALUE))
	state.shards = _saturating_add(int(state.shards), gain)
	state.run_shards_earned = _saturating_add(int(state.run_shards_earned), gain)
	state.stats.total_shards_earned = _saturating_add(int(state.stats.get("total_shards_earned", 0)), gain)
	if int(state.run_shards_earned) > int(state.stats.get("best_run_shards", 0)):
		state.stats.best_run_shards = int(state.run_shards_earned)
	_eternal_challenge_add(state, "shards", float(gain))


func _add_crystals(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var gain := mini(amount, int(GameData.MAX_ECONOMY_VALUE))
	state.crystals = _saturating_add(int(state.crystals), gain)
	state.stats.crystals_earned = _saturating_add(int(state.stats.get("crystals_earned", 0)), gain)


func _add_research(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var gain := mini(amount, int(GameData.MAX_ECONOMY_VALUE))
	state.research = _saturating_add(int(state.get("research", 0)), gain)
	state.stats.research_earned = _saturating_add(int(state.stats.get("research_earned", 0)), gain)


func _add_cores(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var gain := mini(amount, int(GameData.MAX_ECONOMY_VALUE))
	state.cores = _saturating_add(int(state.get("cores", 0)), gain)
	state.stats.cores_earned = _saturating_add(int(state.stats.get("cores_earned", 0)), gain)


func _add_stardust(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var gain := mini(amount, int(GameData.MAX_ECONOMY_VALUE))
	state.stardust = _saturating_add(int(state.stardust), gain)
	state.stats.stardust_earned = _saturating_add(int(state.stats.get("stardust_earned", 0)), gain)


func collection_count(state: Dictionary) -> int:
	var n := 0
	for id in GameData.all_ore_ids():
		if int(state.get("collection", {}).get(id, 0)) > 0:
			n += 1
	return n


func collection_total() -> int:
	return GameData.ORES.size()


func collection_completed_count(state: Dictionary) -> int:
	var n := 0
	for key in state.get("collection_completed", {}).keys():
		if bool(state.collection_completed[key]) and not String(key).begins_with("b:"):
			n += 1
	return n


func depth_collection_progress(state: Dictionary, biome_idx: int, depth_idx: int) -> Dictionary:
	var found := 0
	var total := 0
	var common_found := 0
	var rare_found := false
	var col: Dictionary = state.get("collection", {})
	for def in GameData.ORES:
		if int(def.biome) == biome_idx and int(def.depth) == depth_idx:
			total += 1
			var has := int(col.get(String(def.id), 0)) > 0
			if has:
				found += 1
				if bool(def.rare):
					rare_found = true
				else:
					common_found += 1
	return {"found": found, "total": total, "common_found": common_found, "rare_found": rare_found, "complete": found >= total and total > 0}


func biome_collection_complete(state: Dictionary, biome_idx: int) -> bool:
	if bool(state.get("collection_completed", {}).get("b:%d" % biome_idx, false)):
		return true
	for d in GameData.depth_count(biome_idx):
		if not bool(depth_collection_progress(state, biome_idx, d).complete):
			return false
	return true


func _record_ore(state: Dictionary, ore_id: String, events: Dictionary) -> bool:
	## Enregistre une découverte. Retourne true si c'est la première fois.
	var def := GameData.ore(ore_id)
	if def.is_empty():
		return false
	var b := int(def.biome)
	var d := int(def.depth)
	var col: Dictionary = state.collection
	var first := int(col.get(ore_id, 0)) <= 0
	col[ore_id] = int(col.get(ore_id, 0)) + 1
	if not first:
		return false
	var rare := bool(def.rare)
	var rewards := {"crystals": 2 if rare else 1, "cores": 1 if rare else 0, "research": 8 if rare else 4, "stardust": 0}
	var dkey := "%d:%d" % [b, d]
	var completed_depth := false
	var completed_biome := false
	if not bool(state.collection_completed.get(dkey, false)):
		var prog := depth_collection_progress(state, b, d)
		if bool(prog.complete):
			state.collection_completed[dkey] = true
			completed_depth = true
			rewards.crystals = int(rewards.crystals) + 2
			rewards.cores = int(rewards.cores) + 2
			rewards.research = int(rewards.research) + 15
			var bkey := "b:%d" % b
			var all_done := true
			for dd in GameData.depth_count(b):
				if not bool(state.collection_completed.get("%d:%d" % [b, dd], false)):
					all_done = false
					break
			if all_done and not bool(state.collection_completed.get(bkey, false)):
				state.collection_completed[bkey] = true
				completed_biome = true
				rewards.crystals = int(rewards.crystals) + 2
				rewards.cores = int(rewards.cores) + 2
				rewards.stardust = int(rewards.stardust) + 2
	_add_crystals(state, int(rewards.crystals))
	_add_cores(state, int(rewards.cores))
	_add_research(state, int(rewards.research))
	_add_stardust(state, int(rewards.stardust))
	state.stats.ores_discovered = collection_count(state)
	events["discovery"] = {
		"id": ore_id, "name": String(def.name), "rare": rare, "biome": b, "depth": d,
		"rewards": rewards, "completed_depth": completed_depth, "completed_biome": completed_biome,
		"depth_key": dkey, "depth_name": String(GameData.depth_def(b, d).name)
	}
	return true


# ---------------------------------------------------------------------------
# Ruée et fracture des blocs
# ---------------------------------------------------------------------------

func _trigger_fever(state: Dictionary, now: float, events: Dictionary) -> void:
	state.fever_end = now + fever_duration(state)
	state.fever_meter = 0.0
	state.stats.fevers_triggered = int(state.stats.fevers_triggered) + 1
	_eternal_challenge_add(state, "fevers", 1)
	if state.daily is Dictionary:
		state.daily.fevers = int(state.daily.get("fevers", 0)) + 1
	events.fever_started = true


func _check_fever(state: Dictionary, now: float, events: Dictionary) -> void:
	if float(state.fever_meter) >= 100.0 and not is_fever(state, now):
		_trigger_fever(state, now, events)


func _break_block(state: Dictionary, now: float, rng: RandomNumberGenerator, events: Dictionary, combo_mult_arg: float, source: String = "tap") -> void:
	var block: Dictionary = state.block
	var b := int(block.biome)
	var d := clampf(int(block.get("depth", 0)), 0, GameData.depth_count(b) - 1)
	var kind := String(block.kind)
	var pb: Dictionary = state.per_biome[b]
	var ev: Dictionary = active_event(state, now)
	var shard_event := 1.0 + float(ev.get("shard_add", 0.0))

	var mult := shards_multiplier(state) * combo_mult_arg * conveyor_break_multiplier(state) * shard_event
	if bool(events.get("fever_active", false)):
		mult *= fever_multiplier(state)
	if kind in ["golden", "ore", "vein"]:
		mult *= 1.0 + 0.12 * float(tech_level(state, "veines"))
	if source == "tap":
		mult *= 1.0 + 0.12 * float(tech_level(state, "elan"))
	var break_shards := _capped_value(max(1.0, float(block.reward) * mult), true)
	_add_shards(state, break_shards)

	var crystals_gained := 0
	var cores_gained := 0
	var research_gained := 0
	if kind == "golden":
		crystals_gained = _capped_value(max(1.0, 1.0 * crystal_multiplier(state)), true)
	elif kind == "boss":
		crystals_gained = _capped_value(max(1.0, float(2 + b) * crystal_multiplier(state)), true)
	elif kind == "ore":
		crystals_gained = _capped_value(max(1.0, 1.0 * crystal_multiplier(state)), true)
	elif kind == "vein":
		crystals_gained = _capped_value(max(1.0, 2.0 * crystal_multiplier(state)), true)
		cores_gained += 1 + (1 if rng.randf() < 0.5 else 0)
	if crystals_gained > 0:
		_add_crystals(state, crystals_gained)

	# Savoir gagné à chaque fracture.
	var r_gain := _capped_value(max(1.0, float(research_break_gain(state, b, d)) * (1.0 + float(ev.get("research_add", 0.0)))), true)
	_add_research(state, r_gain)
	research_gained += maxi(1, r_gain)

	state.stats.blocks_broken = int(state.stats.blocks_broken) + 1
	state.daily.blocks = int(state.daily.get("blocks", 0)) + 1
	pb.blocks_broken = int(pb.blocks_broken) + 1
	if state.get("biome_mastery", null) is Array and b < state.biome_mastery.size():
		var bm: Dictionary = state.biome_mastery[b]
		bm.blocks = int(bm.get("blocks", 0)) + 1
		if kind == "boss":
			bm.bosses = int(bm.get("bosses", 0)) + 1
	if kind == "boss":
		_eternal_challenge_add(state, "bosses", 1)
	if int(d) >= 1:
		_eternal_challenge_add(state, "depth_blocks", 1)
	# Contrats d'exploitation : progression propre au contrat, conservée quand on change de contrat principal.
	if kind == "vein":
		_contract_add(state, "veines")
	if kind == "boss":
		_contract_add(state, "gardien")
	if int(d) >= 1:
		_contract_add(state, "profondeur")
	if b >= 5:
		_contract_add(state, "faille")
	if kind in ["golden", "ore", "vein"] and machine_level(state, "conveyor") > 0 and machine_mode(state, "conveyor") == "tri":
		_contract_add(state, "tri")

	# Découvertes du codex.
	var ore_id := String(block.get("ore_id", ""))
	var rare_ore_id := String(GameData.ores_for_depth(b, int(d)).get("rare", ""))
	if kind == "normal" and ore_id != "":
		_record_ore(state, ore_id, events)
	if kind in ["ore", "vein", "boss"]:
		if kind == "boss":
			if bool(block.get("legendary", false)) or rng.randf() < 0.25:
				_record_ore(state, rare_ore_id, events)
		else:
			_record_ore(state, rare_ore_id if ore_id == "" else ore_id, events)

	# V3 : stock de minerais (distinct du Codex, qui garde les découvertes).
	var stock_mult := 1.0
	match b:
		0: stock_mult = 1.15
		1: stock_mult = 1.25
		5: stock_mult = 1.30
	if machine_level(state, "conveyor") > 0 and machine_mode(state, "conveyor") == "tri":
		stock_mult *= 1.25
	var stock_qty := 1
	match kind:
		"golden": stock_qty = 2
		"ore": stock_qty = 2
		"vein": stock_qty = 4
		"boss": stock_qty = 3
	var stock_id := ore_id if kind == "normal" else rare_ore_id
	if stock_id == "":
		stock_id = ore_id
	if stock_id != "" and not GameData.ore(stock_id).is_empty():
		var added := maxi(1, int(round(float(stock_qty) * stock_mult)))
		_add_ore_stock(state, stock_id, added)
	if kind in ["vein", "boss"] and ore_id != "" and ore_id != stock_id and not GameData.ore(ore_id).is_empty():
		_add_ore_stock(state, ore_id, maxi(1, int(round(stock_mult))))

	if kind == "golden":
		state.stats.goldens = int(state.stats.goldens) + 1
		state.daily.goldens = int(state.daily.get("goldens", 0)) + 1
		pb.blocks_since_boss = int(pb.blocks_since_boss) + 1
	elif kind == "boss":
		state.stats.bosses_defeated = int(state.stats.bosses_defeated) + 1
		state.daily.bosses = int(state.daily.get("bosses", 0)) + 1
		pb.bosses = int(pb.bosses) + 1
		pb.blocks_since_boss = 0
		var legendary := bool(block.get("legendary", false))
		if legendary:
			state.stats.legendary_bosses = int(state.stats.legendary_bosses) + 1
			events["legendary"] = true
			cores_gained += 2 + b / 2
		else:
			cores_gained += 1 + (1 if b >= 4 else 0)
		if bool(events.get("weak_point", false)):
			cores_gained += 1
		var relic_id := String(GameData.biome(b).relic_id)
		var owned := relic_level(state, relic_id)
		if owned <= 0:
			var first_guardian := int(pb.bosses) == 1
			if first_guardian or legendary or rng.randf() < 0.35:
				state.relics[relic_id] = 1
				state.stats.relics_found = int(state.stats.relics_found) + 1
				events.relic_drop = relic_id
				events.relic_new = true
				events.relic_first = first_guardian
		elif rng.randf() < 0.35 or legendary:
			var dup := 6 if legendary else 3
			_add_crystals(state, dup)
			crystals_gained += dup
			events.duplicate_relic = true
			events.duplicate_crystals = dup
	elif kind == "ore":
		state.stats.rare_blocks = int(state.stats.rare_blocks) + 1
		state.daily.rares = int(state.daily.get("rares", 0)) + 1
		pb.blocks_since_boss = int(pb.blocks_since_boss) + 1
	elif kind == "vein":
		state.stats.veins_broken = int(state.stats.veins_broken) + 1
		state.daily.veins = int(state.daily.get("veins", 0)) + 1
		pb.blocks_since_boss = int(pb.blocks_since_boss) + 1
	else:
		pb.blocks_since_boss = int(pb.blocks_since_boss) + 1

	# Découverte : récompenses créditées par _record_ore, reportées dans l'événement.
	var disc = events.get("discovery", {})
	if disc is Dictionary and not disc.is_empty():
		var rw: Dictionary = disc.rewards
		crystals_gained += int(rw.get("crystals", 0))
		cores_gained += int(rw.get("cores", 0))
		research_gained += int(rw.get("research", 0))

	# Noyaux : gardiens, veines, événements.
	cores_gained += int(ev.get("core_per_break", 0))
	if cores_gained > 0:
		var c_mult := 1.0 + float(ev.get("core_add", 0.0))
		cores_gained = _capped_value(max(1.0, float(cores_gained) * c_mult), true)
		_add_cores(state, cores_gained)

	events["duplicate_relic"] = bool(events.get("duplicate_relic", false))
	events["broke"] = true
	events["break_shards"] = break_shards
	events["shards_gained"] = int(events.get("shards_gained", 0)) + break_shards
	events["crystals_gained"] = crystals_gained
	events["cores_gained"] = int(events.get("cores_gained", 0)) + cores_gained
	events["research_gained"] = int(events.get("research_gained", 0)) + research_gained

	var next_block := _spawn_next(state, b, rng, "", int(d), now)
	events["new_block_kind"] = String(next_block.kind)
	events["new_block_name"] = String(next_block.name)
	events["new_block_legendary"] = bool(next_block.get("legendary", false))
	events["boss_spawned"] = String(next_block.kind) == "boss"

	if not bool(events.get("fever_active", false)):
		state.fever_meter = minf(100.0, float(state.fever_meter) + GameData.FEVER_BREAK_GAIN * etern_challenge_fever_gain_mult(state))
		_check_fever(state, now, events)

	_maybe_start_event(state, now, rng, events)


# ---------------------------------------------------------------------------
# Coups du joueur et frappes automatiques
# ---------------------------------------------------------------------------

func _base_event_fields(block: Dictionary) -> Dictionary:
	return {
		"source": "", "damage": 0.0, "crit": false, "hit_shards": 0,
		"break_shards": 0, "shards_gained": 0, "crystals_gained": 0, "cores_gained": 0, "research_gained": 0,
		"broke": false, "kind": String(block.get("kind", "normal")), "block_name": String(block.get("name", "")),
		"biome": int(block.get("biome", 0)), "depth": int(block.get("depth", 0)), "block_depth": int(block.get("depth", 0)),
		"fever_started": false, "fever_active": false, "combo": 0, "combo_prev": 0,
		"combo_raised": false, "combo_max": 0, "combo_maxed": false,
		"block_hp": float(block.get("hp", 0.0)), "block_max_hp": float(block.get("max_hp", 1.0)),
		"relic_drop": "", "relic_new": false, "duplicate_relic": false, "duplicate_crystals": 0,
		"new_block_kind": String(block.get("kind", "normal")), "new_block_name": String(block.get("name", "")),
		"new_block_legendary": false, "boss_spawned": false, "boss_phase": 0, "boss_phase_name": "",
		"boss_mechanic_desc": "", "legendary": false, "discovery": {}, "event_started": "", "weak_point": false
	}


func boss_damage_mult(state: Dictionary, block: Dictionary, source: String, crit: bool, now: float) -> float:
	if String(block.get("kind", "")) != "boss":
		return 1.0
	var phase := int(block.get("phase", 0))
	var mech := String(block.get("mechanic", GameData.biome(int(block.biome)).boss_mechanic))
	match mech:
		"voile":
			if phase >= 1 and source != "tap":
				return 0.5
		"maree":
			if phase == 1 and source == "tap":
				return 0.65
			if phase >= 2 and source != "tap":
				return 0.5
		"forge":
			if source != "tap":
				return maxf(0.35, 1.0 - 0.25 * float(phase))
			if crit and phase >= 1:
				return 1.2
		"nova":
			if fmod(maxf(0.0, now), 10.0) < 3.5:
				return 1.5
		"primordiale":
			if phase == 1 and source == "tap":
				return 0.70
			if phase >= 2 and source != "tap":
				return 0.5
	return 1.0


func _update_boss_phase(block: Dictionary, events: Dictionary) -> void:
	if String(block.get("kind", "")) != "boss" or float(block.get("hp", 0.0)) <= 0.001:
		return
	var before := int(block.get("phase", 0))
	var after := block_phase_for_hp(block)
	if after > before:
		block["phase"] = after
		var mech := String(block.get("mechanic", ""))
		events["boss_phase"] = after + 1
		events["boss_phase_name"] = boss_mechanic_name(mech)
		events["boss_mechanic_desc"] = boss_mechanic_desc(mech)


func tap(state: Dictionary, now: float, rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	if float(state.fever_end) > 0.0 and now >= float(state.fever_end):
		state.fever_end = 0.0

	var window := combo_window(state)
	var cmax := combo_max(state)
	var prev_combo := int(state.combo)
	var chain_alive := prev_combo > 0 and (now - float(state.last_hit_time)) <= window
	if chain_alive:
		state.combo = mini(prev_combo + 1, cmax)
	else:
		state.combo = 1
	state.last_hit_time = now
	state.last_tap_time = now
	var combo_now := int(state.combo)
	var combo_raised := chain_alive and combo_now > prev_combo
	var combo_maxed := combo_now >= cmax

	var ev: Dictionary = active_event(state, now)
	var active_fever := is_fever(state, now)
	state["last_now"] = now
	var combo_mult := 1.0 + float(mini(combo_now, cmax)) * combo_step(state) * (1.0 + float(ev.get("combo_add", 0.0)))
	var crit := rng.randf() < effective_crit_chance(state, now)
	var block: Dictionary = state.block
	var dmg := pickaxe_damage(state)
	if active_fever:
		dmg *= 1.0 + 0.20 * float(tech_level(state, "fureur"))
	if crit:
		dmg *= crit_multiplier(state)
	dmg *= boss_damage_mult(state, block, "tap", crit, now)
	dmg *= biome_tap_multiplier(state, block, now)
	var weak := weak_point_active(block, now)
	if weak:
		dmg *= weak_point_multiplier(block, now)
	block["hits_taken"] = clampi(int(block.get("hits_taken", 0)) + 1, 0, 9999)

	var old_hp := float(block.hp)
	block.hp = maxf(0.0, old_hp - dmg)
	var applied_damage := old_hp - float(block.hp)

	state.stats.taps = int(state.stats.taps) + 1
	state.stats.damage_dealt = float(state.stats.damage_dealt) + applied_damage
	if crit:
		state.stats.crits = int(state.stats.crits) + 1
		state.daily.crits = int(state.daily.get("crits", 0)) + 1
	state.daily.taps = int(state.daily.get("taps", 0)) + 1

	var events := _base_event_fields(block)
	events["source"] = "tap"
	events["damage"] = applied_damage
	events["crit"] = crit
	events["fever_active"] = active_fever
	events["combo"] = combo_now
	events["combo_prev"] = prev_combo
	events["combo_raised"] = combo_raised
	events["combo_max"] = cmax
	events["combo_maxed"] = combo_maxed
	events["weak_point"] = weak
	if weak:
		state.stats.weak_points_hit = int(state.stats.get("weak_points_hit", 0)) + 1
	events["block_hp"] = float(block.hp)
	events["block_max_hp"] = float(block.max_hp)

	var fm := fever_multiplier(state) if active_fever else 1.0
	var special := 1.0 + 0.12 * float(tech_level(state, "veines")) if String(block.kind) in ["golden", "ore", "vein"] else 1.0
	var active_bonus := 1.0 + 0.12 * float(tech_level(state, "elan"))
	var hit_shards := _capped_value(max(1.0, float(block.reward) * GameData.HIT_SHARD_FRACTION * shards_multiplier(state) * combo_mult * fm * (1.0 + float(ev.get("shard_add", 0.0))) * special * active_bonus), true)
	_add_shards(state, hit_shards)
	events["hit_shards"] = hit_shards
	events["shards_gained"] = hit_shards

	if float(block.hp) <= 0.001:
		_break_block(state, now, rng, events, combo_mult, "tap")
	else:
		_update_boss_phase(block, events)
		if not active_fever:
			state.fever_meter = minf(100.0, float(state.fever_meter) + GameData.FEVER_HIT_GAIN * etern_challenge_fever_gain_mult(state))
			_check_fever(state, now, events)
		events["block_hp"] = float(state.block.hp)
	return events


func _tick_boss_regen(state: Dictionary, now: float, delta: float) -> void:
	var block = state.get("block", {})
	if not (block is Dictionary) or String(block.get("kind", "")) != "boss" or float(block.get("hp", 0.0)) <= 0.001:
		return
	var phase := int(block.get("phase", 0))
	var mech := String(block.get("mechanic", ""))
	var active := (mech == "regeneration" and phase >= 1) or (mech == "primordiale" and phase >= 2)
	if not active:
		return
	if now - float(state.get("last_tap_time", -1000.0)) <= 2.0:
		return
	var max_hp := float(block.get("max_hp", 1.0))
	block["hp"] = minf(max_hp, float(block.hp) + max_hp * 0.02 * delta)


func _accumulate_passive(state: Dictionary, acc_key: String, rate: float, delta: float) -> int:
	## Convertit un taux continu en unités entières avec report fractionnaire sauvegardé.
	if rate <= 0.0 or delta <= 0.0:
		return 0
	var max_val := float(GameData.MAX_ECONOMY_VALUE)
	var acc := _safe_float(state.get(acc_key, 0.0), 0.0, 0.0, 0.999999) + rate * delta
	if not is_finite(acc) or acc >= max_val:
		state[acc_key] = 0.0
		return int(GameData.MAX_ECONOMY_VALUE)
	var gain := int(floor(acc))
	state[acc_key] = clampf(acc - float(gain), 0.0, 0.999999)
	return gain


func _tick_passive_production(state: Dictionary, delta: float) -> void:
	## Production continue des machines (Extracteur, Drones, Raffinerie) créditée en session active.
	## Le report fractionnaire (acc) évite toute perte d'arrondi et rend le total identique au
	## calcul hors-ligne à multiplicateur égal. Les événements ne s'appliquent pas à cette part,
	## comme dans le modèle hors-ligne qui raisonne en espérance.
	if delta <= 0.0:
		return
	var eff := minf(delta, 30.0)
	var shard_gain := _accumulate_passive(state, "extractor_acc", extractor_pps(state), eff)
	if shard_gain > 0:
		_add_shards(state, shard_gain)
	var research_gain := _accumulate_passive(state, "drone_acc", drone_rps(state), eff)
	if research_gain > 0:
		_add_research(state, research_gain)
	var core_gain := _accumulate_passive(state, "refinery_acc", refinery_cps(state), eff)
	if core_gain > 0:
		_add_cores(state, core_gain)


func tick_auto(state: Dictionary, now: float, rng: RandomNumberGenerator, delta: float) -> Array:
	## Avance les frappes automatiques (Sentinelle, Foreuse), la production continue de
	## l'empire, la régénération des gardiens et les minuteries. Retourne les événements produits.
	state["last_now"] = now
	if float(state.fever_end) > 0.0 and now >= float(state.fever_end):
		state.fever_end = 0.0
	var events: Array = []
	if delta <= 0.0:
		return events
	_tick_boss_regen(state, now, minf(delta, 5.0))
	if not automation_active(state):
		state.auto_timer = 0.0
		state.drill_timer = 0.0
		return events
	_tick_passive_production(state, delta)
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var eff_delta := minf(delta, 30.0) * event_speed_multiplier(state, now)
	if sentinel_active(state):
		var interval := sentinel_interval(state)
		state.auto_timer = minf(float(state.auto_timer) + eff_delta, interval * 8.0)
		var strikes := 0
		while float(state.auto_timer) >= interval and strikes < 8 and events.size() < 16:
			state.auto_timer = float(state.auto_timer) - interval
			events.append(_auto_strike(state, now, rng, "sentinel"))
			strikes += 1
	else:
		state.auto_timer = 0.0
	if drill_active(state):
		var d_interval := drill_interval(state)
		state.drill_timer = minf(float(state.drill_timer) + eff_delta, d_interval * 8.0)
		var d_strikes := 0
		while float(state.drill_timer) >= d_interval and d_strikes < 8 and events.size() < 16:
			state.drill_timer = float(state.drill_timer) - d_interval
			events.append(_auto_strike(state, now, rng, "drill"))
			d_strikes += 1
	else:
		state.drill_timer = 0.0
	return events


func _auto_strike(state: Dictionary, now: float, rng: RandomNumberGenerator, source: String = "sentinel") -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var active_fever := is_fever(state, now)
	var block: Dictionary = state.block
	var old_hp := float(block.hp)
	var is_drill := source == "drill"
	var dmg := drill_damage(state) if is_drill else sentinel_damage(state)
	var armor := clampf(float(block.get("armor", 0.0)), 0.0, 0.75)
	if is_drill:
		var md := active_machine_mode_def(state, "drill")
		if String(block.kind) == "boss":
			dmg *= float(md.get("boss_mult", 1.0))
		armor *= 1.0 - float(md.get("armor_ignore", 0.0))
	dmg *= (1.0 - armor) * boss_damage_mult(state, block, "auto", false, now)
	block.hp = maxf(0.0, old_hp - dmg)
	var applied := old_hp - float(block.hp)
	state.stats.damage_dealt = float(state.stats.damage_dealt) + applied

	var events := _base_event_fields(block)
	events["source"] = source
	events["damage"] = applied
	events["fever_active"] = active_fever
	events["combo"] = int(state.combo)
	events["block_hp"] = float(block.hp)
	var ev: Dictionary = active_event(state, now)
	var fm := fever_multiplier(state) if active_fever else 1.0
	var frac := float(GameData.DRILL_AUTO_HIT_FRACTION) if is_drill else float(GameData.SENTINEL_AUTO_HIT_FRACTION)
	var special := 1.0 + 0.12 * float(tech_level(state, "veines")) if String(block.kind) in ["golden", "ore", "vein"] else 1.0
	var hit_shards := _capped_value(max(1.0, float(block.reward) * frac * shards_multiplier(state) * fm * (1.0 + float(ev.get("shard_add", 0.0))) * special), true)
	_add_shards(state, hit_shards)
	events["hit_shards"] = hit_shards
	events["shards_gained"] = hit_shards

	if float(block.hp) <= 0.001:
		_break_block(state, now, rng, events, 1.0, "auto")
	else:
		_update_boss_phase(block, events)
		if not active_fever:
			state.fever_meter = minf(100.0, float(state.fever_meter) + (GameData.FEVER_AUTO_HIT_GAIN if not is_drill else 2.0) * etern_challenge_fever_gain_mult(state))
			_check_fever(state, now, events)
		events["block_hp"] = float(state.block.hp)
	return events


# ---------------------------------------------------------------------------
# Améliorations, reliques, constellations, biomes
# ---------------------------------------------------------------------------

func get_upgrade_cost(state: Dictionary, id: String) -> int:
	var def := GameData.upgrade(id)
	if def.is_empty():
		return -1
	var lvl := upgrade_level(state, id)
	return _capped_value(float(def.base_cost) * pow(float(def.growth), float(lvl)))


func buy_upgrade(state: Dictionary, id: String) -> bool:
	var cost := get_upgrade_cost(state, id)
	if cost < 0 or int(state.shards) < cost:
		return false
	state.shards = int(state.shards) - cost
	state.upgrades[id] = upgrade_level(state, id) + 1
	state.stats.upgrades_bought = int(state.stats.upgrades_bought) + 1
	if id == "sentinel" and upgrade_level(state, id) == 1:
		state.auto_timer = 0.0
	return true


func relic_refine_cost(state: Dictionary, id: String) -> int:
	var lvl := relic_level(state, id)
	if lvl <= 0 or lvl >= GameData.RELIC_MAX_LEVEL:
		return -1
	return 8 * lvl


func refine_relic(state: Dictionary, id: String) -> bool:
	var cost := relic_refine_cost(state, id)
	if cost < 0 or int(state.crystals) < cost:
		return false
	state.crystals = int(state.crystals) - cost
	state.relics[id] = relic_level(state, id) + 1
	return true


func constellation_cost(state: Dictionary, id: String) -> int:
	var def := GameData.constellation(id)
	return GameData.constellation_cost(def, constellation_level(state, id))


func buy_constellation(state: Dictionary, id: String) -> bool:
	var cost := constellation_cost(state, id)
	if cost < 0 or int(state.stardust) < cost:
		return false
	state.stardust = int(state.stardust) - cost
	state.constellations[id] = constellation_level(state, id) + 1
	return true


# ---------------------------------------------------------------------------
# Empire : machines, technologies, sceaux
# ---------------------------------------------------------------------------

func machine_cost(state: Dictionary, id: String) -> int:
	var def := GameData.machine(id)
	if def.is_empty():
		return -1
	var raw := float(def.base_cost) * pow(float(def.growth), float(machine_level(state, id))) * empire_scale(state)
	if not is_finite(raw) or raw >= float(GameData.MAX_ECONOMY_VALUE):
		return int(GameData.MAX_ECONOMY_VALUE)
	return int(ceil(raw))


func buy_machine(state: Dictionary, id: String) -> bool:
	var cost := machine_cost(state, id)
	if cost < 0 or int(state.shards) < cost:
		return false
	state.shards = int(state.shards) - cost
	state.machines[id] = machine_level(state, id) + 1
	state.stats.machines_bought = int(state.stats.machines_bought) + 1
	return true


func tech_cost_info(state: Dictionary, id: String) -> Dictionary:
	var def := GameData.tech(id)
	if def.is_empty():
		return {"research": -1, "cores": -1, "maxed": true}
	var lvl := tech_level(state, id)
	if lvl >= int(def.max_level):
		return {"research": -1, "cores": -1, "maxed": true}
	var research_raw := float(def.cost_base) * float(GameData.TECH_COST_SCALE) * pow(float(def.growth), float(lvl))
	var base_cores := int(def.get("cores", 0))
	var cores_raw := float(base_cores) * float(1 + lvl) * float(int(GameData.TECH_CORE_SCALE))
	return {
		"research": _capped_value(research_raw),
		"cores": _capped_value(cores_raw, true) if base_cores > 0 else 0, "maxed": false
	}


func tech_requirements_met(state: Dictionary, id: String) -> bool:
	var def := GameData.tech(id)
	if def.is_empty():
		return false
	if int(state.stats.prestiges) < int(def.get("prestige_req", 0)):
		return false
	for req in def.get("requires", []):
		var parts := String(req).split(":")
		if parts.size() != 2:
			continue
		if tech_level(state, parts[0]) < int(parts[1]):
			return false
	return true


func tech_lock_reason(state: Dictionary, id: String) -> String:
	var def := GameData.tech(id)
	if def.is_empty():
		return "Technologie inconnue."
	if tech_level(state, id) >= int(def.max_level):
		return "Niveau maximal atteint."
	var req_prestige := int(def.get("prestige_req", 0))
	if int(state.stats.prestiges) < req_prestige:
		return "Renaissance %d requise." % req_prestige
	for req in def.get("requires", []):
		var parts := String(req).split(":")
		if parts.size() == 2 and tech_level(state, parts[0]) < int(parts[1]):
			var other := GameData.tech(parts[0])
			return "Demande %s niveau %d." % [String(other.get("name", parts[0])), int(parts[1])]
	return ""


func can_buy_tech(state: Dictionary, id: String) -> bool:
	if not tech_requirements_met(state, id):
		return false
	var cost := tech_cost_info(state, id)
	if bool(cost.maxed) or int(cost.research) < 0:
		return false
	return int(state.research) >= int(cost.research) and int(state.cores) >= int(cost.cores)


func buy_tech(state: Dictionary, id: String) -> bool:
	if not can_buy_tech(state, id):
		return false
	var cost := tech_cost_info(state, id)
	state.research = int(state.research) - int(cost.research)
	state.cores = int(state.cores) - int(cost.cores)
	state.techs[id] = tech_level(state, id) + 1
	state.stats.techs_bought = int(state.stats.techs_bought) + 1
	return true


func seal_cost(state: Dictionary, id: String) -> int:
	var def := GameData.seal(id)
	if def.is_empty() or seal_level(state, id) >= int(def.max_level):
		return -1
	return int(def.cost_base) + int(def.cost_step) * seal_level(state, id)


func seal_requirements_met(state: Dictionary, id: String) -> bool:
	var def := GameData.seal(id)
	if def.is_empty():
		return false
	return int(state.stats.prestiges) >= int(def.get("prestige_req", 0))


func can_buy_seal(state: Dictionary, id: String) -> bool:
	var cost := seal_cost(state, id)
	if cost < 0 or not seal_requirements_met(state, id):
		return false
	return int(state.stardust) >= cost


func buy_seal(state: Dictionary, id: String) -> bool:
	if not can_buy_seal(state, id):
		return false
	var cost := seal_cost(state, id)
	state.stardust = int(state.stardust) - cost
	state.seals[id] = seal_level(state, id) + 1
	return true


func seal_lock_reason(state: Dictionary, id: String) -> String:
	var def := GameData.seal(id)
	if def.is_empty():
		return "Sceau inconnu."
	if seal_level(state, id) >= int(def.max_level):
		return "Sceau complet."
	var req := int(def.get("prestige_req", 0))
	if int(state.stats.prestiges) < req:
		return "Renaissance %d requise." % req
	return ""


# ---------------------------------------------------------------------------
# Poussière stellaire : puits permanent de fin de partie
# ---------------------------------------------------------------------------

func constellations_all_maxed(state: Dictionary) -> bool:
	for def in GameData.CONSTELLATIONS:
		if constellation_level(state, String(def.id)) < int(def.max_level):
			return false
	return true


func seals_all_maxed(state: Dictionary) -> bool:
	for def in GameData.SEALS:
		if seal_level(state, String(def.id)) < int(def.max_level):
			return false
	return true


func stardust_well_unlocked(state: Dictionary) -> bool:
	## Le puits s'ouvre quand toutes les constellations et tous les sceaux sont terminés.
	return constellations_all_maxed(state) and seals_all_maxed(state)


func stardust_well_level(state: Dictionary) -> int:
	return clampi(int(state.get("stardust_well_level", 0)), 0, GameData.STARDUST_WELL_MAX_LEVEL)


func stardust_well_multiplier(state: Dictionary) -> float:
	if not stardust_well_unlocked(state):
		return 1.0
	return 1.0 + float(GameData.STARDUST_WELL_BONUS_PER_LEVEL) * float(stardust_well_level(state))


func stardust_well_cost_info(state: Dictionary) -> Dictionary:
	var lvl := stardust_well_level(state)
	if lvl >= GameData.STARDUST_WELL_MAX_LEVEL:
		return {"level": lvl, "next_level": lvl, "cost": 0, "maxed": true}
	var raw := float(GameData.STARDUST_WELL_BASE_COST) * pow(float(GameData.STARDUST_WELL_COST_GROWTH), float(lvl))
	return {"level": lvl, "next_level": lvl + 1, "cost": _capped_value(raw, true), "maxed": false}


func can_buy_stardust_well(state: Dictionary) -> bool:
	if not stardust_well_unlocked(state):
		return false
	var info := stardust_well_cost_info(state)
	if bool(info.maxed):
		return false
	return int(state.stardust) >= int(info.cost)


func buy_stardust_well(state: Dictionary) -> bool:
	if not can_buy_stardust_well(state):
		return false
	var info := stardust_well_cost_info(state)
	state.stardust = int(state.stardust) - int(info.cost)
	state.stardust_well_level = int(info.next_level)
	return true


# ---------------------------------------------------------------------------
# Renaissance assistée
# ---------------------------------------------------------------------------

func _snap_assisted_pct(raw_pct: int) -> int:
	var lo := int(GameData.ASSISTED_PRESTIGE_MIN_PCT)
	var hi := int(GameData.ASSISTED_PRESTIGE_MAX_PCT)
	var step := maxi(1, int(GameData.ASSISTED_PRESTIGE_STEP))
	var clamped := clampi(raw_pct, lo, hi)
	var snapped := lo + int(round(float(clamped - lo) / float(step))) * step
	return clampi(snapped, lo, hi)


func _assisted_prestige_opt(state: Dictionary) -> Dictionary:
	var raw = state.get("assisted_prestige", {})
	return raw if raw is Dictionary else {}


func assisted_prestige_unlocked(state: Dictionary) -> bool:
	return constellation_level(state, "assistance") > 0


func assisted_prestige_enabled(state: Dictionary) -> bool:
	if not assisted_prestige_unlocked(state):
		return false
	return _as_bool(_assisted_prestige_opt(state).get("enabled", false))


func assisted_prestige_threshold_pct(state: Dictionary) -> int:
	return _snap_assisted_pct(int(_assisted_prestige_opt(state).get("threshold_pct", GameData.ASSISTED_PRESTIGE_DEFAULT_PCT)))


func assisted_prestige_confirm(state: Dictionary) -> bool:
	return _as_bool(_assisted_prestige_opt(state).get("confirm", true), true)


func assisted_prestige_target(state: Dictionary) -> int:
	## Éclats à réunir dans l'ère : un pourcentage du seuil de Renaissance (minimum 100 %).
	var pct := float(assisted_prestige_threshold_pct(state)) / 100.0
	return _capped_value(float(prestige_threshold(state)) * pct)


func assisted_prestige_ready(state: Dictionary) -> bool:
	return assisted_prestige_enabled(state) and int(state.get("run_shards_earned", 0)) >= assisted_prestige_target(state)


func set_assisted_prestige_enabled(state: Dictionary, enabled: bool) -> bool:
	if not assisted_prestige_unlocked(state):
		return false
	var opt: Dictionary = _assisted_prestige_opt(state).duplicate()
	opt["enabled"] = enabled
	state["assisted_prestige"] = opt
	return true


func set_assisted_prestige_threshold_pct(state: Dictionary, pct: int) -> bool:
	if not assisted_prestige_unlocked(state):
		return false
	var opt: Dictionary = _assisted_prestige_opt(state).duplicate()
	opt["threshold_pct"] = _snap_assisted_pct(pct)
	state["assisted_prestige"] = opt
	return true


func adjust_assisted_prestige_threshold(state: Dictionary, steps: int) -> bool:
	var next_pct := assisted_prestige_threshold_pct(state) + steps * int(GameData.ASSISTED_PRESTIGE_STEP)
	return set_assisted_prestige_threshold_pct(state, next_pct)


func set_assisted_prestige_confirm(state: Dictionary, confirm: bool) -> bool:
	if not assisted_prestige_unlocked(state):
		return false
	var opt: Dictionary = _assisted_prestige_opt(state).duplicate()
	opt["confirm"] = confirm
	state["assisted_prestige"] = opt
	return true


func try_auto_assisted_prestige(state: Dictionary) -> int:
	## Relance l'ère sans confirmation si l'option est active et le seuil atteint.
	if not assisted_prestige_ready(state) or assisted_prestige_confirm(state):
		return 0
	return prestige(state)


# ---------------------------------------------------------------------------
# Profondeurs et biomes
# ---------------------------------------------------------------------------

func depth_unlock_cost(state: Dictionary, biome_idx: int, depth_idx: int) -> int:
	if biome_idx < 0 or biome_idx >= GameData.BIOMES.size() or depth_idx <= 0 or depth_idx >= GameData.depth_count(biome_idx):
		return -1
	if depth_unlocked(state, biome_idx, depth_idx):
		return -1
	var discount := maxf(0.5, 1.0 - 0.08 * float(tech_level(state, "profondeur")))
	var base := int(GameData.depth_def(biome_idx, depth_idx).unlock_cost)
	return int(ceil(float(base) * discount))


func unlock_depth(state: Dictionary, biome_idx: int, depth_idx: int) -> bool:
	if biome_idx < 0 or biome_idx >= GameData.BIOMES.size():
		return false
	if not bool(state.biomes_unlocked[biome_idx]) or depth_idx <= 0 or depth_idx >= GameData.depth_count(biome_idx):
		return false
	if not depth_unlocked(state, biome_idx, depth_idx - 1):
		return false
	var cost := depth_unlock_cost(state, biome_idx, depth_idx)
	if cost < 0 or int(state.shards) < cost:
		return false
	state.shards = int(state.shards) - cost
	state.depths_unlocked[biome_idx][depth_idx] = true
	travel_depth(state, biome_idx, depth_idx)
	return true


func travel_depth(state: Dictionary, biome_idx: int, depth_idx: int) -> bool:
	if not depth_unlocked(state, biome_idx, depth_idx):
		return false
	state.current_biome = biome_idx
	state.current_depth = depth_idx
	state.empire_scale = maxf(float(state.get("empire_scale", 1.0)), zone_reward_multiplier(state))
	state.combo = 0
	state.last_hit_time = -1000.0
	state.last_tap_time = -1000.0
	state.auto_timer = 0.0
	state.drill_timer = 0.0
	state.active_event = {}
	_spawn_next(state, biome_idx, null, "", depth_idx)
	return true


func unlock_biome(state: Dictionary, idx: int) -> bool:
	if idx <= 0 or idx >= GameData.BIOMES.size():
		return false
	if bool(state.biomes_unlocked[idx]):
		return false
	var req_seal := String(GameData.biome(idx).get("requires_seal", ""))
	if req_seal != "" and seal_level(state, req_seal) <= 0:
		return false
	var cost := int(GameData.biome(idx).unlock_cost)
	if int(state.shards) < cost:
		return false
	state.shards = int(state.shards) - cost
	state.biomes_unlocked[idx] = true
	if idx < state.depths_unlocked.size():
		state.depths_unlocked[idx][0] = true
	travel_biome(state, idx)
	return true


func travel_biome(state: Dictionary, idx: int) -> bool:
	if idx < 0 or idx >= GameData.BIOMES.size():
		return false
	if not bool(state.biomes_unlocked[idx]):
		return false
	state.current_biome = idx
	state.current_depth = 0
	state.empire_scale = maxf(float(state.get("empire_scale", 1.0)), zone_reward_multiplier(state))
	state.combo = 0
	state.last_hit_time = -1000.0
	state.last_tap_time = -1000.0
	state.auto_timer = 0.0
	state.drill_timer = 0.0
	state.active_event = {}
	_spawn_next(state, idx, null, "", 0)
	return true


# ---------------------------------------------------------------------------
# Renaissance
# ---------------------------------------------------------------------------

func prestige_threshold(state: Dictionary) -> int:
	## Chaque Renaissance demande un peu plus d'éclats : les cycles restent signifiants.
	## Le seuil est plafonné pour ne jamais déborder l'entier 64 bits.
	var prestiges := maxi(0, int(state.get("stats", {}).get("prestiges", 0)))
	var raw := float(GameData.PRESTIGE_THRESHOLD) * pow(float(GameData.PRESTIGE_THRESHOLD_GROWTH), float(prestiges))
	if not is_finite(raw) or raw >= float(GameData.MAX_ECONOMY_VALUE):
		return int(GameData.MAX_ECONOMY_VALUE)
	return int(round(raw))


func can_prestige(state: Dictionary) -> bool:
	return int(state.run_shards_earned) >= prestige_threshold(state)


func prestige_reward(state: Dictionary) -> int:
	var threshold := float(prestige_threshold(state))
	var run := float(state.run_shards_earned)
	if run < threshold:
		return 0
	var raw := 3.0 * pow(run / threshold, 0.55) * stardust_well_multiplier(state)
	if not is_finite(raw) or raw >= float(GameData.MAX_ECONOMY_VALUE):
		return int(GameData.MAX_ECONOMY_VALUE)
	return maxi(1, int(floor(raw)))


func prestige(state: Dictionary) -> int:
	var reward := prestige_reward(state)
	if reward <= 0:
		return 0
	state.stats.best_run_shards = maxi(int(state.stats.best_run_shards), int(state.run_shards_earned))
	var heritage := constellation_level(state, "heritage")
	var next_doc := String(state.get("next_doctrine", ""))
	state.doctrine = next_doc if not GameData.doctrine(next_doc).is_empty() else ""
	state.shards = 0
	state.run_shards_earned = 0
	state.current_biome = 0
	state.current_depth = 0
	state.biomes_unlocked = [true, false, false, false, false, false]
	if seal_level(state, "cartographie") <= 0:
		state.depths_unlocked = _fresh_depths()
	else:
		for b in state.depths_unlocked.size():
			state.depths_unlocked[b][0] = bool(state.biomes_unlocked[b]) if b == 0 else bool(state.depths_unlocked[b][0])
	state.per_biome = _fresh_per_biome()
	state.upgrades = {"pickaxe": 3 * heritage, "resonance": 0, "sentinel": heritage, "fortune": 0}
	state.combo = 0
	state.last_hit_time = -1000.0
	state.last_tap_time = -1000.0
	state.fever_meter = 0.0
	state.fever_end = 0.0
	state.auto_timer = 0.0
	state.drill_timer = 0.0
	state.extractor_acc = 0.0
	state.drone_acc = 0.0
	state.refinery_acc = 0.0
	state.active_event = {}
	_add_stardust(state, reward)
	state.stats.prestiges = int(state.stats.prestiges) + 1
	state.block = _make_block(0, "normal", int(state.block_serial), 0, false, state)
	state.block_serial = int(state.block_serial) + 1
	return reward


# ---------------------------------------------------------------------------
# Offline
# ---------------------------------------------------------------------------

func apply_offline(state: Dictionary, now: float, max_seconds: int = -1) -> Dictionary:
	var last := float(state.get("last_seen", now))
	var elapsed := int(maxf(0.0, now - last))
	state.last_seen = now
	var cap := offline_cap_seconds(state) if max_seconds < 0 else max_seconds
	var empty_breakdown := {
		"shards_strikes": 0, "shards_extractor": 0, "research_drones": 0, "research_breaks": 0,
		"cores_refinery": 0, "cores_breaks": 0,
	}
	var empty := {
		"seconds": 0, "raw_seconds": elapsed, "shards": 0, "research": 0, "cores": 0,
		"rate": 0.0, "research_rate": 0.0, "core_rate": 0.0, "cap_seconds": cap,
		"breakdown": empty_breakdown,
	}
	if elapsed < 60 or not automation_active(state):
		return empty
	var capped := mini(elapsed, cap)
	var shard_parts := offline_shards_parts(state)
	var research_parts := offline_research_parts(state)
	var core_parts := offline_cores_parts(state)
	var rate := float(shard_parts.total)
	var r_rate := float(research_parts.total)
	var c_rate := float(core_parts.total)
	var gain := _capped_gain(rate, float(capped))
	var r_gain := _capped_gain(r_rate, float(capped))
	var c_gain := _capped_gain(c_rate, float(capped))
	if gain < 1 and r_gain < 1 and c_gain < 1:
		empty["rate"] = rate
		empty["research_rate"] = r_rate
		empty["core_rate"] = c_rate
		return empty
	_add_shards(state, gain)
	_add_research(state, r_gain)
	_add_cores(state, c_gain)
	# Ventilation lisible : la part continue est plafonnée, le reste revient aux frappes et fractures.
	var extractor_gain := _capped_gain(float(shard_parts.extractor), float(capped))
	var drones_gain := _capped_gain(float(research_parts.drones), float(capped))
	var refinery_gain := _capped_gain(float(core_parts.refinery), float(capped))
	var breakdown := {
		"shards_strikes": maxi(0, gain - extractor_gain), "shards_extractor": extractor_gain,
		"research_drones": drones_gain, "research_breaks": maxi(0, r_gain - drones_gain),
		"cores_refinery": refinery_gain, "cores_breaks": maxi(0, c_gain - refinery_gain),
	}
	return {
		"seconds": capped, "raw_seconds": elapsed, "shards": gain, "research": r_gain, "cores": c_gain,
		"rate": rate, "research_rate": r_rate, "core_rate": c_rate, "cap_seconds": cap,
		"breakdown": breakdown,
	}


# ---------------------------------------------------------------------------
# Quêtes, rituel et exploits
# ---------------------------------------------------------------------------

func ensure_daily(state: Dictionary, today: String, _yesterday: String = "") -> void:
	if String(state.daily.get("date", "")) == today \
		and String(state.quests.get("date", "")) == today \
		and state.quests.get("ids", []).size() == 3:
		return
	state.daily = _fresh_daily(today)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("block-miner-quests|" + today)
	var others: Array = []
	for def in GameData.QUESTS:
		if def.id != "taps":
			others.append(String(def.id))
	var picked: Array = ["taps"]
	for i in 2:
		var idx := rng.randi_range(0, others.size() - 1)
		picked.append(others[idx])
		others.remove_at(idx)
	state.quests = {"date": today, "ids": picked, "claimed": [false, false, false]}


func quest_progress(state: Dictionary, index: int) -> int:
	var ids: Array = state.quests.get("ids", [])
	if index < 0 or index >= ids.size():
		return 0
	var def := GameData.quest(String(ids[index]))
	if def.is_empty():
		return 0
	return mini(int(def.target), int(state.daily.get(String(def.stat), 0)))


func quest_shard_reward(state: Dictionary) -> int:
	return _capped_value(maxf(300.0, normal_reward(state) * 36.0), true)


func is_quest_claimable(state: Dictionary, index: int) -> bool:
	var ids: Array = state.quests.get("ids", [])
	var claimed: Array = state.quests.get("claimed", [])
	if index < 0 or index >= ids.size() or index >= claimed.size() or bool(claimed[index]):
		return false
	var def := GameData.quest(String(ids[index]))
	if def.is_empty():
		return false
	return quest_progress(state, index) >= int(def.target)


func claim_quest(state: Dictionary, index: int) -> Dictionary:
	if not is_quest_claimable(state, index):
		return {"ok": false}
	var ids: Array = state.quests.ids
	var def := GameData.quest(String(ids[index]))
	var crystals := int(def.crystals)
	var shards := quest_shard_reward(state)
	_add_crystals(state, crystals)
	_add_shards(state, shards)
	state.quests.claimed[index] = true
	state.stats.quests_claimed = int(state.stats.quests_claimed) + 1
	return {"ok": true, "shards": shards, "crystals": crystals, "title": String(def.title)}


func _blessing_next_streak(state: Dictionary, _today: String, yesterday: String) -> int:
	var b: Dictionary = state.blessing
	if String(b.last_date) == yesterday:
		return int(b.streak) + 1
	if String(b.last_date) != "" and int(b.streak) > 0:
		# Absence : la série ne redescend qu'à moitié, sans repartir de zéro.
		return maxi(1, int(ceil(float(b.streak) / 2.0)))
	return 1


func blessing_preview(state: Dictionary, today: String, yesterday: String) -> Dictionary:
	var claimable := String(state.blessing.last_date) != today
	var streak := _blessing_next_streak(state, today, yesterday) if claimable else maxi(1, int(state.blessing.streak))
	var cycle := posmod(streak - 1, 7)
	var base_shards: int = GameData.BLESSING_SHARDS[cycle]
	var scale := maxf(1.0, normal_reward(state) / GameData.BASE_BLOCK_REWARD * 0.45)
	return {
		"claimable": claimable,
		"streak": streak,
		"cycle_day": cycle + 1,
		"shards": _capped_value(maxf(float(base_shards), float(base_shards) * scale), true),
		"crystals": int(GameData.BLESSING_CRYSTALS[cycle])
	}


func claim_blessing(state: Dictionary, today: String, yesterday: String) -> Dictionary:
	if String(state.blessing.last_date) == today:
		return {"ok": false}
	var preview := blessing_preview(state, today, yesterday)
	var shards := int(preview.shards)
	var crystals := int(preview.crystals)
	_add_shards(state, shards)
	_add_crystals(state, crystals)
	state.blessing = {"streak": int(preview.streak), "last_date": today}
	state.stats.blessings_claimed = int(state.stats.blessings_claimed) + 1
	return {"ok": true, "shards": shards, "crystals": crystals, "streak": int(preview.streak), "cycle_day": int(preview.cycle_day)}


func _stat_value(state: Dictionary, stat: String) -> int:
	match stat:
		"relics_owned":
			return relics_owned(state)
		"biomes_unlocked":
			return biomes_owned(state)
		"depths_unlocked":
			return depths_owned(state)
		"ores_discovered":
			return maxi(collection_count(state), int(state.stats.get("ores_discovered", 0)))
		"techs_bought":
			return maxi(techs_total(state), int(state.stats.get("techs_bought", 0)))
		"machines_bought":
			return maxi(machines_total(state), int(state.stats.get("machines_bought", 0)))
		"seals_owned":
			return maxi(seals_owned_total(state), int(state.stats.get("seals_owned", 0)))
		"collections_done":
			return maxi(collection_completed_count(state), int(state.stats.get("collections_done", 0)))
		"faille_unlocked":
			return 1 if bool(state.biomes_unlocked[5]) else 0
		_:
			return int(state.stats.get(stat, 0))


func achievement_value(state: Dictionary, def: Dictionary) -> int:
	return _stat_value(state, String(def.stat))


func achievement_progress(state: Dictionary, def: Dictionary) -> int:
	return mini(int(def.target), achievement_value(state, def))


func is_achievement_claimable(state: Dictionary, def: Dictionary) -> bool:
	if bool(state.achievements_claimed.get(String(def.id), false)):
		return false
	return achievement_value(state, def) >= int(def.target)


func _credit_rewards(state: Dictionary, rewards: Dictionary) -> void:
	_add_crystals(state, int(rewards.get("crystals", 0)))
	_add_cores(state, int(rewards.get("cores", 0)))
	_add_research(state, int(rewards.get("research", 0)))
	_add_stardust(state, int(rewards.get("stardust", 0)))


func claim_achievement(state: Dictionary, id: String) -> bool:
	var def := GameData.achievement(id)
	if def.is_empty() or not is_achievement_claimable(state, def):
		return false
	_credit_rewards(state, def)
	state.achievements_claimed[String(id)] = true
	state.stats.achievements_claimed = int(state.stats.achievements_claimed) + 1
	return true


func milestone_value(state: Dictionary, def: Dictionary) -> int:
	return _stat_value(state, String(def.get("stat", "")))


func milestone_progress(state: Dictionary, def: Dictionary) -> int:
	return mini(int(def.target), milestone_value(state, def))


func is_milestone_claimable(state: Dictionary, def: Dictionary) -> bool:
	if bool(state.milestones_claimed.get(String(def.id), false)):
		return false
	return milestone_value(state, def) >= int(def.target)


func claim_milestone(state: Dictionary, id: String) -> bool:
	var def := GameData.milestone(id)
	if def.is_empty() or not is_milestone_claimable(state, def):
		return false
	var rewards: Dictionary = def.get("reward", {})
	_credit_rewards(state, rewards)
	state.milestones_claimed[String(id)] = true
	state.stats.milestones_claimed = int(state.stats.get("milestones_claimed", 0)) + 1
	return true


func claimable_milestones(state: Dictionary) -> int:
	var n := 0
	for def in GameData.MILESTONES:
		if is_milestone_claimable(state, def):
			n += 1
	return n


func has_any_claim(state: Dictionary, today: String, yesterday: String) -> bool:
	if blessing_preview(state, today, yesterday).claimable:
		return true
	if is_challenge_claimable(state):
		return true
	if can_claim_any_eternal_challenge(state):
		return true
	if can_claim_any_mastery(state):
		return true
	var ids: Array = state.quests.get("ids", [])
	for i in ids.size():
		if is_quest_claimable(state, i):
			return true
	for def in GameData.ACHIEVEMENTS:
		if is_achievement_claimable(state, def):
			return true
	if claimable_milestones(state) > 0:
		return true
	return false


# ---------------------------------------------------------------------------
# V3 — Doctrines, biomes, modes de machines et atelier de raffinage
# ---------------------------------------------------------------------------

func active_doctrine(state: Dictionary) -> Dictionary:
	return GameData.doctrine(String(state.get("doctrine", "")))


func next_doctrine_def(state: Dictionary) -> Dictionary:
	return GameData.doctrine(String(state.get("next_doctrine", "")))


func doctrine_mod(state: Dictionary, key: String, default: float = 0.0) -> float:
	var def := active_doctrine(state)
	return float(def.get(key, default))


func choose_doctrine(state: Dictionary, id: String) -> bool:
	## Choisit la doctrine du prochain cycle. Avant la première Renaissance, elle s'applique tout de suite.
	if id != "" and GameData.doctrine(id).is_empty():
		return false
	var prev := String(state.get("next_doctrine", ""))
	state["next_doctrine"] = id
	if int(state.get("stats", {}).get("prestiges", 0)) <= 0:
		if String(state.get("doctrine", "")) != id:
			state.stats.doctrines_chosen = int(state.stats.get("doctrines_chosen", 0)) + 1
		state["doctrine"] = id
	elif prev != id:
		state.stats.doctrines_chosen = int(state.stats.get("doctrines_chosen", 0)) + 1
	return true


func biome_passive(biome_idx: int) -> Dictionary:
	if biome_idx < 0 or biome_idx >= GameData.BIOME_PASSIVES.size():
		return {}
	return GameData.BIOME_PASSIVES[biome_idx]


func biome_machine_multiplier(state: Dictionary, now: float = -1.0) -> float:
	## Identité mécanique des sanctuaires sur le rendement des machines.
	var idx := int(state.get("current_biome", 0))
	var dep := int(state.get("current_depth", 0))
	var t := float(state.get("last_now", 0.0)) if now < 0.0 else now
	match idx:
		2:
			return clampf(1.0 + (0.08 + 0.02 * float(dep)) * sin(t / 30.0), 0.80, 1.20)
		3:
			return 1.12 + 0.04 * float(dep)
		_:
			return 1.0


func biome_tap_multiplier(state: Dictionary, block: Dictionary, now: float) -> float:
	## Identité mécanique des sanctuaires sur les frappes manuelles.
	var b := int(block.get("biome", state.get("current_biome", 0)))
	var dep := int(block.get("depth", state.get("current_depth", 0)))
	match b:
		4:
			if fmod(maxf(0.0, now), 10.0) < 3.5:
				return 1.15 + 0.05 * float(dep)
		5:
			return 1.0 + 0.04 * float(mini(int(block.get("hits_taken", 0)), 5))
	return 1.0


func weak_point_active(block: Dictionary, now: float) -> bool:
	## Point faible d'un gardien : fenêtre de 4 s toutes les 14 s, visible et frappable au doigt.
	if String(block.get("kind", "")) != "boss":
		return false
	return fmod(maxf(0.0, now), 14.0) >= 10.0


func weak_point_multiplier(block: Dictionary, now: float) -> float:
	return 1.6 if weak_point_active(block, now) else 1.0


func machine_mode(state: Dictionary, machine_id: String) -> String:
	var raw := String(state.get("machine_modes", {}).get(machine_id, ""))
	if not GameData.machine_mode_def(machine_id, raw).is_empty():
		return raw
	var modes = GameData.MACHINE_MODES.get(machine_id, [])
	return String(modes[0].id) if modes is Array and modes.size() > 0 else ""


func active_machine_mode_def(state: Dictionary, machine_id: String) -> Dictionary:
	if machine_level(state, machine_id) <= 0:
		return {}
	return GameData.machine_mode_def(machine_id, machine_mode(state, machine_id))


func set_machine_mode(state: Dictionary, machine_id: String, mode_id: String) -> bool:
	if machine_level(state, machine_id) <= 0 or GameData.machine_mode_def(machine_id, mode_id).is_empty():
		return false
	var modes: Dictionary = state.get("machine_modes", {}) if state.get("machine_modes", {}) is Dictionary else {}
	modes[machine_id] = mode_id
	state["machine_modes"] = modes
	return true


func cycle_machine_mode(state: Dictionary, machine_id: String) -> bool:
	if machine_level(state, machine_id) <= 0:
		return false
	var modes = GameData.MACHINE_MODES.get(machine_id, [])
	if not (modes is Array) or modes.is_empty():
		return false
	var cur := machine_mode(state, machine_id)
	var idx := 0
	for i in modes.size():
		if String(modes[i].id) == cur:
			idx = i
			break
	return set_machine_mode(state, machine_id, String(modes[(idx + 1) % modes.size()].id))


func machine_has_module(state: Dictionary, machine_id: String) -> bool:
	return bool(state.get("machine_modules", {}).get(machine_id, false))


func machine_module_output(state: Dictionary, machine_id: String) -> float:
	if not machine_has_module(state, machine_id):
		return 1.0
	return float(GameData.module_def("optimisation").get("output_mult", 1.15))


func machine_module_power(state: Dictionary, machine_id: String) -> float:
	if not machine_has_module(state, machine_id):
		return 1.0
	return float(GameData.module_def("optimisation").get("power_mult", 0.90))


func install_module(state: Dictionary, machine_id: String) -> bool:
	if machine_level(state, machine_id) <= 0 or machine_has_module(state, machine_id):
		return false
	if int(state.get("module_kits", 0)) <= 0:
		return false
	state.module_kits = int(state.module_kits) - 1
	var mods: Dictionary = state.get("machine_modules", {}) if state.get("machine_modules", {}) is Dictionary else {}
	mods[machine_id] = true
	state["machine_modules"] = mods
	return true


func _add_ore_stock(state: Dictionary, ore_id: String, qty: int) -> void:
	if qty <= 0 or GameData.ore(ore_id).is_empty():
		return
	var stock: Dictionary = state.get("ore_stock", {}) if state.get("ore_stock", {}) is Dictionary else {}
	var mined: Dictionary = state.get("ore_mined", {}) if state.get("ore_mined", {}) is Dictionary else {}
	stock[ore_id] = clampi(int(stock.get(ore_id, 0)) + qty, 0, 1000000000)
	mined[ore_id] = clampi(int(mined.get(ore_id, 0)) + qty, 0, 1000000000)
	state["ore_stock"] = stock
	state["ore_mined"] = mined


func _add_ore_to_stock_only(state: Dictionary, ore_id: String, qty: int) -> void:
	if qty <= 0 or GameData.ore(ore_id).is_empty():
		return
	var stock: Dictionary = state.get("ore_stock", {}) if state.get("ore_stock", {}) is Dictionary else {}
	stock[ore_id] = clampi(int(stock.get(ore_id, 0)) + qty, 0, 1000000000)
	state["ore_stock"] = stock


func ore_stock_total(state: Dictionary) -> int:
	var n := 0
	for id in GameData.all_ore_ids():
		n += int(state.get("ore_stock", {}).get(id, 0))
	return n


func ore_category_stock(state: Dictionary, category: String) -> int:
	var n := 0
	var stock: Dictionary = state.get("ore_stock", {}) if state.get("ore_stock", {}) is Dictionary else {}
	for def in GameData.ORES:
		if GameData.ore_category(def) == category:
			n += int(stock.get(String(def.id), 0))
	return n


func _grant_ore_category(state: Dictionary, category: String, qty: int) -> Dictionary:
	var ids: Array = []
	for def in GameData.ORES:
		if GameData.ore_category(def) == category:
			ids.append(String(def.id))
	var granted := {}
	if ids.is_empty() or qty <= 0:
		return granted
	var start := posmod(int(state.get("block_serial", 0)), ids.size())
	for i in qty:
		var oid := String(ids[(start + i) % ids.size()])
		_add_ore_to_stock_only(state, oid, 1)
		granted[oid] = int(granted.get(oid, 0)) + 1
	return granted


func _consume_ore_category(state: Dictionary, category: String, qty: int) -> bool:
	if qty <= 0:
		return true
	if ore_category_stock(state, category) < qty:
		return false
	var left := qty
	var stock: Dictionary = state.get("ore_stock", {}) if state.get("ore_stock", {}) is Dictionary else {}
	for def in GameData.ORES:
		if left <= 0:
			break
		if GameData.ore_category(def) != category:
			continue
		var oid := String(def.id)
		var have := int(stock.get(oid, 0))
		var take := mini(have, left)
		if take > 0:
			stock[oid] = have - take
			left -= take
	state["ore_stock"] = stock
	return left <= 0


func recipe_lock_reason(state: Dictionary, id: String) -> String:
	var def := GameData.recipe(id)
	if def.is_empty():
		return "Recette inconnue."
	match String(def.get("unlock", "")):
		"rare":
			var found := false
			for o in GameData.ORES:
				if bool(o.rare) and int(state.get("collection", {}).get(String(o.id), 0)) > 0:
					found = true
					break
			if not found:
				return "Découvre un minerai rare."
		"energetique":
			if not bool(state.biomes_unlocked[2]):
				return "Atteins l'Abîme Saphir."
		"machines":
			if machines_total(state) < 3:
				return "Possède 3 améliorations de machines."
		"faille":
			if not bool(state.biomes_unlocked[5]):
				return "Découvre la Faille Primordiale."
	return ""


func recipe_unlocked(state: Dictionary, id: String) -> bool:
	return not GameData.recipe(id).is_empty() and recipe_lock_reason(state, id) == ""


func recipe_cost(state: Dictionary, id: String) -> Dictionary:
	var def := GameData.recipe(id)
	var out := {}
	if def.is_empty():
		return out
	var mult := doctrine_mod(state, "refine_cost_mult", 1.0)
	var costs: Dictionary = def.get("cost", {})
	for cat in costs.keys():
		out[String(cat)] = maxi(1, int(ceil(float(costs[cat]) * mult)))
	return out


func refine_yield_multiplier(state: Dictionary) -> float:
	var ym := doctrine_mod(state, "refine_yield", 1.0)
	if machine_level(state, "refinery") > 0 and machine_mode(state, "refinery") == "specialise":
			ym *= 1.10
	return ym


func recipe_output_info(state: Dictionary, id: String) -> Dictionary:
	var def := GameData.recipe(id)
	if def.is_empty():
		return {"out": "", "amount": 0}
	var ym := refine_yield_multiplier(state)
	var out := String(def.out)
	var amount := 1
	match out:
		"shards":
			amount = _capped_value(maxf(1.0, normal_reward(state) * 12.0 * shards_multiplier(state) * ym), true)
		"research":
			var b := int(state.current_biome)
			var d := int(state.get("current_depth", 0))
			amount = _capped_value(maxf(1.0, float(research_break_gain(state, b, d)) * 18.0 * ym), true)
		"crystal":
			amount = maxi(1, int(round(2.0 * ym)))
		"module":
			amount = maxi(1, int(ceil(1.0 * ym - 0.01)))
		"stardust":
			amount = maxi(1, int(ceil(1.0 * ym - 0.01)))
	return {"out": out, "amount": amount}


func can_refine(state: Dictionary, id: String) -> bool:
	if not recipe_unlocked(state, id):
		return false
	var costs := recipe_cost(state, id)
	for cat in costs.keys():
		if ore_category_stock(state, String(cat)) < int(costs[cat]):
			return false
	return not costs.is_empty()


func refine(state: Dictionary, id: String) -> Dictionary:
	if not can_refine(state, id):
		return {"ok": false}
	var costs := recipe_cost(state, id)
	for cat in costs.keys():
		if not _consume_ore_category(state, String(cat), int(costs[cat])):
			return {"ok": false}
	var info := recipe_output_info(state, id)
	var amount := int(info.amount)
	match String(info.out):
		"shards":
			_add_shards(state, amount)
		"research":
			_add_research(state, amount)
		"crystal":
			_add_crystals(state, amount)
		"module":
			state.module_kits = mini(9999, _saturating_add(int(state.get("module_kits", 0)), amount))
		"stardust":
			_add_stardust(state, amount)
	state.stats.ores_refined = _saturating_add(int(state.stats.get("ores_refined", 0)), 1)
	_contract_add(state, "atelier")
	return {"ok": true, "out": String(info.out), "amount": amount}


# ---------------------------------------------------------------------------
# V3 — Spécialisations éternelles
# ---------------------------------------------------------------------------

func eternal_spec_level(state: Dictionary, id: String) -> int:
	var def := GameData.eternal_spec(id)
	if def.is_empty():
		return 0
	return clampi(int(state.get("eternal_specs", {}).get(id, 0)), 0, int(def.max_level))


func eternal_spec_unlocked(state: Dictionary, id: String) -> bool:
	return not GameData.eternal_spec(id).is_empty() and eternal_unlocked(state) and eternal_level(state) >= 1


func eternal_spec_cost_info(state: Dictionary, id: String) -> Dictionary:
	var def := GameData.eternal_spec(id)
	if def.is_empty():
		return {"level": 0, "next_level": 0, "maxed": true, "unlocked": false, "cores": 0, "research": 0}
	var lvl := eternal_spec_level(state, id)
	if lvl >= int(def.max_level):
		return {"level": lvl, "next_level": lvl, "maxed": true, "unlocked": eternal_spec_unlocked(state, id), "cores": 0, "research": 0}
	var factor := pow(float(def.growth), float(lvl))
	return {
		"level": lvl, "next_level": lvl + 1, "maxed": false,
		"unlocked": eternal_spec_unlocked(state, id),
		"cores": _capped_value(float(def.cost_cores) * factor, true),
		"research": _capped_value(float(def.cost_research) * factor, true),
	}


func can_buy_eternal_spec(state: Dictionary, id: String) -> bool:
	if not eternal_spec_unlocked(state, id):
		return false
	var info := eternal_spec_cost_info(state, id)
	if bool(info.maxed):
		return false
	return int(state.get("cores", 0)) >= int(info.cores) and int(state.get("research", 0)) >= int(info.research)


func buy_eternal_spec(state: Dictionary, id: String) -> bool:
	if not can_buy_eternal_spec(state, id):
		return false
	var info := eternal_spec_cost_info(state, id)
	state.cores = int(state.cores) - int(info.cores)
	state.research = int(state.research) - int(info.research)
	var specs: Dictionary = state.get("eternal_specs", {}) if state.get("eternal_specs", {}) is Dictionary else {}
	specs[id] = int(info.next_level)
	state["eternal_specs"] = specs
	state.stats.specs_bought = int(state.stats.get("specs_bought", 0)) + 1
	return true


func eternal_has_any_spec(state: Dictionary) -> bool:
	for def in GameData.ETERNAL_SPECS:
		if eternal_spec_level(state, String(def.id)) > 0:
			return true
	return false


func eternal_respec_cost(_state: Dictionary) -> int:
	return int(GameData.ETERNAL_RESPEC_CORES)


func can_respec_eternal_specs(state: Dictionary) -> bool:
	return eternal_has_any_spec(state) and int(state.get("cores", 0)) >= eternal_respec_cost(state)


func respec_eternal_specs(state: Dictionary) -> bool:
	if not can_respec_eternal_specs(state):
		return false
	state.cores = int(state.cores) - eternal_respec_cost(state)
	var specs := {}
	for def in GameData.ETERNAL_SPECS:
		specs[String(def.id)] = 0
	state["eternal_specs"] = specs
	return true


# ---------------------------------------------------------------------------
# V3 — Expéditions de la Faille
# ---------------------------------------------------------------------------

func _sanitize_expeditions(raw) -> Dictionary:
	var out := {"wins": 0, "active": {}}
	if not (raw is Dictionary):
		return out
	out.wins = clampi(int(raw.get("wins", 0)), 0, 1000000)
	var active = raw.get("active", {})
	if not (active is Dictionary) or active.is_empty():
		return out
	var seed_v := int(active.get("seed", -1))
	if seed_v < 0 or seed_v > 2147483647:
		return out
	var diff := clampi(int(active.get("difficulty", 0)), 0, GameData.EXPEDITION_DIFFICULTIES.size() - 1)
	var ddef := GameData.expedition_difficulty(diff)
	var total := int(active.get("total", 0))
	var idx := int(active.get("index", -1))
	if total != int(ddef.rooms) or idx < 0 or idx >= total:
		return out
	var template = GameData.EXPEDITION_ROOMS.get(total, [])
	if not (template is Array) or idx >= template.size():
		return out
	var kind := String(active.get("kind", ""))
	var phase := String(active.get("phase", ""))
	if kind != String(template[idx]) or phase not in ["combat", "buff"]:
		return out
	var hp := _safe_float(active.get("hp", 0.0), 0.0, 0.0, 1.0e15)
	var max_hp := _safe_float(active.get("max_hp", 0.0), 0.0, 0.0, 1.0e15)
	if kind == "reward":
		if phase != "buff":
			return out
		var raw_opts = active.get("buff_options", [])
		if not (raw_opts is Array) or raw_opts.is_empty() or raw_opts.size() > 3:
			return out
		var clean_opts := []
		for o in raw_opts:
			if not GameData.expedition_buff(String(o)).is_empty():
				clean_opts.append(String(o))
		if clean_opts.is_empty():
			return out
		active["buff_options"] = clean_opts
		active["hp"] = 0.0
		active["max_hp"] = 0.0
	else:
		if phase != "combat" or max_hp <= 0.0:
			return out
		active["hp"] = clampf(hp, 0.01, max_hp)
		active["max_hp"] = max_hp
	var raw_buffs = active.get("buffs", [])
	var clean_buffs := []
	if raw_buffs is Array:
		for bid in raw_buffs:
			if not GameData.expedition_buff(String(bid)).is_empty() and clean_buffs.size() < 30:
				clean_buffs.append(String(bid))
	active["buffs"] = clean_buffs
	active["seed"] = seed_v
	active["difficulty"] = diff
	active["total"] = total
	active["index"] = idx
	active["kind"] = kind
	active["phase"] = phase
	active["name"] = String(active.get("name", "Salle"))
	active["desc"] = String(active.get("desc", ""))
	active["event_bonus"] = clampf(_safe_float(active.get("event_bonus", 1.0), 1.0, 1.0, 3.0), 1.0, 3.0)
	out.active = active
	return out


func expeditions_unlocked(state: Dictionary) -> bool:
	return bool(state.get("biomes_unlocked", [true])[5]) if state.get("biomes_unlocked", []).size() > 5 else false


func expedition_wins(state: Dictionary) -> int:
	var exp_state = state.get("expeditions", {})
	if not (exp_state is Dictionary):
		return 0
	return clampi(int(exp_state.get("wins", 0)), 0, 1000000)


func expedition_difficulty_unlocked(state: Dictionary, idx: int) -> bool:
	if idx < 0 or idx >= GameData.EXPEDITION_DIFFICULTIES.size():
		return false
	if not expeditions_unlocked(state):
		return false
	return expedition_wins(state) >= int(GameData.expedition_difficulty(idx).get("unlock_wins", 0))


func expedition_active(state: Dictionary) -> Dictionary:
	var exp_state = state.get("expeditions", {})
	if not (exp_state is Dictionary):
		return {}
	var active = exp_state.get("active", {})
	return active if active is Dictionary else {}


func _expedition_buff_mods(_state: Dictionary, active: Dictionary) -> Dictionary:
	var mods := {"damage_mult": 1.0, "crit_add": 0.0, "crit_mult_add": 0.0, "guardian_mult": 1.0, "reward_mult": 1.0, "boss_hp_mult": 1.0}
	var buffs = active.get("buffs", [])
	if not (buffs is Array):
		return mods
	for bid in buffs:
		match String(bid):
			"pic":
				mods.damage_mult = float(mods.damage_mult) * 1.60
			"crit":
				mods.crit_add = float(mods.crit_add) + 0.15
				mods.crit_mult_add = float(mods.crit_mult_add) + 0.5
			"gardien":
				mods.guardian_mult = float(mods.guardian_mult) * 1.35
			"butin":
				mods.reward_mult = float(mods.reward_mult) * 1.30
			"soin":
				mods.boss_hp_mult = float(mods.boss_hp_mult) * 0.85
			"elan":
				mods.damage_mult = float(mods.damage_mult) * 1.15
	return mods


func expedition_reward_scale(state: Dictionary, difficulty_idx: int, active: Dictionary = {}) -> float:
	var diff := GameData.expedition_difficulty(difficulty_idx)
	var scale := float(diff.reward_mult)
	scale *= doctrine_mod(state, "expedition_mult", 1.0)
	scale *= 1.0 + 0.08 * float(eternal_spec_level(state, "exploration"))
	if machine_level(state, "drone") > 0 and machine_mode(state, "drone") == "exploration":
		scale *= 1.15
	if not active.is_empty():
		scale *= float(_expedition_buff_mods(state, active).reward_mult)
	if eternal_challenge_active_id(state) == "odyssee":
		scale *= 1.30
	return scale


func expedition_reward_preview(state: Dictionary, difficulty_idx: int) -> Dictionary:
	var diff := GameData.expedition_difficulty(difficulty_idx)
	var scale := expedition_reward_scale(state, difficulty_idx)
	return {
		"research": maxi(1, int(round(float(diff.research) * scale))),
		"cores": maxi(1, int(round(float(diff.cores) * scale))),
		"crystals": maxi(1, int(round(float(diff.crystals) * scale))),
		"stardust": int(round(float(diff.stardust) * scale)),
		"module_kits": int(diff.module_kits),
		"rare_ores": 2,
		"scale": scale,
	}


func _expedition_room_rng(active: Dictionary, index: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(active.get("seed", 0)) * 31 + index * 7919 + int(active.get("difficulty", 0)) * 104729
	return rng


func _expedition_enter_room(state: Dictionary, index: int) -> void:
	var exp_state: Dictionary = state.expeditions
	var active: Dictionary = exp_state.active
	var diff_idx := int(active.difficulty)
	var diff := GameData.expedition_difficulty(diff_idx)
	var total := int(active.total)
	var template: Array = GameData.EXPEDITION_ROOMS.get(total, [])
	var i := clampi(index, 0, template.size() - 1)
	var kind := String(template[i])
	var rng := _expedition_room_rng(active, i)
	active.index = i
	active.kind = kind
	active.event_bonus = 1.0
	active.buff_options = []
	var names: Array = GameData.EXPEDITION_ROOM_NAMES.get(kind, ["Salle"])
	active.name = String(names[rng.randi_range(0, names.size() - 1)])
	if kind == "reward":
		active.phase = "buff"
		active.hp = 0.0
		active.max_hp = 0.0
		var pool: Array = []
		for def in GameData.EXPEDITION_BUFFS:
			pool.append(String(def.id))
		var opts: Array = []
		for n in 3:
			if pool.is_empty():
				break
			var pick := rng.randi_range(0, pool.size() - 1)
			opts.append(pool[pick])
			pool.remove_at(pick)
		active.buff_options = opts
		active.desc = "Choisis une amélioration temporaire pour la suite de l'expédition."
		exp_state.active = active
		return
	active.phase = "combat"
	var mods := _expedition_buff_mods(state, active)
	var base_hp := maxf(1.0, pickaxe_damage(state))
	var factor := 3.0
	match kind:
		"event": factor = 2.0
		"guardian": factor = 5.0
		"boss": factor = 8.0
	var hp := base_hp * factor * float(diff.hp_mult)
	if kind in ["guardian", "boss"]:
		hp *= float(mods.boss_hp_mult)
	if eternal_challenge_active_id(state) == "odyssee":
		hp *= 1.20
	hp = maxf(1.0, ceil(hp))
	active.hp = hp
	active.max_hp = hp
	match kind:
		"event":
			active.event_bonus = 1.5
			active.desc = "Un flux instable traverse la salle : le butin de cette salle est amplifié."
		"guardian":
			active.desc = "Un gardien mineur protège le passage. Frappe fort !"
		"boss":
			active.desc = "Le gardien majeur de l'expédition garde la sortie."
		_:
			active.desc = "Brise le filon pour avancer dans la Faille."
	exp_state.active = active


func expedition_start(state: Dictionary, difficulty_idx: int, seed_value: int = -1) -> bool:
	if not expedition_difficulty_unlocked(state, difficulty_idx):
		return false
	if not expedition_active(state).is_empty():
		return false
	var diff := GameData.expedition_difficulty(difficulty_idx)
	var seed_v := seed_value
	if seed_v < 0:
		seed_v = posmod(int(state.get("last_now", 0.0)) ^ (int(state.get("block_serial", 1)) * 7919), 2147483647)
	var active := {
		"seed": seed_v, "difficulty": clampi(difficulty_idx, 0, GameData.EXPEDITION_DIFFICULTIES.size() - 1),
		"total": int(diff.rooms), "index": 0, "buffs": [], "buff_options": [],
		"name": "", "desc": "", "kind": "", "phase": "combat", "hp": 0.0, "max_hp": 0.0, "event_bonus": 1.0,
	}
	var prev_wins := expedition_wins(state)
	state["expeditions"] = {"wins": prev_wins, "active": active}
	_expedition_enter_room(state, 0)
	state.stats.expeditions_started = int(state.stats.get("expeditions_started", 0)) + 1
	return true


func _expedition_clear_room(state: Dictionary) -> Dictionary:
	var exp_state: Dictionary = state.expeditions
	var active: Dictionary = exp_state.active
	var idx := int(active.index)
	var total := int(active.total)
	var diff_idx := int(active.difficulty)
	var kind := String(active.kind)
	var diff := GameData.expedition_difficulty(diff_idx)
	var scale := expedition_reward_scale(state, diff_idx, active) * float(active.get("event_bonus", 1.0))
	var is_final := idx >= total - 1
	var loot := {"research": 0, "cores": 0, "crystals": 0, "stardust": 0, "module_kits": 0, "ores": {}}
	if is_final:
		var research := maxi(1, int(round(float(diff.research) * scale)))
		var cores := maxi(1, int(round(float(diff.cores) * scale)))
		var crystals := maxi(1, int(round(float(diff.crystals) * scale)))
		var stardust := maxi(0, int(round(float(diff.stardust) * scale)))
		var kits := int(diff.module_kits)
		_add_research(state, research)
		_add_cores(state, cores)
		_add_crystals(state, crystals)
		_add_stardust(state, stardust)
		state.module_kits = mini(9999, _saturating_add(int(state.get("module_kits", 0)), kits))
		var granted := _grant_ore_category(state, "rare", 2)
		loot = {"research": research, "cores": cores, "crystals": crystals, "stardust": stardust, "module_kits": kits, "ores": granted}
		exp_state.wins = int(exp_state.get("wins", 0)) + 1
		exp_state.active = {}
		state.stats.expeditions_completed = _saturating_add(int(state.stats.get("expeditions_completed", 0)), 1)
		_eternal_challenge_add(state, "expeditions", 1)
		if diff_idx >= 1:
			_contract_add(state, "expedition")
		return {"completed": true, "index": idx, "total": total, "kind": kind, "loot": loot}
	var r_gain := maxi(1, int(round((2.0 + float(diff_idx)) * scale)))
	var c_gain := 0
	if kind in ["guardian", "event"]:
		c_gain = maxi(1, int(round((0.5 + 0.4 * float(diff_idx)) * scale)))
	_add_research(state, r_gain)
	if c_gain > 0:
		_add_cores(state, c_gain)
	var granted := _grant_ore_category(state, "rare" if kind == "event" else "commun", 2 if kind == "event" else 1)
	loot = {"research": r_gain, "cores": c_gain, "crystals": 0, "stardust": 0, "module_kits": 0, "ores": granted}
	exp_state.active = active
	_expedition_enter_room(state, idx + 1)
	return {"completed": false, "index": idx, "total": total, "kind": kind, "loot": loot}


func expedition_choose_buff(state: Dictionary, option_index: int) -> bool:
	var active := expedition_active(state)
	if active.is_empty() or String(active.get("phase", "")) != "buff":
		return false
	var opts = active.get("buff_options", [])
	if not (opts is Array) or option_index < 0 or option_index >= opts.size():
		return false
	var bid := String(opts[option_index])
	if GameData.expedition_buff(bid).is_empty():
		return false
	var buffs = active.get("buffs", [])
	if not (buffs is Array):
		buffs = []
	buffs.append(bid)
	active["buffs"] = buffs
	active["buff_options"] = []
	state.expeditions.active = active
	_expedition_enter_room(state, int(active.index) + 1)
	return true


func expedition_strike(state: Dictionary, rng: RandomNumberGenerator = null, now: float = -1.0) -> Dictionary:
	var result := {"ok": false}
	var active := expedition_active(state)
	if active.is_empty() or String(active.get("phase", "")) != "combat":
		return result
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var mods := _expedition_buff_mods(state, active)
	var crit := rng.randf() < clampf(crit_chance(state) + float(mods.crit_add), 0.0, GameData.MAX_CRIT_CHANCE)
	var dmg := pickaxe_damage(state) * float(mods.damage_mult)
	if crit:
		dmg *= crit_multiplier(state) + float(mods.crit_mult_add)
	var kind := String(active.kind)
	if kind in ["guardian", "boss"]:
		dmg *= float(mods.guardian_mult)
	var weak := false
	if kind in ["guardian", "boss"] and now >= 0.0 and fmod(maxf(0.0, now), 14.0) >= 10.0:
		weak = true
		dmg *= 1.6
	var hp_before := float(active.hp)
	var hp_after := maxf(0.0, hp_before - dmg)
	var applied := hp_before - hp_after
	active.hp = hp_after
	state.stats.taps = int(state.stats.taps) + 1
	state.stats.damage_dealt = float(state.stats.get("damage_dealt", 0.0)) + applied
	if state.get("daily", {}) is Dictionary:
		state.daily.taps = int(state.daily.get("taps", 0)) + 1
	if crit:
		state.stats.crits = int(state.stats.crits) + 1
		if state.get("daily", {}) is Dictionary:
			state.daily.crits = int(state.daily.get("crits", 0)) + 1
	if weak:
		state.stats.weak_points_hit = int(state.stats.get("weak_points_hit", 0)) + 1
	result = {
		"ok": true, "damage": applied, "crit": crit, "weak_point": weak, "hp": hp_after, "max_hp": float(active.max_hp),
		"kind": kind, "phase": "combat", "broke": false, "completed": false, "loot": {},
		"index": int(active.index), "total": int(active.total), "name": String(active.name), "desc": String(active.desc),
	}
	if hp_after > 0.001:
		state.expeditions.active = active
		return result
	var cleared := _expedition_clear_room(state)
	result["broke"] = true
	result["loot"] = cleared.loot
	result["completed"] = bool(cleared.completed)
	var after_active := expedition_active(state)
	if not after_active.is_empty():
		result["phase"] = String(after_active.phase)
		result["kind"] = String(after_active.kind)
		result["name"] = String(after_active.name)
		result["desc"] = String(after_active.desc)
		result["hp"] = float(after_active.hp)
		result["max_hp"] = float(after_active.max_hp)
		result["index"] = int(after_active.index)
		result["buff_options"] = (after_active.get("buff_options", []) as Array).duplicate()
	else:
		result["phase"] = "done"
	return result


func expedition_abandon(state: Dictionary) -> bool:
	if expedition_active(state).is_empty():
		return false
	state.expeditions = {"wins": expedition_wins(state), "active": {}}
	return true


# ---------------------------------------------------------------------------
# V4 — Contrats d'exploitation
# ---------------------------------------------------------------------------

func contracts_unlocked(state: Dictionary) -> bool:
	## Les contrats s'ouvrent avec la première installation de l'Empire.
	return machines_total(state) >= 1


func _contract_state(state: Dictionary) -> Dictionary:
	var c = state.get("contracts", null)
	if not (c is Dictionary):
		c = {"active": "", "progress": {}, "tiers": {}}
		state["contracts"] = c
	if not (c.get("progress", null) is Dictionary):
		c["progress"] = {}
	if not (c.get("tiers", null) is Dictionary):
		c["tiers"] = {}
	return c


func contract_tier(state: Dictionary, id: String) -> int:
	var c = state.get("contracts", {})
	var tiers = c.get("tiers", {}) if c is Dictionary else {}
	return clampi(_safe_int(tiers.get(id, 0)) if tiers is Dictionary else 0, 0, GameData.CONTRACT_MAX_TIERS)


func contract_progress_raw(state: Dictionary, id: String) -> int:
	var c = state.get("contracts", {})
	var prog = c.get("progress", {}) if c is Dictionary else {}
	return clampi(_safe_int(prog.get(id, 0)) if prog is Dictionary else 0, 0, GameData.MAX_ECONOMY_VALUE)


func contract_unlock_reason(state: Dictionary, id: String) -> String:
	var def := GameData.contract(id)
	if def.is_empty():
		return "Contrat inconnu."
	if machines_total(state) < 1:
		return "Construis une installation dans l'Empire."
	match String(def.get("unlock", "")):
		"conveyor":
			if machine_level(state, "conveyor") <= 0:
				return "Possède le Convoyeur orbital."
		"faille":
			if not expeditions_unlocked(state):
				return "Découvre la Faille Primordiale."
		"expeditions":
			if not expeditions_unlocked(state):
				return "Découvre la Faille Primordiale."
	return ""


func contract_target(def: Dictionary, tier: int) -> int:
	var growth := float(def.get("growth", GameData.CONTRACT_TARGET_GROWTH))
	return _capped_value(float(def.target) * pow(growth, float(clampi(tier, 0, GameData.CONTRACT_MAX_TIERS - 1))))


func contract_reward_info(state: Dictionary, id: String) -> Dictionary:
	var def := GameData.contract(id)
	if def.is_empty() or contract_tier(state, id) >= GameData.CONTRACT_MAX_TIERS:
		return {}
	var tier := contract_tier(state, id)
	var scale := pow(float(GameData.CONTRACT_REWARD_GROWTH), float(tier))
	var base: Dictionary = def.get("reward", {})
	var out := {"research": 0, "cores": 0, "crystals": 0, "stardust": 0, "module_kits": 0, "ores": {}}
	if int(base.get("research", 0)) > 0:
		out.research = _capped_value(float(base.research) * scale)
	if int(base.get("cores", 0)) > 0:
		out.cores = _capped_value(float(base.cores) * scale, true)
	if int(base.get("crystals", 0)) > 0:
		out.crystals = _capped_value(float(base.crystals) * scale, true)
	if int(base.get("stardust", 0)) > 0:
		out.stardust = _capped_value(float(base.stardust) * pow(float(GameData.CONTRACT_STARDUST_GROWTH), float(tier)), true)
	var every := int(def.get("module_every", 0))
	if every > 0 and (tier + 1) % every == 0:
		out.module_kits = int(GameData.CONTRACT_MODULE_KIT_MAX_PER_TIER)
	var base_ores: Dictionary = base.get("ores", {})
	var ore_scale := pow(float(GameData.CONTRACT_ORE_GROWTH), float(tier))
	var ores := {}
	for cat in base_ores.keys():
		var cid := String(cat)
		if not (cid in ["commun", "rare", "energetique", "industriel", "primordial", "exceptionnel"]):
			continue
		var has_any := false
		for o in GameData.ORES:
			if GameData.ore_category(o) == cid:
				has_any = true
				break
		if has_any:
			var ore_qty := maxi(1, int(ceil(float(base_ores[cat]) * ore_scale - 0.0001)))
			out.ores[cid] = clampi(ore_qty, 1, 30)
	return out


func contract_info(state: Dictionary, id: String) -> Dictionary:
	var def := GameData.contract(id)
	if def.is_empty():
		return {}
	var tier := contract_tier(state, id)
	var lock := contract_unlock_reason(state, id)
	var unlocked := lock == ""
	var maxed := unlocked and tier >= GameData.CONTRACT_MAX_TIERS
	var target := contract_target(def, tier) if not maxed else 0
	var raw := contract_progress_raw(state, id)
	var progress := mini(raw, target) if not maxed else 0
	var reward := contract_reward_info(state, id) if not maxed else {}
	var active := String(_contract_state(state).get("active", "")) == id
	var desc := String(def.get("desc", "")) % GameData.format_number(target) if not maxed else "Toutes les étapes de ce contrat sont terminées."
	return {
		"id": id, "name": String(def.name), "desc": desc, "icon": String(def.icon), "color": String(def.color),
		"tier": tier, "max_tier": GameData.CONTRACT_MAX_TIERS, "maxed": maxed, "unlocked": unlocked, "lock_reason": lock,
		"target": target, "progress": progress, "ratio": clampf(float(progress) / float(maxi(1, target)), 0.0, 1.0) if not maxed else 1.0,
		"claimable": unlocked and not maxed and raw >= target, "active": active, "reward": reward,
		"research": int(reward.get("research", 0)), "cores": int(reward.get("cores", 0)), "crystals": int(reward.get("crystals", 0)),
		"stardust": int(reward.get("stardust", 0)), "module_kits": int(reward.get("module_kits", 0)), "ores": reward.get("ores", {}),
	}


func set_active_contract(state: Dictionary, id: String) -> bool:
	if GameData.contract(id).is_empty() or contract_unlock_reason(state, id) != "":
		return false
	var c := _contract_state(state)
	if String(c.get("active", "")) == id:
		return false
	c["active"] = id
	state["contracts"] = c
	return true


func _contract_add(state: Dictionary, id: String, qty: int = 1) -> void:
	## Seul le contrat principal progresse : choisir un contrat est un vrai arbitrage.
	## La progression de chaque contrat est conservée quand on change de contrat principal.
	if qty <= 0:
		return
	var def := GameData.contract(id)
	if def.is_empty() or contract_unlock_reason(state, id) != "":
		return
	if contract_tier(state, id) >= GameData.CONTRACT_MAX_TIERS:
		return
	var c := _contract_state(state)
	if String(c.get("active", "")) != id:
		return
	var prog: Dictionary = c.progress
	prog[id] = _saturating_add(_safe_int(prog.get(id, 0)), qty)
	c["progress"] = prog
	state["contracts"] = c


func can_claim_any_contract(state: Dictionary) -> bool:
	for def in GameData.CONTRACTS:
		if bool(contract_info(state, String(def.id)).get("claimable", false)):
			return true
	return false


func claim_contract(state: Dictionary, id: String) -> Dictionary:
	var info := contract_info(state, id)
	if not bool(info.get("claimable", false)):
		return {"ok": false}
	var reward: Dictionary = info.reward
	_add_research(state, int(reward.get("research", 0)))
	_add_cores(state, int(reward.get("cores", 0)))
	_add_crystals(state, int(reward.get("crystals", 0)))
	_add_stardust(state, int(reward.get("stardust", 0)))
	var kits := int(reward.get("module_kits", 0))
	if kits > 0:
		state.module_kits = mini(9999, _saturating_add(int(state.get("module_kits", 0)), kits))
	var granted := {}
	var ores: Dictionary = reward.get("ores", {})
	for cat in ores.keys():
		var g := _grant_ore_category(state, String(cat), int(ores[cat]))
		for oid in g.keys():
			granted[oid] = int(granted.get(oid, 0)) + int(g[oid])
	var c := _contract_state(state)
	var prog: Dictionary = c.progress
	prog[id] = maxi(0, int(contract_progress_raw(state, id)) - int(info.target))
	c["progress"] = prog
	var tiers: Dictionary = c.tiers
	tiers[id] = mini(GameData.CONTRACT_MAX_TIERS, int(info.tier) + 1)
	c["tiers"] = tiers
	state["contracts"] = c
	state.stats.contracts_claimed = _saturating_add(int(state.stats.get("contracts_claimed", 0)), 1)
	return {"ok": true, "id": id, "tier": int(info.tier), "reward": reward, "ores": granted}


# ---------------------------------------------------------------------------
# Navigation : sous-onglets et destinations (source unique)
# ---------------------------------------------------------------------------

const SUBTAB_DEFS := {
	"empire": [["machines", "Installations"], ["techs", "Technologies"], ["atelier", "Atelier"], ["eternity", "Éternité"]],
	"relics": [["relics", "Reliques"], ["collection", "Codex"]],
	"stars": [["renaissance", "Renaissance"], ["doctrines", "Doctrines"], ["constellations", "Constellations"], ["seals", "Sceaux"]],
	"quests": [["today", "Aujourd'hui"], ["objectives", "Objectifs"], ["activities", "Activités"], ["profile", "Bilan"]],
}


func subtab_default(tab: String) -> String:
	## Premier sous-onglet de l'onglet : valeur de repli quand aucun sous-onglet n'est disponible.
	if not SUBTAB_DEFS.has(tab):
		return ""
	return String(SUBTAB_DEFS[tab][0][0])


func _subtab_visible(state: Dictionary, tab: String, id: String) -> bool:
	## Divulgation progressive : seuls les sous-onglets utiles à l'état courant sont proposés.
	match tab:
		"empire":
			if id == "atelier":
				return collection_count(state) > 0 or ore_stock_total(state) > 0
			if id == "eternity":
				return eternal_unlocked(state)
		"quests":
			if id == "activities":
				# Les expéditions de la Faille exigent aussi l'Éveil de la Faille.
				return challenges_unlocked(state)
	return true


func subtab_options(state: Dictionary, tab: String) -> Array:
	## Source unique des sous-onglets : ordre, libellés, défaut (premier) et visibilité.
	if not SUBTAB_DEFS.has(tab):
		return []
	var out: Array = []
	for opt in SUBTAB_DEFS[tab]:
		if _subtab_visible(state, tab, String(opt[0])):
			out.append(opt)
	return out


func has_subtab(state: Dictionary, tab: String, subtab: String) -> bool:
	if not SUBTAB_DEFS.has(tab):
		return false
	for opt in SUBTAB_DEFS[tab]:
		if String(opt[0]) == subtab:
			return _subtab_visible(state, tab, subtab)
	return false


func resolve_subtab(state: Dictionary, tab: String, subtab: String) -> String:
	## Validation unique : garde le sous-onglet s'il est visible, sinon le défaut de l'onglet.
	if not SUBTAB_DEFS.has(tab):
		return ""
	return subtab if has_subtab(state, tab, subtab) else subtab_default(tab)


func _recommended_action(text: String, state: Dictionary, tab: String, subtab: String = "", modal: String = "") -> Dictionary:
	## Destination unique : le sous-onglet renvoyé est toujours valide pour cet état.
	return {"text": text, "tab": tab, "subtab": resolve_subtab(state, tab, subtab) if tab != "" else "", "modal": modal}


func recommended_action_info(state: Dictionary) -> Dictionary:
	## Prochaine étape utile : texte court et destination validée par la source unique des sous-onglets.
	var active := expedition_active(state)
	if not active.is_empty():
		if String(active.get("phase", "")) == "buff":
			return _recommended_action("Choisis un bonus temporaire pour poursuivre ton expédition.", state, "quests", "activities")
		return _recommended_action("Ton expédition attend tes frappes dans l'onglet Défis.", state, "quests", "activities")
	if can_claim_any_eternal_challenge(state):
		return _recommended_action("Un défi éternel est prêt à être réclamé dans l'onglet Défis.", state, "quests", "activities")
	if can_claim_any_mastery(state):
		return _recommended_action("Un palier de maîtrise de sanctuaire est prêt à être réclamé.", state, "", "", "biomes")
	if can_claim_any_contract(state):
		return _recommended_action("Un contrat d'exploitation est prêt à être réclamé dans l'onglet Défis.", state, "quests", "objectives")
	if contracts_unlocked(state):
		var active_id := String(_contract_state(state).get("active", ""))
		var active_ok := active_id != "" and contract_unlock_reason(state, active_id) == "" and contract_tier(state, active_id) < GameData.CONTRACT_MAX_TIERS
		if not active_ok:
			for def in GameData.CONTRACTS:
				if contract_unlock_reason(state, String(def.id)) == "" and contract_tier(state, String(def.id)) < GameData.CONTRACT_MAX_TIERS:
					return _recommended_action("Choisis un contrat principal dans l'onglet Défis.", state, "quests", "objectives")
	if can_unlock_any_biome(state):
		return _recommended_action("Un nouveau sanctuaire est accessible sur la carte.", state, "", "", "biomes")
	if can_buy_any_upgrade(state):
		return _recommended_action("Tu peux améliorer ton pic dans la Forge.", state, "forge")
	var spec_ready := false
	for def in GameData.ETERNAL_SPECS:
		if can_buy_eternal_spec(state, String(def.id)):
			spec_ready = true
			break
	if can_buy_any_machine(state) or can_buy_any_tech(state) or can_buy_eternal(state) or spec_ready:
		var sub := "eternity" if spec_ready and not can_buy_any_machine(state) and not can_buy_any_tech(state) and not can_buy_eternal(state) else "machines"
		return _recommended_action("Ton empire peut s'agrandir dans l'onglet Empire.", state, "empire", sub)
	if can_refine_any_relic(state):
		return _recommended_action("Une relique peut être affinée dans l'onglet Reliques.", state, "relics", "relics")
	var refine_ready := false
	for def in GameData.REFINERY_RECIPES:
		if can_refine(state, String(def.id)):
			refine_ready = true
			break
	if refine_ready:
		return _recommended_action("Ton stock de minerais peut être transformé dans l'atelier de l'Empire.", state, "empire", "atelier")
	if expeditions_unlocked(state):
		return _recommended_action("Une expédition de la Faille est disponible dans l'onglet Défis.", state, "quests", "activities")
	if can_prestige(state):
		return _recommended_action("Tu peux renaître pour gagner de la poussière stellaire.", state, "stars", "renaissance")
	return _recommended_action("Enchaîne les filons et remplis ta jauge de Ruée.", state, "mine")


func recommended_action(state: Dictionary) -> String:
	## Prochaine étape utile, affichée dans le HUD.
	return String(recommended_action_info(state).get("text", ""))
