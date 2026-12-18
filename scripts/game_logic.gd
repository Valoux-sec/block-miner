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
		"block": _make_block(0, "normal", 0),
		"block_serial": 1,
		"upgrades": {"pickaxe": 0, "resonance": 0, "sentinel": 0, "fortune": 0},
		"machines": _fresh_machines(),
		"empire_scale": 1.0,
		"techs": {},
		"seals": {},
		"eternal_level": 0,
		"challenge_tier": 0,
		"stardust_well_level": 0,
		"relics": {},
		"constellations": {"clarte": 0, "puissance": 0, "heritage": 0, "maree": 0, "etoile": 0, "ruee": 0, "assistance": 0},
		"assisted_prestige": {"enabled": false, "threshold_pct": GameData.ASSISTED_PRESTIGE_DEFAULT_PCT, "confirm": true},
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
		"run_shards_earned": 0,
		"stats": _fresh_stats(),
		"daily": _fresh_daily(""),
		"quests": {"date": "", "ids": [], "claimed": []},
		"blessing": {"streak": 0, "last_date": ""},
		"achievements_claimed": {},
		"settings": {"sfx": true, "music": true, "vibrations": true},
		"tutorial_seen": false,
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
		"milestones_claimed": 0
	}


func _fresh_daily(date: String) -> Dictionary:
	return {"date": date, "taps": 0, "blocks": 0, "fevers": 0, "bosses": 0, "goldens": 0, "crits": 0, "rares": 0, "veins": 0}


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
	var raw_version := int(raw.get("version", 1))
	s.version = GameData.SAVE_VERSION

	s.shards = maxi(0, int(raw.get("shards", 0)))
	s.crystals = maxi(0, int(raw.get("crystals", 0)))
	s.stardust = maxi(0, int(raw.get("stardust", 0)))
	s.research = maxi(0, int(raw.get("research", 0)))
	s.cores = maxi(0, int(raw.get("cores", 0)))
	s.current_biome = clampi(int(raw.get("current_biome", 0)), 0, GameData.BIOMES.size() - 1)
	s.run_shards_earned = maxi(0, int(raw.get("run_shards_earned", 0)))
	s.block_serial = maxi(1, int(raw.get("block_serial", 1)))
	s.combo = clampi(int(raw.get("combo", 0)), 0, 9999)
	s.last_hit_time = float(raw.get("last_hit_time", -1000.0))
	s.last_tap_time = float(raw.get("last_tap_time", -1000.0))
	s.fever_meter = clampf(float(raw.get("fever_meter", 0.0)), 0.0, 100.0)
	s.fever_end = maxf(0.0, float(raw.get("fever_end", 0.0)))
	s.auto_timer = maxf(0.0, float(raw.get("auto_timer", 0.0)))
	s.drill_timer = maxf(0.0, float(raw.get("drill_timer", 0.0)))
	s.event_cooldown_until = maxf(0.0, float(raw.get("event_cooldown_until", 0.0)))
	s.tutorial_seen = _as_bool(raw.get("tutorial_seen", false))
	s.last_seen = maxf(0.0, float(raw.get("last_seen", 0.0)))
	s.created_at = maxf(0.0, float(raw.get("created_at", 0.0)))

	var raw_unlocked = raw.get("biomes_unlocked", [])
	if raw_unlocked is Array:
		for i in GameData.BIOMES.size():
			s.biomes_unlocked[i] = true if i == 0 else (_as_bool(raw_unlocked[i]) if i < raw_unlocked.size() else false)

	# Sceaux (avant de valider la Faille).
	var raw_seals: Dictionary = raw.get("seals", {}) if raw.get("seals", {}) is Dictionary else {}
	for def in GameData.SEALS:
		var lvl := clampi(int(raw_seals.get(def.id, 0)), 0, int(def.max_level))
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
	s.current_depth = clampi(int(raw.get("current_depth", 0)), 0, GameData.depth_count(s.current_biome) - 1)
	if not bool(s.depths_unlocked[s.current_biome][s.current_depth]):
		s.current_depth = 0

	var raw_pb = raw.get("per_biome", [])
	if raw_pb is Array:
		for i in GameData.BIOMES.size():
			if i < raw_pb.size() and raw_pb[i] is Dictionary:
				var d: Dictionary = raw_pb[i]
				s.per_biome[i] = {
					"blocks_broken": maxi(0, int(d.get("blocks_broken", 0))),
					"bosses": maxi(0, int(d.get("bosses", 0))),
					"blocks_since_boss": clampi(int(d.get("blocks_since_boss", 0)), 0, GameData.BOSS_EVERY)
				}

	if not bool(s.biomes_unlocked[s.current_biome]):
		s.current_biome = 0
		s.current_depth = 0

	var raw_up: Dictionary = raw.get("upgrades", {}) if raw.get("upgrades", {}) is Dictionary else {}
	for id in UPGRADE_KEYS:
		s.upgrades[id] = maxi(0, int(raw_up.get(id, 0)))

	var raw_machines: Dictionary = raw.get("machines", {}) if raw.get("machines", {}) is Dictionary else {}
	for id in MACHINE_KEYS:
		s.machines[id] = clampi(int(raw_machines.get(id, 0)), 0, 9999)

	var raw_techs: Dictionary = raw.get("techs", {}) if raw.get("techs", {}) is Dictionary else {}
	for def in GameData.TECHS:
		var lvl := clampi(int(raw_techs.get(def.id, 0)), 0, int(def.max_level))
		if lvl > 0:
			s.techs[String(def.id)] = lvl

	# Éternité : absents des anciennes sauvegardes, ils démarrent à zéro.
	s.eternal_level = clampi(int(raw.get("eternal_level", 0)), 0, GameData.ETERNAL_MAX_LEVEL)
	s.challenge_tier = clampi(int(raw.get("challenge_tier", 0)), 0, GameData.CHALLENGE_MAX_TIER)
	s.stardust_well_level = clampi(int(raw.get("stardust_well_level", 0)), 0, GameData.STARDUST_WELL_MAX_LEVEL)

	var raw_relics: Dictionary = raw.get("relics", {}) if raw.get("relics", {}) is Dictionary else {}
	s.relics = {}
	for id in RELIC_KEYS:
		var lvl := clampi(int(raw_relics.get(id, 0)), 0, GameData.RELIC_MAX_LEVEL)
		if lvl > 0:
			s.relics[id] = lvl

	var raw_const: Dictionary = raw.get("constellations", {}) if raw.get("constellations", {}) is Dictionary else {}
	for def in GameData.CONSTELLATIONS:
		s.constellations[def.id] = clampi(int(raw_const.get(def.id, 0)), 0, int(def.max_level))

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
			if clampi(int(raw_seals_legacy.get(def.id, 0)), 0, int(def.max_level)) < int(def.max_level):
				legacy_seals_maxed = false
				break
		if int(s.stardust_well_level) > 0 or (legacy_const_maxed and legacy_seals_maxed):
			s.constellations["assistance"] = 1

	# Renaissance assistée : option de confort, désactivée si sa constellation manque.
	var raw_assist: Dictionary = raw.get("assisted_prestige", {}) if raw.get("assisted_prestige", {}) is Dictionary else {}
	s.assisted_prestige = {
		"enabled": _as_bool(raw_assist.get("enabled", false)) and constellation_level(s, "assistance") > 0,
		"threshold_pct": _snap_assisted_pct(int(raw_assist.get("threshold_pct", GameData.ASSISTED_PRESTIGE_DEFAULT_PCT))),
		"confirm": _as_bool(raw_assist.get("confirm", true), true),
	}

	# Codex des minerais.
	var raw_col: Dictionary = raw.get("collection", {}) if raw.get("collection", {}) is Dictionary else {}
	s.collection = {}
	for def in GameData.ORES:
		var count := maxi(0, int(raw_col.get(def.id, 0)))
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
	if not GameData.event_def(String(raw_event.get("id", ""))).is_empty() and float(raw_event.get("ends_at", 0.0)) > 0.0:
		s.active_event = {"id": String(raw_event.id), "ends_at": float(raw_event.ends_at)}

	var raw_stats: Dictionary = raw.get("stats", {}) if raw.get("stats", {}) is Dictionary else {}
	for key in defaults.stats.keys():
		if key == "damage_dealt":
			s.stats[key] = maxf(0.0, float(raw_stats.get(key, 0.0)))
		else:
			s.stats[key] = maxi(0, int(raw_stats.get(key, 0)))
	s.stats.ores_discovered = maxi(int(s.stats.ores_discovered), collection_count(s))

	# Indices : une ancienne sauvegarde déjà avancée ne doit pas les rejouer.
	var forge_hint_default := int(s.stats.blocks_broken) > 0
	s.hint_forge_seen = _as_bool(raw.get("hint_forge_seen", forge_hint_default), forge_hint_default)
	var relic_hint_default := relics_owned(s) > 0
	s.hint_relic_seen = _as_bool(raw.get("hint_relic_seen", relic_hint_default), relic_hint_default)

	var raw_daily: Dictionary = raw.get("daily", {}) if raw.get("daily", {}) is Dictionary else {}
	var daily := _fresh_daily(String(raw_daily.get("date", "")))
	for key in ["taps", "blocks", "fevers", "bosses", "goldens", "crits", "rares", "veins"]:
		daily[key] = maxi(0, int(raw_daily.get(key, 0)))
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
		"streak": maxi(0, int(raw_blessing.get("streak", 0))),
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
			var fallback := _make_block(b_idx, kind, cycle, d_idx, _as_bool(rb.get("legendary", false)))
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
				"phase": clampi(int(rb.get("phase", 0)), 0, maxi(0, phases - 1)),
				"phases": phases,
				"mechanic": String(rb.get("mechanic", fallback.mechanic)),
				"legendary": _as_bool(rb.get("legendary", false)) if kind == "boss" else false
			}
			if float(s.block.hp) <= 0.01:
				s.block = _make_block(s.current_biome, "normal", s.block_serial, s.current_depth)
			else:
				s.current_biome = int(s.block.biome)
				s.current_depth = int(s.block.depth)
	if not block_valid:
		s.block = _make_block(s.current_biome, "normal", s.block_serial, s.current_depth)
	# Échelle persistante de l'empire : le coût des machines suit la frontière atteinte.
	s.empire_scale = maxf(1.0, float(raw.get("empire_scale", 1.0)))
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

