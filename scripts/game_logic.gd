class_name GameLogic
extends RefCounted
## Règles pures du jeu, sans dépendance à la scène ni au système de fichiers.
## Toutes les fonctions reçoivent un état (Dictionary) et un temps (secondes).

const RELIC_KEYS := ["plume", "graine", "boussole", "comete", "oeil"]
const UPGRADE_KEYS := ["pickaxe", "resonance", "sentinel", "fortune"]


# ---------------------------------------------------------------------------
# Création et normalisation de l'état
# ---------------------------------------------------------------------------

func new_state(now: float = 0.0, today: String = "", yesterday: String = "") -> Dictionary:
	var s := {
		"version": GameData.SAVE_VERSION,
		"shards": 0,
		"crystals": 0,
		"stardust": 0,
		"current_biome": 0,
		"biomes_unlocked": [true, false, false, false, false],
		"per_biome": _fresh_per_biome(),
		"block": _make_block(0, "normal", 0),
		"block_serial": 1,
		"upgrades": {"pickaxe": 0, "resonance": 0, "sentinel": 0, "fortune": 0},
		"relics": {},
		"constellations": {"clarte": 0, "puissance": 0, "heritage": 0, "maree": 0, "etoile": 0, "ruee": 0},
		"combo": 0,
		"last_hit_time": -1000.0,
		"fever_meter": 0.0,
		"fever_end": 0.0,
		"auto_timer": 0.0,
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
		"relics_found": 0
	}


func _fresh_daily(date: String) -> Dictionary:
	return {"date": date, "taps": 0, "blocks": 0, "fevers": 0, "bosses": 0, "goldens": 0, "crits": 0}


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
	var s := new_state()
	if raw.is_empty():
		return s
	var defaults: Dictionary = s

	s.shards = maxi(0, int(raw.get("shards", 0)))
	s.crystals = maxi(0, int(raw.get("crystals", 0)))
	s.stardust = maxi(0, int(raw.get("stardust", 0)))
	s.current_biome = clampi(int(raw.get("current_biome", 0)), 0, GameData.BIOMES.size() - 1)
	s.run_shards_earned = maxi(0, int(raw.get("run_shards_earned", 0)))
	s.block_serial = maxi(1, int(raw.get("block_serial", 1)))
	s.combo = clampi(int(raw.get("combo", 0)), 0, 9999)
	s.last_hit_time = float(raw.get("last_hit_time", -1000.0))
	s.fever_meter = clampf(float(raw.get("fever_meter", 0.0)), 0.0, 100.0)
	s.fever_end = maxf(0.0, float(raw.get("fever_end", 0.0)))
	s.auto_timer = maxf(0.0, float(raw.get("auto_timer", 0.0)))
	s.tutorial_seen = _as_bool(raw.get("tutorial_seen", false))
	s.last_seen = maxf(0.0, float(raw.get("last_seen", 0.0)))
	s.created_at = maxf(0.0, float(raw.get("created_at", 0.0)))

	var raw_unlocked = raw.get("biomes_unlocked", [])
	if raw_unlocked is Array:
		for i in GameData.BIOMES.size():
			s.biomes_unlocked[i] = true if i == 0 else (_as_bool(raw_unlocked[i]) if i < raw_unlocked.size() else false)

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

	var raw_up: Dictionary = raw.get("upgrades", {}) if raw.get("upgrades", {}) is Dictionary else {}
	for id in UPGRADE_KEYS:
		s.upgrades[id] = maxi(0, int(raw_up.get(id, 0)))

	var raw_relics: Dictionary = raw.get("relics", {}) if raw.get("relics", {}) is Dictionary else {}
	s.relics = {}
	for id in RELIC_KEYS:
		var lvl := clampi(int(raw_relics.get(id, 0)), 0, GameData.RELIC_MAX_LEVEL)
		if lvl > 0:
			s.relics[id] = lvl

	var raw_const: Dictionary = raw.get("constellations", {}) if raw.get("constellations", {}) is Dictionary else {}
	for def in GameData.CONSTELLATIONS:
		s.constellations[def.id] = clampi(int(raw_const.get(def.id, 0)), 0, int(def.max_level))

	var raw_stats: Dictionary = raw.get("stats", {}) if raw.get("stats", {}) is Dictionary else {}
	for key in defaults.stats.keys():
		if key == "damage_dealt":
			s.stats[key] = maxf(0.0, float(raw_stats.get(key, 0.0)))
		else:
			s.stats[key] = maxi(0, int(raw_stats.get(key, 0)))

	# Indices : une ancienne sauvegarde déjà avancée ne doit pas les rejouer.
	var forge_hint_default := int(s.stats.blocks_broken) > 0
	s.hint_forge_seen = _as_bool(raw.get("hint_forge_seen", forge_hint_default), forge_hint_default)
	var relic_hint_default := relics_owned(s) > 0
	s.hint_relic_seen = _as_bool(raw.get("hint_relic_seen", relic_hint_default), relic_hint_default)

	var raw_daily: Dictionary = raw.get("daily", {}) if raw.get("daily", {}) is Dictionary else {}
	var daily := _fresh_daily(String(raw_daily.get("date", "")))
	for key in ["taps", "blocks", "fevers", "bosses", "goldens", "crits"]:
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
		var kind := String(rb.get("kind", ""))
		block_valid = b_idx >= 0 and b_idx < GameData.BIOMES.size() and bool(s.biomes_unlocked[b_idx]) \
			and kind in ["normal", "golden", "boss"] and float(rb.get("max_hp", 0.0)) > 0.0
		if block_valid:
			var max_hp := float(rb.get("max_hp", 1.0))
			var fallback := _make_block(b_idx, kind, clampi(int(rb.get("cycle", s.block_serial)), 0, 100000000))
			s.block = {
				"biome": b_idx,
				"kind": kind,
				"name": String(rb.get("name", fallback.name)),
				"hp": clampf(float(rb.get("hp", max_hp)), 0.01, max_hp),
				"max_hp": max_hp,
				"reward": maxf(1.0, float(rb.get("reward", fallback.reward))),
				"cycle": maxi(0, int(rb.get("cycle", s.block_serial)))
			}
			if s.block.hp <= 0.01:
				s.block = _make_block(s.current_biome, "normal", s.block_serial)
			else:
				s.current_biome = s.block.biome
	if not block_valid:
		s.block = _make_block(s.current_biome, "normal", s.block_serial)
	return s


