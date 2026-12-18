class_name GameData
extends RefCounted
## Données statiques du jeu « Block Miner ».
## Tous les contenus (textes, biomes, reliques, défis) sont originaux.

const GAME_TITLE := "Block Miner"
const SAVE_VERSION := 1

const BASE_BLOCK_HP := 30.0
const BASE_BLOCK_REWARD := 12.0
const BOSS_EVERY := 10
const BOSS_HP_MULT := 8.0
const BOSS_REWARD_MULT := 10.0
const GOLDEN_HP_MULT := 1.5
const GOLDEN_REWARD_MULT := 4.0
const GOLDEN_BASE_CHANCE := 0.12
const OFFLINE_CAP_SECONDS := 8 * 3600
const FEVER_DURATION := 8.0
const FEVER_MULT := 3.0
const PRESTIGE_THRESHOLD := 15000000
const RELIC_MAX_LEVEL := 5
const RELIC_FACTOR_STEP := 0.5
const MAX_CRIT_CHANCE := 0.75
const BASE_CRIT_CHANCE := 0.08
const CRIT_MULT := 2.5
const HIT_SHARD_FRACTION := 0.12
const COMBO_BASE_STEP := 0.012
const COMBO_LEVEL_STEP := 0.0006
const COMBO_BASE_MAX := 40
const COMBO_LEVEL_MAX := 6
const COMBO_BASE_WINDOW := 1.6
const COMBO_LEVEL_WINDOW := 0.08
const PICKAXE_BASE_DAMAGE := 10.0
const PICKAXE_LEVEL_DAMAGE := 3.0
const FEVER_HIT_GAIN := 6.0
const FEVER_BREAK_GAIN := 12.0
const FEVER_AUTO_HIT_GAIN := 3.0
const FEVER_AUTO_BREAK_GAIN := 8.0

const BIOMES = [
	{
		"id": "aube",
		"name": "Sanctuaire de l'Aube",
		"short": "Aube",
		"subtitle": "Là où le premier rayon a éveillé la pierre.",
		"unlock_cost": 0,
		"hp_mult": 1.0,
		"reward_mult": 1.0,
		"block_names": ["Cristal d'aube", "Quartz solaire", "Silex lumineux"],
		"guardian_name": "Gardien de l'Aube",
		"relic_id": "plume",
		"colors": {
			"bg_top": "#061226", "bg_bottom": "#102B45",
			"primary": "#5FF3E0", "secondary": "#FFD36A",
			"glow": "#3EC7FF", "ground": "#040914",
			"deep": "#0B1B33"
		}
	},
	{
		"id": "jade",
		"name": "Canopée de Jade",
		"short": "Jade",
		"subtitle": "Une forêt de cristaux verts, chaude de lucioles.",
		"unlock_cost": 5000,
		"hp_mult": 2.5,
		"reward_mult": 3.5,
		"block_names": ["Jade vivante", "Émeraude des bois", "Cœur de mousse"],
		"guardian_name": "Colosse de Jade",
		"relic_id": "graine",
		"colors": {
			"bg_top": "#041713", "bg_bottom": "#0E3428",
			"primary": "#71F5B4", "secondary": "#F4E27A",
			"glow": "#3FE08D", "ground": "#030D0B",
			"deep": "#0A261E"
		}
	},
	{
		"id": "saphir",
		"name": "Abîme Saphir",
		"short": "Saphir",
		"subtitle": "Des cathédrales bleues suspendues dans la marée céleste.",
		"unlock_cost": 120000,
		"hp_mult": 7.0,
		"reward_mult": 11.0,
		"block_names": ["Saphir des profondeurs", "Cristal de marée", "Écume bleue"],
		"guardian_name": "Léviathan de Saphir",
		"relic_id": "boussole",
		"colors": {
			"bg_top": "#050B29", "bg_bottom": "#102657",
			"primary": "#6DB5FF", "secondary": "#8AF0FF",
			"glow": "#3B7CFF", "ground": "#030716",
			"deep": "#0B1B46"
		}
	},
	{
		"id": "ambre",
		"name": "Forge d'Ambre",
		"short": "Ambre",
		"subtitle": "Le métal chante quand les rubis touchent la lave d'or.",
		"unlock_cost": 1500000,
		"hp_mult": 18.0,
		"reward_mult": 38.0,
		"block_names": ["Ambre ardent", "Rubis de forge", "Obsidienne solaire"],
		"guardian_name": "Forgeron d'Ambre",
		"relic_id": "comete",
		"colors": {
			"bg_top": "#1B0A12", "bg_bottom": "#432019",
			"primary": "#FFB05C", "secondary": "#FF7D8A",
			"glow": "#FF7A3D", "ground": "#10060A",
			"deep": "#31151B"
		}
	},
	{
		"id": "nova",
		"name": "Cœur de Nova",
		"short": "Nova",
		"subtitle": "Au bord du vide, la lumière devient cristal.",
		"unlock_cost": 40000000,
		"hp_mult": 45.0,
		"reward_mult": 130.0,
		"block_names": ["Noyau de nova", "Cristal céleste", "Prisme d'étoile"],
		"guardian_name": "Souverain Nova",
		"relic_id": "oeil",
		"colors": {
			"bg_top": "#100A2E", "bg_bottom": "#2A1758",
			"primary": "#C5B4FF", "secondary": "#FFE6A8",
			"glow": "#9D6BFF", "ground": "#070416",
			"deep": "#1D1146"
		}
	}
]