func _make_block(biome_idx: int, kind: String, cycle: int, depth_idx: int = 0, legendary: bool = false) -> Dictionary:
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
	return {
		"biome": biome_idx, "depth": clampi(depth_idx, 0, GameData.depth_count(biome_idx) - 1), "kind": kind, "name": block_name,
		"hp": hp, "max_hp": hp, "reward": reward, "cycle": cycle, "ore_id": ore_id,
		"armor": armor, "phase": 0, "phases": phases, "mechanic": mechanic, "legendary": is_legendary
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
	state.block = _make_block(biome_idx, kind, cycle, depth, legendary)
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
	return base * mult


func crit_multiplier(state: Dictionary) -> float:
	return GameData.CRIT_MULT + 0.35 * float(tech_level(state, "execution")) + 0.15 * float(seal_level(state, "voie_destruction"))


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
	return clampf(c, 0.0, GameData.MAX_CRIT_CHANCE)


func shards_multiplier(state: Dictionary) -> float:
	var fortune := 1.0 + 0.12 * float(upgrade_level(state, "fortune"))
	var plume := 1.0 + relic_bonus(state, "plume")
	var clarte := 1.0 + 0.15 * float(constellation_level(state, "clarte"))
	var triage := 1.0 + 0.10 * float(tech_level(state, "triage"))
	var seal := 1.0 + 0.20 * float(seal_level(state, "voie_extraction"))
	var deep := 1.0 + 0.10 * float(tech_level(state, "profondeur")) if int(state.get("current_depth", 0)) >= 1 else 1.0
	var fusion := 1.10 if tech_level(state, "singularite") > 0 else 1.0
	return fortune * plume * clarte * triage * seal * deep * fusion * eternal_multiplier(state)


func golden_chance(state: Dictionary) -> float:
	return minf(0.35, GameData.GOLDEN_BASE_CHANCE + 0.004 * float(upgrade_level(state, "fortune")))


func crystal_multiplier(state: Dictionary) -> float:
	return 1.0 + relic_bonus(state, "oeil") + 0.10 * float(constellation_level(state, "etoile"))


func rare_chance(state: Dictionary, depth_idx: int = -1, now: float = -1.0) -> float:
	var idx := int(state.get("current_depth", 0)) if depth_idx < 0 else depth_idx
	var dep := GameData.depth_def(int(state.current_biome), idx)
	var c := float(dep.rare_chance) + 0.02 * float(tech_level(state, "prospection")) + 0.01 * float(tech_level(state, "essaim"))
	c += 0.03 * float(seal_level(state, "voie_extraction"))
	if now >= 0.0:
		var ev: Dictionary = active_event(state, now)
		c += float(ev.get("rare_add", 0.0))
	return clampf(c, 0.0, 0.60)


func vein_chance(state: Dictionary, depth_idx: int = -1, _now: float = -1.0) -> float:
	var idx := int(state.get("current_depth", 0)) if depth_idx < 0 else depth_idx
	var dep := GameData.depth_def(int(state.current_biome), idx)
	return clampf(float(dep.vein_chance) + 0.004 * float(tech_level(state, "prospection")), 0.0, 0.35)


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

func power_capacity(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "reactor"))
	var cap := GameData.POWER_BASE + GameData.POWER_BASE_PER_LEVEL * lvl
	cap *= 1.0 + 0.10 * float(tech_level(state, "reseau"))
	if tech_level(state, "singularite") > 0:
		cap *= 1.20
	return cap