# ---------------------------------------------------------------------------
# Blocs et progression
# ---------------------------------------------------------------------------

func _make_block(biome_idx: int, kind: String, cycle: int) -> Dictionary:
	var b := GameData.biome(biome_idx)
	var hp := GameData.BASE_BLOCK_HP * float(b.hp_mult)
	var reward := GameData.BASE_BLOCK_REWARD * float(b.reward_mult)
	var block_name := ""
	match kind:
		"boss":
			hp *= GameData.BOSS_HP_MULT
			reward *= GameData.BOSS_REWARD_MULT
			block_name = String(b.guardian_name)
		"golden":
			hp *= GameData.GOLDEN_HP_MULT
			reward *= GameData.GOLDEN_REWARD_MULT
			block_name = "Filon doré"
		_:
			var names: Array = b.block_names
			block_name = String(names[posmod(cycle, names.size())])
	return {
		"biome": biome_idx, "kind": kind, "name": block_name,
		"hp": hp, "max_hp": hp, "reward": reward, "cycle": cycle
	}


func _spawn_next(state: Dictionary, biome_idx: int, rng: RandomNumberGenerator, forced_kind: String = "") -> Dictionary:
	var pb: Dictionary = state.per_biome[biome_idx]
	var kind := forced_kind
	if kind == "":
		if int(pb.blocks_since_boss) >= GameData.BOSS_EVERY:
			kind = "boss"
		elif rng != null and rng.randf() < golden_chance(state):
			kind = "golden"
		else:
			kind = "normal"
	var cycle := int(state.block_serial)
	state.block_serial = cycle + 1
	state.block = _make_block(biome_idx, kind, cycle)
	return state.block


func normal_reward(state: Dictionary, biome_idx: int = -1) -> float:
	var idx := int(state.current_biome) if biome_idx < 0 else biome_idx
	return GameData.BASE_BLOCK_REWARD * float(GameData.biome(idx).reward_mult)


# ---------------------------------------------------------------------------
# Statistiques du joueur
# ---------------------------------------------------------------------------