const UPGRADES = [
	{
		"id": "pickaxe", "name": "Pic d'Aurore", "icon": "pickaxe", "color": "#5FF3E0",
		"desc": "Chaque niveau renforce ton pic et brise les filons plus vite.",
		"base_cost": 25, "growth": 1.16
	},
	{
		"id": "resonance", "name": "Résonance", "icon": "echo", "color": "#FFD36A",
		"desc": "+0,06 % par combo, +6 combos max et +0,08 s de fenêtre.",
		"base_cost": 120, "growth": 1.24
	},
	{
		"id": "sentinel", "name": "Sentinelle", "icon": "sentinel", "color": "#A78BFA",
		"desc": "Une gardienne frappe le filon automatiquement, même hors-ligne.",
		"base_cost": 180, "growth": 1.19
	},
	{
		"id": "fortune", "name": "Veine dorée", "icon": "fortune", "color": "#FF9E7A",
		"desc": "+12 % d'éclats et +0,4 % de chance de filon doré par niveau.",
		"base_cost": 400, "growth": 1.28
	}
]

const RELICS = [
	{
		"id": "plume", "name": "Plume de Phénix", "icon": "plume", "color": "#FFB86B",
		"perk": "shards", "base": 0.06,
		"desc": "Une plume tiède qui transforme chaque éclat en lumière.",
		"source": "Vaincs le Gardien de l'Aube"
	},
	{
		"id": "graine", "name": "Graine de Lumière", "icon": "graine", "color": "#71F5B4",
		"perk": "damage", "base": 0.08,
		"desc": "Une pousse de jade qui alourdit ton pic sans le ralentir.",
		"source": "Vaincs le Colosse de Jade"
	},
	{
		"id": "boussole", "name": "Boussole des Marées", "icon": "boussole", "color": "#6DB5FF",
		"perk": "sentinel", "base": 0.12,
		"desc": "Elle indique toujours le filon que ta Sentinelle doit frapper.",
		"source": "Vaincs le Léviathan de Saphir"
	},
	{
		"id": "comete", "name": "Éclat de Comète", "icon": "comete", "color": "#FFB05C",
		"perk": "crit", "base": 0.04,
		"desc": "Un fragment d'étoile filante qui guide les coups parfaits.",
		"source": "Vaincs le Forgeron d'Ambre"
	},
	{
		"id": "oeil", "name": "Œil du Gardien", "icon": "oeil", "color": "#C5B4FF",
		"perk": "crystals", "base": 0.10,
		"desc": "Il voit les cristaux rares avant même qu'ils n'apparaissent.",
		"source": "Vaincs le Souverain Nova"
	}
]