func power_demand(state: Dictionary) -> float:
	var raw := 0.0
	for def in GameData.MACHINES:
		raw += float(def.power) * float(machine_level(state, String(def.id)))
	var reduction := minf(0.30, 0.04 * float(tech_level(state, "recyclage")))
	return raw * (1.0 - reduction)


func power_ratio(state: Dictionary) -> float:
	var demand := power_demand(state)
	if demand <= 0.0001:
		return 1.0
	return clampf(power_capacity(state) / demand, 0.0, 1.0)


func power_efficiency(state: Dictionary) -> float:
	return clampf(power_ratio(state), GameData.POWER_MIN_EFFICIENCY, 1.0)


func machine_power_multiplier(state: Dictionary) -> float:
	var mult := power_efficiency(state)
	mult *= 1.0 + 0.10 * float(tech_level(state, "optimisation"))
	mult *= 1.0 + 0.20 * float(seal_level(state, "voie_automatisation"))
	mult *= 1.0 + relic_bonus(state, "primordial")
	if tech_level(state, "singularite") > 0:
		mult *= 1.20
	return mult


func _drill_base_damage(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "drill"))
	var base := (8.0 + 5.0 * lvl) * (1.0 + 0.02 * lvl)
	return base * (1.0 + 0.15 * float(tech_level(state, "moteurs"))) * machine_power_multiplier(state)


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
	return 1.0 + 0.06 * float(machine_level(state, "conveyor"))