func upgrade_level(state: Dictionary, id: String) -> int:
	return int(state.upgrades.get(id, 0))


func constellation_level(state: Dictionary, id: String) -> int:
	return int(state.constellations.get(id, 0))


func relic_level(state: Dictionary, id: String) -> int:
	return int(state.relics.get(id, 0))


func relics_owned(state: Dictionary) -> int:
	var n := 0
	for id in RELIC_KEYS:
		if relic_level(state, id) > 0:
			n += 1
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
		if shards >= int(GameData.biome(i).unlock_cost):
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
	return base * mult


func combo_step(state: Dictionary) -> float:
	return GameData.COMBO_BASE_STEP + GameData.COMBO_LEVEL_STEP * float(upgrade_level(state, "resonance"))


func combo_max(state: Dictionary) -> int:
	return GameData.COMBO_BASE_MAX + GameData.COMBO_LEVEL_MAX * upgrade_level(state, "resonance")


func combo_window(state: Dictionary) -> float:
	return GameData.COMBO_BASE_WINDOW + GameData.COMBO_LEVEL_WINDOW * float(upgrade_level(state, "resonance"))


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
	return clampf(c, 0.0, GameData.MAX_CRIT_CHANCE)


func shards_multiplier(state: Dictionary) -> float:
	var fortune := 1.0 + 0.12 * float(upgrade_level(state, "fortune"))
	var plume := 1.0 + relic_bonus(state, "plume")
	var clarte := 1.0 + 0.15 * float(constellation_level(state, "clarte"))
	return fortune * plume * clarte


func golden_chance(state: Dictionary) -> float:
	return minf(0.35, GameData.GOLDEN_BASE_CHANCE + 0.004 * float(upgrade_level(state, "fortune")))


func crystal_multiplier(state: Dictionary) -> float:
	return 1.0 + relic_bonus(state, "oeil") + 0.10 * float(constellation_level(state, "etoile"))


func sentinel_active(state: Dictionary) -> bool:
	return upgrade_level(state, "sentinel") > 0


func sentinel_damage(state: Dictionary) -> float:
	var lvl := float(upgrade_level(state, "sentinel"))
	return 5.0 + 2.4 * lvl


func sentinel_interval(state: Dictionary) -> float:
	var lvl := upgrade_level(state, "sentinel")
	var base := maxf(0.55, 2.2 - 0.05 * float(lvl))
	var speed := 1.0 + relic_bonus(state, "boussole") + 0.10 * float(constellation_level(state, "maree"))
	return base / speed


func sentinel_dps(state: Dictionary) -> float:
	if not sentinel_active(state):
		return 0.0
	return sentinel_damage(state) / sentinel_interval(state)


func offline_multiplier(state: Dictionary) -> float:
	return 1.0 + relic_bonus(state, "boussole") + 0.15 * float(constellation_level(state, "maree"))


func offline_sps(state: Dictionary) -> float:
	if not sentinel_active(state):
		return 0.0
	var b := GameData.biome(int(state.current_biome))
	var normal_hp := GameData.BASE_BLOCK_HP * float(b.hp_mult)
	var base_reward := GameData.BASE_BLOCK_REWARD * float(b.reward_mult)
	return sentinel_dps(state) / normal_hp * base_reward * shards_multiplier(state) * offline_multiplier(state)


func fever_duration(state: Dictionary) -> float:
	return GameData.FEVER_DURATION + 2.0 * float(constellation_level(state, "ruee"))


func fever_multiplier(state: Dictionary) -> float:
	return GameData.FEVER_MULT + 0.25 * float(constellation_level(state, "ruee"))


func is_fever(state: Dictionary, now: float) -> bool:
	return float(state.fever_end) > now


func fever_time_left(state: Dictionary, now: float) -> float:
	return maxf(0.0, float(state.fever_end) - now)


# ---------------------------------------------------------------------------
# Monnaies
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