const CONSTELLATIONS = [
	{
		"id": "clarte", "name": "Clarté", "icon": "star", "color": "#FFD36A",
		"desc": "+15 % d'éclats par niveau.", "max_level": 8, "cost_base": 1, "cost_step": 1
	},
	{
		"id": "puissance", "name": "Puissance", "icon": "pickaxe", "color": "#5FF3E0",
		"desc": "+12 % de dégâts du pic par niveau.", "max_level": 8, "cost_base": 1, "cost_step": 1
	},
	{
		"id": "heritage", "name": "Héritage", "icon": "sun", "color": "#FFE6A8",
		"desc": "Chaque Renaissance commence avec +3 niveaux de Pic et +1 de Sentinelle.",
		"max_level": 3, "cost_base": 3, "cost_step": 3
	},
	{
		"id": "maree", "name": "Marée cosmique", "icon": "boussole", "color": "#6DB5FF",
		"desc": "+15 % hors-ligne et +10 % de vitesse Sentinelle par niveau.",
		"max_level": 5, "cost_base": 2, "cost_step": 2
	},
	{
		"id": "etoile", "name": "Étoile filante", "icon": "comete", "color": "#FFB05C",
		"desc": "+4 % de chance critique et +10 % de cristaux par niveau.",
		"max_level": 5, "cost_base": 3, "cost_step": 2
	},
	{
		"id": "ruee", "name": "Cœur de la Ruée", "icon": "flame", "color": "#FF7D8A",
		"desc": "+2 s de Ruée et +0,25 au multiplicateur par niveau.",
		"max_level": 4, "cost_base": 4, "cost_step": 2
	}
]

const QUESTS = [
	{
		"id": "taps", "title": "Poigne d'acier", "desc": "Donne des coups au cristal",
		"stat": "taps", "target": 150, "crystals": 2, "icon": "bolt", "color": "#5FF3E0"
	},
	{
		"id": "blocks", "title": "Briseur de filons", "desc": "Brise des filons",
		"stat": "blocks", "target": 20, "crystals": 2, "icon": "pickaxe", "color": "#FFD36A"
	},
	{
		"id": "fevers", "title": "Danse de l'Aurore", "desc": "Déclenche des Ruées",
		"stat": "fevers", "target": 3, "crystals": 3, "icon": "flame", "color": "#FF9E7A"
	},
	{
		"id": "bosses", "title": "Chasseuse de gardiens", "desc": "Vaincs des gardiens",
		"stat": "bosses", "target": 2, "crystals": 4, "icon": "crown", "color": "#C5B4FF"
	},
	{
		"id": "goldens", "title": "Ruée vers l'or", "desc": "Brise des filons dorés",
		"stat": "goldens", "target": 3, "crystals": 3, "icon": "fortune", "color": "#FFD36A"
	},
	{
		"id": "crits", "title": "Œil de faucon", "desc": "Réussis des coups critiques",
		"stat": "crits", "target": 25, "crystals": 3, "icon": "star", "color": "#6DB5FF"
	}
]

const ACHIEVEMENTS = [
	{"id": "first_break", "name": "Premier éclat", "desc": "Briser ton premier filon", "stat": "blocks_broken", "target": 1, "crystals": 1, "icon": "pickaxe", "color": "#5FF3E0"},
	{"id": "tapper_500", "name": "Poigne d'acier", "desc": "Donner 500 coups", "stat": "taps", "target": 500, "crystals": 2, "icon": "bolt", "color": "#FFE6A8"},
	{"id": "breaker_100", "name": "Briseur de filons", "desc": "Briser 100 filons", "stat": "blocks_broken", "target": 100, "crystals": 3, "icon": "shard", "color": "#5FF3E0"},
	{"id": "crit_100", "name": "Œil perçant", "desc": "Réussir 100 coups critiques", "stat": "crits", "target": 100, "crystals": 3, "icon": "star", "color": "#6DB5FF"},
	{"id": "boss_10", "name": "Chasseuse de gardiens", "desc": "Vaincre 10 gardiens", "stat": "bosses_defeated", "target": 10, "crystals": 5, "icon": "crown", "color": "#C5B4FF"},
	{"id": "fever_25", "name": "Danse de l'Aurore", "desc": "Déclencher 25 Ruées", "stat": "fevers_triggered", "target": 25, "crystals": 4, "icon": "flame", "color": "#FF9E7A"},
	{"id": "relics_3", "name": "Collectionneuse", "desc": "Obtenir 3 reliques", "stat": "relics_owned", "target": 3, "crystals": 5, "icon": "gem", "color": "#FFB86B"},
	{"id": "biomes_4", "name": "Grande voyageuse", "desc": "Débloquer 4 sanctuaires", "stat": "biomes_unlocked", "target": 4, "crystals": 6, "icon": "map", "color": "#71F5B4"},
	{"id": "prestige_1", "name": "Nouvelle aube", "desc": "Effectuer une Renaissance", "stat": "prestiges", "target": 1, "crystals": 8, "icon": "sun", "color": "#FFD36A"},
	{"id": "legend_10000", "name": "Légende d'Aurore", "desc": "Donner 10 000 coups", "stat": "taps", "target": 10000, "crystals": 15, "icon": "trophy", "color": "#FFE6A8"}
]