func extractor_pps(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "extractor"))
	if lvl <= 0.0:
		return 0.0
	return lvl * float(GameData.EXTRACTOR_RATE) * normal_reward(state) * shards_multiplier(state) * (1.0 + 0.15 * float(tech_level(state, "pompes"))) * (1.0 + 0.05 * float(machine_level(state, "conveyor"))) * machine_power_multiplier(state)


func refinery_cps(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "refinery"))
	if lvl <= 0.0:
		return 0.0
	var mult := 1.0 + 0.20 * float(tech_level(state, "recyclage"))
	mult *= 1.0 + 0.20 * float(seal_level(state, "memoire_empire"))
	mult *= eternal_multiplier(state)
	return lvl * float(GameData.REFINERY_RATE) * mult * machine_power_multiplier(state)


func drone_rps(state: Dictionary) -> float:
	var lvl := float(machine_level(state, "drone"))
	if lvl <= 0.0:
		return 0.0
	var mult := 1.0 + 0.15 * float(tech_level(state, "essaim"))
	mult *= 1.0 + 0.20 * float(seal_level(state, "memoire_empire"))
	mult *= eternal_multiplier(state)
	return lvl * float(GameData.DRONE_RATE) * mult * machine_power_multiplier(state)


func research_break_gain(state: Dictionary, biome_idx: int, depth_idx: int) -> int:
	var base := 1 + (1 if depth_idx >= 2 else 0) + (1 if biome_idx >= 4 else 0)
	var mult := 1.0 + 0.20 * float(seal_level(state, "memoire_empire"))
	mult *= eternal_multiplier(state)
	return maxi(1, int(round(float(base) * mult)))


func offline_multiplier(state: Dictionary) -> float:
	var mult := 1.0 + relic_bonus(state, "boussole") + 0.15 * float(constellation_level(state, "maree"))
	mult *= 1.0 + 0.10 * float(tech_level(state, "autonomie"))
	mult *= 1.0 + 0.15 * float(seal_level(state, "voie_automatisation"))
	mult *= 1.0 + relic_bonus(state, "primordial")
	return mult


func offline_cap_seconds(state: Dictionary) -> int:
	return GameData.OFFLINE_CAP_SECONDS + int(tech_level(state, "autonomie")) * 3600