func _break_block(state: Dictionary, now: float, rng: RandomNumberGenerator, events: Dictionary, combo_mult_arg: float) -> void:
	var block: Dictionary = state.block
	var b := int(block.biome)
	var kind := String(block.kind)
	var pb: Dictionary = state.per_biome[b]

	var mult := shards_multiplier(state) * combo_mult_arg
	if bool(events.get("fever_active", false)):
		mult *= fever_multiplier(state)
	var break_shards := int(max(1.0, round(float(block.reward) * mult)))
	_add_shards(state, break_shards)

	var crystals_gained := 0
	if kind == "golden":
		crystals_gained = int(max(1.0, round(1.0 * crystal_multiplier(state))))
	elif kind == "boss":
		crystals_gained = int(max(1.0, round(float(2 + b) * crystal_multiplier(state))))
	if crystals_gained > 0:
		_add_crystals(state, crystals_gained)

	state.stats.blocks_broken = int(state.stats.blocks_broken) + 1
	state.daily.blocks = int(state.daily.get("blocks", 0)) + 1
	pb.blocks_broken = int(pb.blocks_broken) + 1

	if kind == "golden":
		state.stats.goldens = int(state.stats.goldens) + 1
		state.daily.goldens = int(state.daily.get("goldens", 0)) + 1
		pb.blocks_since_boss = int(pb.blocks_since_boss) + 1
	elif kind == "boss":
		state.stats.bosses_defeated = int(state.stats.bosses_defeated) + 1
		state.daily.bosses = int(state.daily.get("bosses", 0)) + 1
		pb.bosses = int(pb.bosses) + 1
		pb.blocks_since_boss = 0
		var relic_id := String(GameData.biome(b).relic_id)
		var owned := relic_level(state, relic_id)
		if owned <= 0:
			var first_guardian := int(pb.bosses) == 1
			if first_guardian or rng.randf() < 0.35:
				state.relics[relic_id] = 1
				state.stats.relics_found = int(state.stats.relics_found) + 1
				events.relic_drop = relic_id
				events.relic_new = true
				events.relic_first = first_guardian
		elif rng.randf() < 0.35:
			var dup := 3
			_add_crystals(state, dup)
			crystals_gained += dup
			events.duplicate_relic = true
			events.duplicate_crystals = dup
	else:
		pb.blocks_since_boss = int(pb.blocks_since_boss) + 1

	events.duplicate_relic = bool(events.get("duplicate_relic", false))
	events.broke = true
	events.break_shards = break_shards
	events.shards_gained = int(events.get("shards_gained", 0)) + break_shards
	events.crystals_gained = crystals_gained

	var next_block := _spawn_next(state, b, rng)
	events.new_block_kind = String(next_block.kind)
	events.new_block_name = String(next_block.name)
	events.boss_spawned = String(next_block.kind) == "boss"

	if not bool(events.get("fever_active", false)):
		state.fever_meter = minf(100.0, float(state.fever_meter) + GameData.FEVER_BREAK_GAIN)
		_check_fever(state, now, events)


# ---------------------------------------------------------------------------
# Coups du joueur et frappes automatiques
# ---------------------------------------------------------------------------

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
	var combo_now := int(state.combo)
	var combo_raised := chain_alive and combo_now > prev_combo
	var combo_maxed := combo_now >= cmax

	var active_fever := is_fever(state, now)
	var combo_mult := combo_multiplier(state)
	var crit := rng.randf() < crit_chance(state)
	var dmg := pickaxe_damage(state)
	if crit:
		dmg *= GameData.CRIT_MULT

	var block: Dictionary = state.block
	var old_hp := float(block.hp)
	block.hp = maxf(0.0, old_hp - dmg)
	var applied_damage := old_hp - float(block.hp)

	state.stats.taps = int(state.stats.taps) + 1
	state.stats.damage_dealt = float(state.stats.damage_dealt) + applied_damage
	if crit:
		state.stats.crits = int(state.stats.crits) + 1
		state.daily.crits = int(state.daily.get("crits", 0)) + 1
	state.daily.taps = int(state.daily.get("taps", 0)) + 1

	var events := {
		"source": "tap", "damage": applied_damage, "crit": crit, "hit_shards": 0,
		"break_shards": 0, "shards_gained": 0, "crystals_gained": 0, "broke": false,
		"kind": String(block.kind), "block_name": String(block.name), "biome": int(block.biome),
		"fever_started": false, "fever_active": active_fever, "combo": combo_now,
		"combo_prev": prev_combo, "combo_raised": combo_raised, "combo_max": cmax, "combo_maxed": combo_maxed,
		"block_hp": float(block.hp), "block_max_hp": float(block.max_hp),
		"relic_drop": "", "relic_new": false, "duplicate_relic": false, "duplicate_crystals": 0,
		"new_block_kind": String(block.kind), "new_block_name": String(block.name), "boss_spawned": false
	}

	var fm := fever_multiplier(state) if active_fever else 1.0
	var hit_shards := int(max(1.0, round(float(block.reward) * GameData.HIT_SHARD_FRACTION * shards_multiplier(state) * combo_mult * fm)))
	_add_shards(state, hit_shards)
	events.hit_shards = hit_shards
	events.shards_gained = hit_shards

	if float(block.hp) <= 0.001:
		_break_block(state, now, rng, events, combo_mult)
	else:
		if not active_fever:
			state.fever_meter = minf(100.0, float(state.fever_meter) + GameData.FEVER_HIT_GAIN)
			_check_fever(state, now, events)
		events.block_hp = float(state.block.hp)
	return events