const BLESSING_SHARDS := [150, 250, 400, 600, 850, 1200, 2000]
const BLESSING_CRYSTALS := [1, 1, 2, 2, 3, 3, 5]


static func biome(idx: int) -> Dictionary:
	return BIOMES[clampi(idx, 0, BIOMES.size() - 1)]


static func find_def(list: Array, id: String) -> Dictionary:
	for item in list:
		if item.get("id", "") == id:
			return item
	return {}


static func upgrade(id: String) -> Dictionary:
	return find_def(UPGRADES, id)


static func relic(id: String) -> Dictionary:
	return find_def(RELICS, id)


static func constellation(id: String) -> Dictionary:
	return find_def(CONSTELLATIONS, id)


static func quest(id: String) -> Dictionary:
	return find_def(QUESTS, id)


static func achievement(id: String) -> Dictionary:
	return find_def(ACHIEVEMENTS, id)


static func format_number(value) -> String:
	## Formate un nombre en français : 1 250, 12,5 k, 3,4 M, etc.
	var n := float(value)
	if is_nan(n) or is_inf(n):
		return "0"
	var neg := n < 0.0
	n = absf(n)
	var out := ""
	if n < 10000.0:
		out = _group_int(int(floor(n + 0.0001)))
		if neg:
			out = "-" + out
		return out
	var suffixes := ["k", "M", "Md", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd"]
	var tier := -1
	var scaled := n
	while scaled >= 1000.0 and tier < suffixes.size() - 1:
		scaled /= 1000.0
		tier += 1
	var decimals := 1
	if scaled >= 100.0:
		decimals = 0
	var text := ""
	if decimals == 0:
		var rounded := int(round(scaled))
		if rounded >= 1000 and tier < suffixes.size() - 1:
			scaled /= 1000.0
			tier += 1
			rounded = int(round(scaled))
		text = str(rounded)
	else:
		text = str(snappedf(scaled, 0.1)).replace(".", ",")
		if text.ends_with(",0"):
			text = text.trim_suffix(",0")
	out = text + " " + suffixes[tier]
	if neg:
		out = "-" + out
	return out


static func _group_int(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = " " + out
	return out


static func format_decimal(value: float, decimals: int = 1) -> String:
	var s := str(snappedf(value, pow(10.0, -decimals))).replace(".", ",")
	if decimals > 0 and s.contains(","):
		while s.ends_with("0"):
			s = s.left(s.length() - 1)
		if s.ends_with(","):
			s = s.left(s.length() - 1)
	return s


static func format_percent(fraction: float) -> String:
	return format_decimal(fraction * 100.0, 1) + " %"


static func format_duration(seconds: int) -> String:
	var s := maxi(0, seconds)
	if s < 60:
		return "%d s" % s
	if s < 3600:
		return "%d min" % int(s / 60)
	var hours := int(s / 3600)
	var mins := int((s % 3600) / 60)
	if mins == 0:
		return "%d h" % hours
	return "%d h %02d min" % [hours, mins]


static func relic_factor(level: int) -> float:
	if level <= 0:
		return 0.0
	return 1.0 + float(level - 1) * RELIC_FACTOR_STEP


static func relic_bonus_fraction(id: String, level: int) -> float:
	var def := relic(id)
	if def.is_empty() or level <= 0:
		return 0.0
	return float(def.base) * relic_factor(level)


static func relic_bonus_text(id: String, level: int) -> String:
	var def := relic(id)
	if def.is_empty() or level <= 0:
		return "Relique verrouillée"
	var pct := int(round(float(def.base) * relic_factor(level) * 100.0))
	var suffix := ""
	match String(def.perk):
		"shards": suffix = "d'éclats"
		"damage": suffix = "de dégâts du pic"
		"sentinel": suffix = "hors-ligne et vitesse Sentinelle"
		"crit": suffix = "de chance critique"
		"crystals": suffix = "de cristaux"
		_: suffix = "de bonus"
	return "+%d %% %s" % [pct, suffix]


static func constellation_cost(def: Dictionary, level: int) -> int:
	if def.is_empty() or level >= int(def.max_level):
		return -1
	return int(def.cost_base) + int(def.cost_step) * level