func offline_sps(state: Dictionary) -> float:
	if not automation_active(state):
		return 0.0
	var idx := int(state.current_biome)
	var depth := int(state.get("current_depth", 0))
	var dep := GameData.depth_def(idx, depth)
	var n_reward := normal_reward(state, idx, depth)
	var sm := shards_multiplier(state)
	var auto_sps := 0.0
	var armor_keep := 1.0 - clampf(float(dep.armor), 0.0, 0.65)
	# Les dégâts de base (avant échelle de zone) divisés par les PV de base donnent
	# le nombre de blocs brisés par seconde, quel que soit le biome ou la profondeur.
	if sentinel_active(state):
		var bdmg := _sentinel_base_damage(state)
		var strikes := 1.0 / sentinel_interval(state)
		var breaks := minf(strikes, bdmg * armor_keep / GameData.BASE_BLOCK_HP)
		auto_sps += (breaks * n_reward + strikes * n_reward * float(GameData.SENTINEL_AUTO_HIT_FRACTION)) * sm
	if drill_active(state):
		var dbdmg := _drill_base_damage(state)
		var dstrikes := 1.0 / drill_interval(state)
		var dbreaks := minf(dstrikes, dbdmg * armor_keep / GameData.BASE_BLOCK_HP)
		auto_sps += (dbreaks * n_reward + dstrikes * n_reward * float(GameData.DRILL_AUTO_HIT_FRACTION)) * sm
	var passive := extractor_pps(state)
	return (auto_sps + passive) * offline_multiplier(state)


func offline_research_s(state: Dictionary) -> float:
	return drone_rps(state) * offline_multiplier(state) + float(machine_level(state, "drone")) * float(GameData.DRONE_OFFLINE_FLAT)


func offline_cores_s(state: Dictionary) -> float:
	return refinery_cps(state) * offline_multiplier(state)


func fever_duration(state: Dictionary) -> float:
	return GameData.FEVER_DURATION + 2.0 * float(constellation_level(state, "ruee"))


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
	if amount <= 0:
		return
	state.shards = int(state.shards) + amount
	state.run_shards_earned = int(state.run_shards_earned) + amount
	state.stats.total_shards_earned = int(state.stats.total_shards_earned) + amount
	if int(state.run_shards_earned) > int(state.stats.best_run_shards):
		state.stats.best_run_shards = int(state.run_shards_earned)