func tick_auto(state: Dictionary, now: float, rng: RandomNumberGenerator, delta: float) -> Array:
	## Avance les frappes automatiques de la Sentinelle. Retourne les événements produits.
	if float(state.fever_end) > 0.0 and now >= float(state.fever_end):
		state.fever_end = 0.0
	var events: Array = []
	if delta <= 0.0 or not sentinel_active(state):
		state.auto_timer = 0.0
		return events
	var interval := sentinel_interval(state)
	state.auto_timer = float(state.auto_timer) + delta
	var strikes := 0
	while float(state.auto_timer) >= interval and strikes < 8:
		state.auto_timer = float(state.auto_timer) - interval
		events.append(_auto_strike(state, now, rng))
		strikes += 1
	return events


func _auto_strike(state: Dictionary, now: float, rng: RandomNumberGenerator) -> Dictionary:
	var active_fever := is_fever(state, now)
	var block: Dictionary = state.block
	var old_hp := float(block.hp)
	var dmg := sentinel_damage(state)
	block.hp = maxf(0.0, old_hp - dmg)
	var applied := old_hp - float(block.hp)
	state.stats.damage_dealt = float(state.stats.damage_dealt) + applied

	var events := {
		"source": "sentinel", "damage": applied, "crit": false, "hit_shards": 0,
		"break_shards": 0, "shards_gained": 0, "crystals_gained": 0, "broke": false,
		"kind": String(block.kind), "block_name": String(block.name), "biome": int(block.biome),
		"fever_started": false, "fever_active": active_fever, "combo": int(state.combo),
		"block_hp": float(block.hp), "block_max_hp": float(block.max_hp),
		"relic_drop": "", "relic_new": false, "duplicate_relic": false, "duplicate_crystals": 0,
		"new_block_kind": String(block.kind), "new_block_name": String(block.name), "boss_spawned": false
	}

	var fm := fever_multiplier(state) if active_fever else 1.0
	var hit_shards := int(max(1.0, round(float(block.reward) * 0.08 * shards_multiplier(state) * fm)))
	_add_shards(state, hit_shards)
	events.hit_shards = hit_shards
	events.shards_gained = hit_shards

	if float(block.hp) <= 0.001:
		_break_block(state, now, rng, events, 1.0)
	else:
		if not active_fever:
			state.fever_meter = minf(100.0, float(state.fever_meter) + GameData.FEVER_AUTO_HIT_GAIN)
			_check_fever(state, now, events)
		events.block_hp = float(state.block.hp)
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


func unlock_biome(state: Dictionary, idx: int) -> bool:
	if idx <= 0 or idx >= GameData.BIOMES.size():
		return false
	if bool(state.biomes_unlocked[idx]):
		return false
	var cost := int(GameData.biome(idx).unlock_cost)
	if int(state.shards) < cost:
		return false
	state.shards = int(state.shards) - cost
	state.biomes_unlocked[idx] = true
	travel_biome(state, idx)
	return true


func travel_biome(state: Dictionary, idx: int) -> bool:
	if idx < 0 or idx >= GameData.BIOMES.size():
		return false
	if not bool(state.biomes_unlocked[idx]):
		return false
	state.current_biome = idx
	state.combo = 0
	state.last_hit_time = -1000.0
	state.auto_timer = 0.0
	_spawn_next(state, idx, null)
	return true