func _add_crystals(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	state.crystals = int(state.crystals) + amount
	state.stats.crystals_earned = int(state.stats.crystals_earned) + amount


func _add_research(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	state.research = int(state.get("research", 0)) + amount
	state.stats.research_earned = int(state.stats.research_earned) + amount


func _add_cores(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	state.cores = int(state.get("cores", 0)) + amount
	state.stats.cores_earned = int(state.stats.cores_earned) + amount


func _add_stardust(state: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	state.stardust = int(state.stardust) + amount
	state.stats.stardust_earned = int(state.stats.stardust_earned) + amount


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
	var break_shards := int(max(1.0, round(float(block.reward) * mult)))
	_add_shards(state, break_shards)

	var crystals_gained := 0
	var cores_gained := 0
	var research_gained := 0
	if kind == "golden":
		crystals_gained = int(max(1.0, round(1.0 * crystal_multiplier(state))))
	elif kind == "boss":
		crystals_gained = int(max(1.0, round(float(2 + b) * crystal_multiplier(state))))
	elif kind == "ore":
		crystals_gained = int(max(1.0, round(1.0 * crystal_multiplier(state))))
	elif kind == "vein":
		crystals_gained = int(max(1.0, round(2.0 * crystal_multiplier(state))))
		cores_gained += 1 + (1 if rng.randf() < 0.5 else 0)
	if crystals_gained > 0:
		_add_crystals(state, crystals_gained)

	# Savoir gagné à chaque fracture.
	var r_gain := int(round(float(research_break_gain(state, b, d)) * (1.0 + float(ev.get("research_add", 0.0)))))
	_add_research(state, maxi(1, r_gain))
	research_gained += maxi(1, r_gain)

	state.stats.blocks_broken = int(state.stats.blocks_broken) + 1
	state.daily.blocks = int(state.daily.get("blocks", 0)) + 1
	pb.blocks_broken = int(pb.blocks_broken) + 1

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
		cores_gained = maxi(1, int(round(float(cores_gained) * c_mult)))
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
		state.fever_meter = minf(100.0, float(state.fever_meter) + GameData.FEVER_BREAK_GAIN)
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
		"boss_mechanic_desc": "", "legendary": false, "discovery": {}, "event_started": ""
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
	var combo_mult := 1.0 + float(mini(combo_now, cmax)) * combo_step(state) * (1.0 + float(ev.get("combo_add", 0.0)))
	var crit := rng.randf() < effective_crit_chance(state, now)
	var block: Dictionary = state.block
	var dmg := pickaxe_damage(state)
	if active_fever:
		dmg *= 1.0 + 0.20 * float(tech_level(state, "fureur"))
	if crit:
		dmg *= crit_multiplier(state)
	dmg *= boss_damage_mult(state, block, "tap", crit, now)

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
	events["block_hp"] = float(block.hp)
	events["block_max_hp"] = float(block.max_hp)

	var fm := fever_multiplier(state) if active_fever else 1.0
	var special := 1.0 + 0.12 * float(tech_level(state, "veines")) if String(block.kind) in ["golden", "ore", "vein"] else 1.0
	var active_bonus := 1.0 + 0.12 * float(tech_level(state, "elan"))
	var hit_shards := int(max(1.0, round(float(block.reward) * GameData.HIT_SHARD_FRACTION * shards_multiplier(state) * combo_mult * fm * (1.0 + float(ev.get("shard_add", 0.0))) * special * active_bonus)))
	_add_shards(state, hit_shards)
	events["hit_shards"] = hit_shards
	events["shards_gained"] = hit_shards

	if float(block.hp) <= 0.001:
		_break_block(state, now, rng, events, combo_mult, "tap")
	else:
		_update_boss_phase(block, events)
		if not active_fever:
			state.fever_meter = minf(100.0, float(state.fever_meter) + GameData.FEVER_HIT_GAIN)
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


func tick_auto(state: Dictionary, now: float, rng: RandomNumberGenerator, delta: float) -> Array:
	## Avance les frappes automatiques (Sentinelle, Foreuse), la régénération des gardiens
	## et les minuteries. Retourne les événements produits.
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
	var hit_shards := int(max(1.0, round(float(block.reward) * frac * shards_multiplier(state) * fm * (1.0 + float(ev.get("shard_add", 0.0))) * special)))
	_add_shards(state, hit_shards)
	events["hit_shards"] = hit_shards
	events["shards_gained"] = hit_shards

	if float(block.hp) <= 0.001:
		_break_block(state, now, rng, events, 1.0, "auto")
	else:
		_update_boss_phase(block, events)
		if not active_fever:
			state.fever_meter = minf(100.0, float(state.fever_meter) + (GameData.FEVER_AUTO_HIT_GAIN if not is_drill else 2.0))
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
	return int(ceil(float(def.base_cost) * pow(float(def.growth), float(lvl))))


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
	return {
		"research": int(ceil(float(def.cost_base) * float(GameData.TECH_COST_SCALE) * pow(float(def.growth), float(lvl)))),
		"cores": int(def.get("cores", 0)) * (1 + lvl) * int(GameData.TECH_CORE_SCALE), "maxed": false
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
	state.active_event = {}
	state.stardust = int(state.stardust) + reward
	state.stats.prestiges = int(state.stats.prestiges) + 1
	state.stats.stardust_earned = int(state.stats.stardust_earned) + reward
	state.block = _make_block(0, "normal", int(state.block_serial), 0)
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
	var empty := {
		"seconds": 0, "raw_seconds": elapsed, "shards": 0, "research": 0, "cores": 0,
		"rate": 0.0, "research_rate": 0.0, "core_rate": 0.0, "cap_seconds": cap
	}
	if elapsed < 60 or not automation_active(state):
		return empty
	var capped := mini(elapsed, cap)
	var rate := offline_sps(state)
	var r_rate := offline_research_s(state)
	var c_rate := offline_cores_s(state)
	var gain := int(floor(rate * float(capped)))
	var r_gain := int(floor(r_rate * float(capped)))
	var c_gain := int(floor(c_rate * float(capped)))
	if gain < 1 and r_gain < 1 and c_gain < 1:
		empty["rate"] = rate
		empty["research_rate"] = r_rate
		empty["core_rate"] = c_rate
		return empty
	_add_shards(state, gain)
	_add_research(state, r_gain)
	_add_cores(state, c_gain)
	return {
		"seconds": capped, "raw_seconds": elapsed, "shards": gain, "research": r_gain, "cores": c_gain,
		"rate": rate, "research_rate": r_rate, "core_rate": c_rate, "cap_seconds": cap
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
	return maxi(300, int(round(normal_reward(state) * 36.0)))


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
		"shards": int(maxf(float(base_shards), round(float(base_shards) * scale))),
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