# ---------------------------------------------------------------------------
# Renaissance
# ---------------------------------------------------------------------------

func can_prestige(state: Dictionary) -> bool:
	return int(state.run_shards_earned) >= GameData.PRESTIGE_THRESHOLD


func prestige_reward(state: Dictionary) -> int:
	var run := float(state.run_shards_earned)
	if run < float(GameData.PRESTIGE_THRESHOLD):
		return 0
	return maxi(1, int(floor(3.0 * pow(run / float(GameData.PRESTIGE_THRESHOLD), 0.55))))


func prestige(state: Dictionary) -> int:
	var reward := prestige_reward(state)
	if reward <= 0:
		return 0
	state.stats.best_run_shards = maxi(int(state.stats.best_run_shards), int(state.run_shards_earned))
	var heritage := constellation_level(state, "heritage")
	state.shards = 0
	state.run_shards_earned = 0
	state.current_biome = 0
	state.biomes_unlocked = [true, false, false, false, false]
	state.per_biome = _fresh_per_biome()
	state.upgrades = {"pickaxe": 3 * heritage, "resonance": 0, "sentinel": heritage, "fortune": 0}
	state.combo = 0
	state.last_hit_time = -1000.0
	state.fever_meter = 0.0
	state.fever_end = 0.0
	state.auto_timer = 0.0
	state.stardust = int(state.stardust) + reward
	state.stats.prestiges = int(state.stats.prestiges) + 1
	state.stats.stardust_earned = int(state.stats.stardust_earned) + reward
	state.block = _make_block(0, "normal", int(state.block_serial))
	state.block_serial = int(state.block_serial) + 1
	return reward


# ---------------------------------------------------------------------------
# Offline
# ---------------------------------------------------------------------------

func apply_offline(state: Dictionary, now: float, max_seconds: int = GameData.OFFLINE_CAP_SECONDS) -> Dictionary:
	var last := float(state.get("last_seen", now))
	var elapsed := int(maxf(0.0, now - last))
	state.last_seen = now
	if elapsed < 60 or not sentinel_active(state):
		return {"seconds": 0, "raw_seconds": elapsed, "shards": 0, "rate": 0.0}
	var capped := mini(elapsed, max_seconds)
	var rate := offline_sps(state)
	var gain := int(floor(rate * float(capped)))
	if gain < 1:
		return {"seconds": 0, "raw_seconds": elapsed, "shards": 0, "rate": rate}
	_add_shards(state, gain)
	return {"seconds": capped, "raw_seconds": elapsed, "shards": gain, "rate": rate}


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


func _blessing_next_streak(state: Dictionary, today: String, yesterday: String) -> int:
	var b: Dictionary = state.blessing
	if String(b.last_date) == yesterday:
		return int(b.streak) + 1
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


func achievement_value(state: Dictionary, def: Dictionary) -> int:
	match String(def.stat):
		"relics_owned":
			return relics_owned(state)
		"biomes_unlocked":
			return biomes_owned(state)
		_:
			return int(state.stats.get(String(def.stat), 0))


func achievement_progress(state: Dictionary, def: Dictionary) -> int:
	return mini(int(def.target), achievement_value(state, def))


func is_achievement_claimable(state: Dictionary, def: Dictionary) -> bool:
	if bool(state.achievements_claimed.get(String(def.id), false)):
		return false
	return achievement_value(state, def) >= int(def.target)


func claim_achievement(state: Dictionary, id: String) -> bool:
	var def := GameData.achievement(id)
	if def.is_empty() or not is_achievement_claimable(state, def):
		return false
	var crystals := int(def.crystals)
	_add_crystals(state, crystals)
	state.achievements_claimed[String(id)] = true
	state.stats.achievements_claimed = int(state.stats.achievements_claimed) + 1
	return true


func has_any_claim(state: Dictionary, today: String, yesterday: String) -> bool:
	if blessing_preview(state, today, yesterday).claimable:
		return true
	var ids: Array = state.quests.get("ids", [])
	for i in ids.size():
		if is_quest_claimable(state, i):
			return true
	for def in GameData.ACHIEVEMENTS:
		if is_achievement_claimable(state, def):
			return true
	return false
