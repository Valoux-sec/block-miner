class_name GameData
extends RefCounted
## Données statiques du jeu « Block Miner ».
## Tous les contenus (textes, biomes, reliques, défis) sont originaux.

const GAME_TITLE := "Block Miner"
const SAVE_VERSION := 4

const BASE_BLOCK_HP := 30.0
const BASE_BLOCK_REWARD := 12.0
const BOSS_EVERY := 10
const BOSS_HP_MULT := 8.0
const BOSS_REWARD_MULT := 10.0
const GOLDEN_HP_MULT := 1.5
const GOLDEN_REWARD_MULT := 4.0
const GOLDEN_BASE_CHANCE := 0.12
const OFFLINE_CAP_SECONDS := 12 * 3600
const FEVER_DURATION := 8.0
const FEVER_MULT := 3.0
const PRESTIGE_THRESHOLD := 60000000
const PRESTIGE_THRESHOLD_GROWTH := 2.0
const MAX_ECONOMY_VALUE := 1000000000000000000
# Éternité : Forge primordiale (puits permanent de Noyaux et de Savoir) et défis de rendement.
const ETERNAL_BASE_CORES := 80
const ETERNAL_BASE_RESEARCH := 600
const ETERNAL_COST_GROWTH := 1.36
const ETERNAL_BONUS_PER_LEVEL := 0.08
const ETERNAL_MAX_LEVEL := 200
const CHALLENGE_SHARD_BASE := 5000000.0
const CHALLENGE_RATE_BASE := 2500.0
const CHALLENGE_TARGET_GROWTH := 2.4
const CHALLENGE_REWARD_CORES := 6
const CHALLENGE_REWARD_RESEARCH := 120
const CHALLENGE_REWARD_GROWTH := 1.2
const CHALLENGE_MAX_TIER := 9999
const CHALLENGE_KINDS := [
	{"id": "moisson", "title": "Moisson de l'ère", "desc": "Gagner %s éclats dans l'ère en cours.", "icon": "crystal", "color": "#FFD36A"},
	{"id": "cadence", "title": "Cadence hors-ligne", "desc": "Atteindre %s éclats/s en production hors-ligne.", "icon": "moon", "color": "#5FF3E0"},
]
# Défis éternels à modificateurs : un défi actif à la fois, objectif et récompenses croissants par rang.
const ETERNAL_CHALLENGE_MAX_RANK := 20
const ETERNAL_CHALLENGE_TARGET_GROWTH := 1.8
const ETERNAL_CHALLENGE_REWARD_GROWTH := 1.55
const ETERNAL_CHALLENGES := [
	{"id": "fureur", "name": "Marée de Ruée", "icon": "flame", "color": "#FFB86B", "metric": "fevers",
		"desc": "Déclencher %s Ruées pendant le défi.", "modifier": "Ruée brève : la jauge se remplit 50 % plus vite, mais la Ruée dure 3 s de moins.",
		"target": 3, "cores": 8, "research": 200, "crystals": 1},
	{"id": "chasse", "name": "Chasse aux gardiens", "icon": "crown", "color": "#FF9E7A", "metric": "bosses",
		"desc": "Vaincre %s gardiens pendant le défi.", "modifier": "Gardiens renforcés : leurs PV augmentent de 30 %.",
		"target": 5, "cores": 10, "research": 240, "crystals": 1},
	{"id": "disette", "name": "Serment de disette", "icon": "bolt", "color": "#5FF3E0", "metric": "shards",
		"desc": "Gagner %s éclats pendant le défi.", "modifier": "Énergie fragile : capacité énergétique −20 %, mais éclats gagnés ×1,25.",
		"target": 300000, "cores": 10, "research": 260, "crystals": 1},
	{"id": "profondeur", "name": "Descente sans filet", "icon": "depth", "color": "#B8A4FF", "metric": "depth_blocks",
		"desc": "Briser %s blocs dans les profondeurs (Prof. 1 ou plus).", "modifier": "Profondeurs hostiles : armure +10 points et butin ×1,20.",
		"target": 40, "cores": 12, "research": 280, "crystals": 2},
	{"id": "odyssee", "name": "Odyssée de la Faille", "icon": "boussole", "color": "#FF7D8A", "metric": "expeditions",
		"desc": "Terminer %s expédition de la Faille pendant le défi.", "modifier": "Expéditions exigeantes : PV des salles +20 %, récompenses ×1,30.",
		"target": 1, "cores": 16, "research": 360, "crystals": 2},
]
# Maîtrise par biome : points permanents (blocs + gardiens), paliers et bonus par sanctuaire.
const BIOME_MASTERY_THRESHOLDS := [25, 90, 240, 600, 1400]
const BIOME_MASTERY_BOSS_POINTS := 20
const BIOME_MASTERY_BONUS_PER_TIER := 0.03
const BIOME_MASTERY_MAX_TIER := 5
# Poussière stellaire : puits permanent ouvert quand constellations et sceaux sont complets.
const STARDUST_WELL_BASE_COST := 8
const STARDUST_WELL_COST_GROWTH := 1.32
const STARDUST_WELL_BONUS_PER_LEVEL := 0.10
const STARDUST_WELL_MAX_LEVEL := 200
# Renaissance assistée : option de confort débloquée par la constellation Boucle maîtrisée.
const ASSISTED_PRESTIGE_MIN_PCT := 100
const ASSISTED_PRESTIGE_MAX_PCT := 500
const ASSISTED_PRESTIGE_STEP := 25
const ASSISTED_PRESTIGE_DEFAULT_PCT := 100
# Onboarding progressif : 5 étapes guidées, dans l'ordre.
const ONBOARDING_STEPS := [
	{"id": "first_tap", "title": "Première frappe", "desc": "Touche le cristal pour gagner tes premiers éclats.", "icon": "tap", "color": "#FFE08F", "tab": "mine", "cta": "Frapper le cristal", "cta_a11y": "Frapper le cristal"},
	{"id": "first_upgrade", "title": "Première amélioration", "desc": "Améliore le Pic d'Aurore dans la Forge pour frapper plus fort.", "icon": "hammer", "color": "#5FF3E0", "tab": "forge", "cta": "Ouvrir la Forge", "cta_a11y": "Ouvrir la Forge"},
	{"id": "sentinel", "title": "Sentinelle", "desc": "Recrute la Sentinelle dans la Forge : elle frappe même hors-ligne.", "icon": "sentinel", "color": "#B8A4FF", "tab": "forge", "cta": "Ouvrir la Forge", "cta_a11y": "Ouvrir la Forge pour recruter la Sentinelle"},
	{"id": "empire", "title": "Empire minier", "desc": "Construis ta première installation dans l'Empire minier.", "icon": "factory", "color": "#FFB05C", "tab": "empire", "cta": "Ouvrir l'Empire", "cta_a11y": "Ouvrir l'Empire minier"},
	{"id": "renaissance", "title": "Renaissance", "desc": "Atteins le seuil d'éclats puis renais dans l'onglet Étoiles.", "icon": "star", "color": "#FFD36A", "tab": "stars", "cta": "Ouvrir les Étoiles", "cta_a11y": "Ouvrir les Étoiles pour renaître"},
]
const EXTRACTOR_RATE := 0.40
const DRONE_RATE := 0.005
const DRONE_OFFLINE_FLAT := 0.002
const REFINERY_RATE := 0.0009
const SENTINEL_AUTO_HIT_FRACTION := 0.08
const DRILL_AUTO_HIT_FRACTION := 0.06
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
		"boss_mechanic": "voile",
		"boss_phases": 2,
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
		"boss_mechanic": "regeneration",
		"boss_phases": 2,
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
		"boss_mechanic": "maree",
		"boss_phases": 3,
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
		"boss_mechanic": "forge",
		"boss_phases": 2,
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
		"boss_mechanic": "nova",
		"boss_phases": 3,
		"relic_id": "oeil",
		"colors": {
			"bg_top": "#100A2E", "bg_bottom": "#2A1758",
			"primary": "#C5B4FF", "secondary": "#FFE6A8",
			"glow": "#9D6BFF", "ground": "#070416",
			"deep": "#1D1146"
		}
	},
	{
		"id": "faille",
		"name": "Faille Primordiale",
		"short": "Faille",
		"subtitle": "Aux origines du monde, la roche se souvient de tout.",
		"unlock_cost": 500000000,
		"hp_mult": 120.0,
		"reward_mult": 420.0,
		"block_names": ["Éclat brut", "Roche tellurique", "Géode primordiale"],
		"guardian_name": "Colosse Primordial",
		"boss_mechanic": "primordiale",
		"boss_phases": 3,
		"relic_id": "primordial",
		"requires_seal": "eveil_faille",
		"colors": {
			"bg_top": "#1A0A12", "bg_bottom": "#3A1B2E",
			"primary": "#FFB86B", "secondary": "#FFE6A8",
			"glow": "#FF7A3D", "ground": "#0D0509",
			"deep": "#2B1424"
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
	},
	{
		"id": "primordial", "name": "Éclat Primordial", "icon": "core", "color": "#FFB86B",
		"perk": "empire", "base": 0.10,
		"desc": "Un fragment originel qui alimente toutes les machines de l'empire.",
		"source": "Vaincs le Colosse Primordial (Faille Primordiale)"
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
	},
	{
		"id": "assistance", "name": "Boucle maîtrisée", "icon": "echo", "color": "#5FF3E0",
		"desc": "Débloque la Renaissance assistée : seuil réglable et confirmation avant de relancer l'ère.",
		"max_level": 1, "cost_base": 6, "cost_step": 0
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
	},
	{
		"id": "rares", "title": "Veine rare", "desc": "Brise des minerais rares",
		"stat": "rares", "target": 2, "crystals": 3, "icon": "gem", "color": "#71F5B4"
	},
	{
		"id": "veins", "title": "Grande veine", "desc": "Brise des grandes veines",
		"stat": "veins", "target": 1, "crystals": 4, "icon": "crystal", "color": "#FFB86B"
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
	{"id": "legend_10000", "name": "Légende d'Aurore", "desc": "Donner 10 000 coups", "stat": "taps", "target": 10000, "crystals": 15, "icon": "trophy", "color": "#FFE6A8"},
	{"id": "first_depth", "name": "Descends plus bas", "desc": "Débloquer une deuxième profondeur", "stat": "depths_unlocked", "target": 2, "crystals": 2, "icon": "depth", "color": "#5FF3D0"},
	{"id": "first_rare", "name": "Veine rare", "desc": "Briser 1 minerai rare", "stat": "rare_blocks", "target": 1, "crystals": 2, "icon": "gem", "color": "#FFB86B"},
	{"id": "collector_10", "name": "Naturaliste", "desc": "Découvrir 10 minerais", "stat": "ores_discovered", "target": 10, "crystals": 3, "cores": 1, "icon": "book", "color": "#6DB5FF"},
	{"id": "tech_3", "name": "Chercheuse", "desc": "Étudier 3 technologies", "stat": "techs_bought", "target": 3, "crystals": 3, "icon": "tech", "color": "#5FF3E0"},
	{"id": "engineer_6", "name": "Ingénieure", "desc": "Construire 6 installations", "stat": "machines_bought", "target": 6, "crystals": 3, "icon": "factory", "color": "#C5B4FF"},
	{"id": "legendary_1", "name": "Chasseuse de légendes", "desc": "Vaincre 1 gardien légendaire", "stat": "legendary_bosses", "target": 1, "crystals": 6, "cores": 2, "icon": "crown", "color": "#FFD36A"},
	{"id": "prestige_3", "name": "Éternelle", "desc": "Effectuer 3 Renaissances", "stat": "prestiges", "target": 3, "crystals": 6, "icon": "sun", "color": "#FFD36A"},
	{"id": "seal_1", "name": "Sceau éternel", "desc": "Graver 1 sceau de l'empire", "stat": "seals_owned", "target": 1, "crystals": 5, "cores": 1, "icon": "seal", "color": "#FFE6A8"},
	{"id": "events_5", "name": "Baroudeuse", "desc": "Vivre 5 événements miniers", "stat": "events_experienced", "target": 5, "crystals": 3, "icon": "flame", "color": "#FF9E7A"},
	{"id": "collections_3", "name": "Collectionneuse", "desc": "Compléter 3 collections de profondeur", "stat": "collections_done", "target": 3, "crystals": 5, "cores": 1, "icon": "trophy", "color": "#71F5B4"}
]

# ---------------------------------------------------------------------------
# Profondeurs, minerais et types de filons
# ---------------------------------------------------------------------------

const BLOCK_KINDS := {
	"normal": {"hp": 1.0, "reward": 1.0, "label": "Filon"},
	"golden": {"hp": 1.5, "reward": 4.0, "label": "Filon doré"},
	"ore": {"hp": 2.2, "reward": 4.5, "label": "Minerai rare"},
	"vein": {"hp": 4.0, "reward": 8.0, "label": "Grande veine"},
	"boss": {"hp": 8.0, "reward": 10.0, "label": "Gardien"},
}

const DEPTHS := [
	[
		{"name": "Surface d'Aube", "short": "Surface", "subtitle": "Le premier filon, tendre et généreux.", "unlock_cost": 0, "hp_mult": 1.0, "reward_mult": 1.0, "armor": 0.0, "rare_chance": 0.03, "vein_chance": 0.012},
		{"name": "Galeries de quartz", "short": "Galeries", "subtitle": "La roche se densifie : les machines peinent, le pic mord encore.", "unlock_cost": 1200, "hp_mult": 1.8, "reward_mult": 2.3, "armor": 0.20, "rare_chance": 0.07, "vein_chance": 0.028},
		{"name": "Gouffre lumineux", "short": "Gouffre", "subtitle": "Des veines rares scintillent sous une croûte presque impénétrable.", "unlock_cost": 12000, "hp_mult": 3.6, "reward_mult": 5.6, "armor": 0.35, "rare_chance": 0.11, "vein_chance": 0.05},
	],
	[
		{"name": "Lisière de Jade", "short": "Lisière", "subtitle": "Des cristaux verts affleurent entre les racines.", "unlock_cost": 0, "hp_mult": 1.0, "reward_mult": 1.0, "armor": 0.0, "rare_chance": 0.03, "vein_chance": 0.012},
		{"name": "Racines profondes", "short": "Racines", "subtitle": "La sève minérale endurcit chaque bloc.", "unlock_cost": 18000, "hp_mult": 1.8, "reward_mult": 2.3, "armor": 0.20, "rare_chance": 0.07, "vein_chance": 0.028},
		{"name": "Cœur de la canopée", "short": "Cœur", "subtitle": "Le gardien des bois cache des trésors millénaires.", "unlock_cost": 150000, "hp_mult": 3.6, "reward_mult": 5.6, "armor": 0.35, "rare_chance": 0.11, "vein_chance": 0.05},
	],
	[
		{"name": "Berge de Saphir", "short": "Berge", "subtitle": "La marée céleste dépose ses premiers cristaux.", "unlock_cost": 0, "hp_mult": 1.0, "reward_mult": 1.0, "armor": 0.0, "rare_chance": 0.03, "vein_chance": 0.012},
		{"name": "Fosses de marée", "short": "Fosses", "subtitle": "Sous l'écume, les blocs se couvrent d'une gangue résistante.", "unlock_cost": 350000, "hp_mult": 1.8, "reward_mult": 2.3, "armor": 0.20, "rare_chance": 0.07, "vein_chance": 0.028},
		{"name": "Cathédrale noyée", "short": "Cathédrale", "subtitle": "Au fond du gouffre bleu, chaque filon est une promesse.", "unlock_cost": 2500000, "hp_mult": 3.6, "reward_mult": 5.6, "armor": 0.35, "rare_chance": 0.11, "vein_chance": 0.05},
	],
	[
		{"name": "Seuil d'Ambre", "short": "Seuil", "subtitle": "La chaleur de la forge effleure la pierre.", "unlock_cost": 0, "hp_mult": 1.0, "reward_mult": 1.0, "armor": 0.0, "rare_chance": 0.03, "vein_chance": 0.012},
		{"name": "Fonderies souterraines", "short": "Fonderies", "subtitle": "Le métal en fusion soude les filons entre eux.", "unlock_cost": 4500000, "hp_mult": 1.8, "reward_mult": 2.3, "armor": 0.20, "rare_chance": 0.07, "vein_chance": 0.028},
		{"name": "Cratère d'or", "short": "Cratère", "subtitle": "Des rivières d'or coulent sous une croûte brûlante.", "unlock_cost": 30000000, "hp_mult": 3.6, "reward_mult": 5.6, "armor": 0.35, "rare_chance": 0.11, "vein_chance": 0.05},
	],
	[
		{"name": "Orbite de Nova", "short": "Orbite", "subtitle": "À la lisière du vide, la lumière devient matière.", "unlock_cost": 0, "hp_mult": 1.0, "reward_mult": 1.0, "armor": 0.0, "rare_chance": 0.03, "vein_chance": 0.012},
		{"name": "Voile de nébuleuse", "short": "Nébuleuse", "subtitle": "Les poussières d'étoiles ralentissent ton bras.", "unlock_cost": 120000000, "hp_mult": 1.8, "reward_mult": 2.3, "armor": 0.20, "rare_chance": 0.07, "vein_chance": 0.028},
		{"name": "Horizon du vide", "short": "Horizon", "subtitle": "Ici, même la lumière a un poids.", "unlock_cost": 600000000, "hp_mult": 3.6, "reward_mult": 5.6, "armor": 0.35, "rare_chance": 0.11, "vein_chance": 0.05},
	],
	[
		{"name": "Lisière primordiale", "short": "Lisière", "subtitle": "Le monde d'origine montre ses premiers éclats.", "unlock_cost": 0, "hp_mult": 1.0, "reward_mult": 1.0, "armor": 0.0, "rare_chance": 0.03, "vein_chance": 0.012},
		{"name": "Veines du monde", "short": "Veines", "subtitle": "La roche-mère se défend avec une énergie oubliée.", "unlock_cost": 50000000000, "hp_mult": 1.8, "reward_mult": 2.3, "armor": 0.20, "rare_chance": 0.07, "vein_chance": 0.028},
		{"name": "Noyau de la Faille", "short": "Noyau", "subtitle": "Le dernier trésor : la mémoire de la création.", "unlock_cost": 1000000000000, "hp_mult": 3.6, "reward_mult": 5.6, "armor": 0.35, "rare_chance": 0.11, "vein_chance": 0.05},
	],
]

# Catalogue des minerais : 2 minerais courants et 1 minerai rare par profondeur.
const ORES := [
	{"id": "aube_0_0", "name": "Cristal d'aube", "biome": 0, "depth": 0, "rare": false, "color": "#5FF3E0", "desc": "Le premier cristal éveillé par le soleil."},
	{"id": "aube_0_1", "name": "Quartz solaire", "biome": 0, "depth": 0, "rare": false, "color": "#FFD36A", "desc": "Un quartz chaud qui chante sous le pic."},
	{"id": "aube_0_r", "name": "Silex lumineux", "biome": 0, "depth": 0, "rare": true, "color": "#FFE6A8", "desc": "Rare : il ne s'allume qu'au contact de l'air."},
	{"id": "aube_1_0", "name": "Quartz veiné", "biome": 0, "depth": 1, "rare": false, "color": "#6DB5FF", "desc": "Le quartz des galeries, durci par la pression."},
	{"id": "aube_1_1", "name": "Agate solaire", "biome": 0, "depth": 1, "rare": false, "color": "#FFB86B", "desc": "Des anneaux d'or dans une pierre opaque."},
	{"id": "aube_1_r", "name": "Opale d'aurore", "biome": 0, "depth": 1, "rare": true, "color": "#8AF0FF", "desc": "Rare : elle contient un lever de soleil miniature."},
	{"id": "aube_2_0", "name": "Cristal abyssal", "biome": 0, "depth": 2, "rare": false, "color": "#3B7CFF", "desc": "Un cristal froid, né loin de toute lumière."},
	{"id": "aube_2_1", "name": "Éclat de zénith", "biome": 0, "depth": 2, "rare": false, "color": "#FFF3C8", "desc": "Il brille comme un midi parfait."},
	{"id": "aube_2_r", "name": "Cœur de lumière", "biome": 0, "depth": 2, "rare": true, "color": "#FFD36A", "desc": "Rare : le trésor du Gouffre lumineux."},
	{"id": "jade_0_0", "name": "Jade vivante", "biome": 1, "depth": 0, "rare": false, "color": "#71F5B4", "desc": "Une pierre tiède qui pousse lentement."},
	{"id": "jade_0_1", "name": "Émeraude des bois", "biome": 1, "depth": 0, "rare": false, "color": "#3FE08D", "desc": "Sa couleur rappelle la canopée au printemps."},
	{"id": "jade_0_r", "name": "Cœur de mousse", "biome": 1, "depth": 0, "rare": true, "color": "#F4E27A", "desc": "Rare : une gemme souple comme un coussin."},
	{"id": "jade_1_0", "name": "Jade racinaire", "biome": 1, "depth": 1, "rare": false, "color": "#4FD99A", "desc": "Des racines de pierre enlacent chaque filon."},
	{"id": "jade_1_1", "name": "Malachite vive", "biome": 1, "depth": 1, "rare": false, "color": "#9BF5C9", "desc": "Ses spirales vertes semblent tourner."},
	{"id": "jade_1_r", "name": "Sève d'émeraude", "biome": 1, "depth": 1, "rare": true, "color": "#2FE07A", "desc": "Rare : une goutte de sève devenue cristal."},
	{"id": "jade_2_0", "name": "Jade primordiale", "biome": 1, "depth": 2, "rare": false, "color": "#2CB878", "desc": "La plus ancienne des pierres vertes."},
	{"id": "jade_2_1", "name": "Émeraude colossale", "biome": 1, "depth": 2, "rare": false, "color": "#B6FFD8", "desc": "Un bloc d'émeraude à peine croyable."},
	{"id": "jade_2_r", "name": "Larme de sylve", "biome": 1, "depth": 2, "rare": true, "color": "#F4E27A", "desc": "Rare : la canopée pleure une gemme par siècle."},
	{"id": "saphir_0_0", "name": "Saphir des profondeurs", "biome": 2, "depth": 0, "rare": false, "color": "#6DB5FF", "desc": "Un bleu profond qui avale la lumière."},
	{"id": "saphir_0_1", "name": "Cristal de marée", "biome": 2, "depth": 0, "rare": false, "color": "#8AF0FF", "desc": "Il pulse au rythme de l'océan céleste."},
	{"id": "saphir_0_r", "name": "Écume bleue", "biome": 2, "depth": 0, "rare": true, "color": "#C8F4FF", "desc": "Rare : de l'écume solidifiée en joyau."},
	{"id": "saphir_1_0", "name": "Saphir noué", "biome": 2, "depth": 1, "rare": false, "color": "#3B7CFF", "desc": "Deux cristaux enlacés dans une gangue dure."},
	{"id": "saphir_1_1", "name": "Aigue-marine sombre", "biome": 2, "depth": 1, "rare": false, "color": "#4A9BD9", "desc": "La couleur de la mer à minuit."},
	{"id": "saphir_1_r", "name": "Perle des abysses", "biome": 2, "depth": 1, "rare": true, "color": "#E8F6FF", "desc": "Rare : une perle froide qui ne ternit jamais."},
	{"id": "saphir_2_0", "name": "Saphir étoilé", "biome": 2, "depth": 2, "rare": false, "color": "#2B5BFF", "desc": "Une étoile à six branches dort en son centre."},
	{"id": "saphir_2_1", "name": "Cristal hadal", "biome": 2, "depth": 2, "rare": false, "color": "#1A3FA8", "desc": "Formé là où la lumière n'existe plus."},
	{"id": "saphir_2_r", "name": "Cœur de l'océan", "biome": 2, "depth": 2, "rare": true, "color": "#C8F4FF", "desc": "Rare : le battement même de la marée céleste."},
	{"id": "ambre_0_0", "name": "Ambre ardent", "biome": 3, "depth": 0, "rare": false, "color": "#FFB05C", "desc": "Une résine dorée qui garde la chaleur."},
	{"id": "ambre_0_1", "name": "Rubis de forge", "biome": 3, "depth": 0, "rare": false, "color": "#FF7D8A", "desc": "Il rougit au contact du métal."},
	{"id": "ambre_0_r", "name": "Obsidienne solaire", "biome": 3, "depth": 0, "rare": true, "color": "#D9A0FF", "desc": "Rare : verre volcanique veiné d'or."},
	{"id": "ambre_1_0", "name": "Ambre coulant", "biome": 3, "depth": 1, "rare": false, "color": "#FF9E3D", "desc": "Il semble encore liquide sous la pierre."},
	{"id": "ambre_1_1", "name": "Grenat de lave", "biome": 3, "depth": 1, "rare": false, "color": "#FF5C6C", "desc": "Un grenat né dans une poche de magma."},
	{"id": "ambre_1_r", "name": "Cœur de fournaise", "biome": 3, "depth": 1, "rare": true, "color": "#FFD36A", "desc": "Rare : il bat comme un soufflet de forge."},
	{"id": "ambre_2_0", "name": "Ambre stellaire", "biome": 3, "depth": 2, "rare": false, "color": "#FFCB80", "desc": "Des poussières d'étoiles piégées dans l'ambre."},
	{"id": "ambre_2_1", "name": "Rubis incandescent", "biome": 3, "depth": 2, "rare": false, "color": "#FF4D6A", "desc": "Impossible à tenir à mains nues."},
	{"id": "ambre_2_r", "name": "Larme de magma", "biome": 3, "depth": 2, "rare": true, "color": "#FFE6A8", "desc": "Rare : une goutte du cratère d'or."},
	{"id": "nova_0_0", "name": "Noyau de nova", "biome": 4, "depth": 0, "rare": false, "color": "#C5B4FF", "desc": "Un fragment d'étoile encore chaud."},
	{"id": "nova_0_1", "name": "Cristal céleste", "biome": 4, "depth": 0, "rare": false, "color": "#FFE6A8", "desc": "Il reflète des cieux que personne n'a vus."},
	{"id": "nova_0_r", "name": "Prisme d'étoile", "biome": 4, "depth": 0, "rare": true, "color": "#E8DCFF", "desc": "Rare : il décompose la lumière en sept couleurs."},
	{"id": "nova_1_0", "name": "Noyau pulsar", "biome": 4, "depth": 1, "rare": false, "color": "#9D6BFF", "desc": "Il émet un battement régulier."},
	{"id": "nova_1_1", "name": "Cristal de comète", "biome": 4, "depth": 1, "rare": false, "color": "#8AF0FF", "desc": "Une traînée de glace cosmique."},
	{"id": "nova_1_r", "name": "Éclat de supernova", "biome": 4, "depth": 1, "rare": true, "color": "#FFD36A", "desc": "Rare : le dernier souffle d'une étoile."},
	{"id": "nova_2_0", "name": "Noyau absolu", "biome": 4, "depth": 2, "rare": false, "color": "#7A4DFF", "desc": "Une densité qui plie l'espace autour d'elle."},
	{"id": "nova_2_1", "name": "Cristal du néant", "biome": 4, "depth": 2, "rare": false, "color": "#B8A4FF", "desc": "Il paraît vide, et pourtant il pèse."},
	{"id": "nova_2_r", "name": "Perle de singularité", "biome": 4, "depth": 2, "rare": true, "color": "#FFF3C8", "desc": "Rare : un point de lumière parfait."},
	{"id": "faille_0_0", "name": "Éclat brut", "biome": 5, "depth": 0, "rare": false, "color": "#FFB86B", "desc": "La roche avant que le monde ne lui donne un nom."},
	{"id": "faille_0_1", "name": "Roche tellurique", "biome": 5, "depth": 0, "rare": false, "color": "#D98A5A", "desc": "Elle vibre au rythme du sol."},
	{"id": "faille_0_r", "name": "Géode primordiale", "biome": 5, "depth": 0, "rare": true, "color": "#FFE6A8", "desc": "Rare : une géode née avant les montagnes."},
	{"id": "faille_1_0", "name": "Minerai d'origine", "biome": 5, "depth": 1, "rare": false, "color": "#FF7A3D", "desc": "Tous les métaux semblent en descendre."},
	{"id": "faille_1_1", "name": "Cristal tectonique", "biome": 5, "depth": 1, "rare": false, "color": "#FF9E7A", "desc": "Il porte les cicatrices des continents."},
	{"id": "faille_1_r", "name": "Cœur tellurique", "biome": 5, "depth": 1, "rare": true, "color": "#FFD36A", "desc": "Rare : le pouls de la planète."},
	{"id": "faille_2_0", "name": "Fragment d'éternité", "biome": 5, "depth": 2, "rare": false, "color": "#FFF3C8", "desc": "Un morceau de temps figé."},
	{"id": "faille_2_1", "name": "Cristal génésique", "biome": 5, "depth": 2, "rare": false, "color": "#FFE6A8", "desc": "Il contient l'étincelle de toute création."},
	{"id": "faille_2_r", "name": "Astre originel", "biome": 5, "depth": 2, "rare": true, "color": "#FFFFFF", "desc": "Rare : la première lumière, revenue."},
]

# ---------------------------------------------------------------------------
# Empire minier : installations, énergie, technologies
# ---------------------------------------------------------------------------

const MACHINES := [
	{"id": "drill", "name": "Foreuse sismique", "icon": "drill", "color": "#FF9E7A", "base_cost": 600, "growth": 1.28, "power": 1.5,
		"desc": "Frappe le filon automatiquement. Ses vibrations usent la résistance des blocs."},
	{"id": "extractor", "name": "Extracteur à pompe", "icon": "extractor", "color": "#5FF3E0", "base_cost": 1500, "growth": 1.34, "power": 1.0,
		"desc": "Produit des éclats en continu, sans dépendre des PV des filons."},
	{"id": "conveyor", "name": "Convoyeur orbital", "icon": "conveyor", "color": "#FFD36A", "base_cost": 2800, "growth": 1.4, "power": 0.5,
		"desc": "+6 % d'éclats par filon brisé et +5 % de rendement de l'Extracteur par niveau."},
	{"id": "refinery", "name": "Raffinerie de noyaux", "icon": "refinery", "color": "#C5B4FF", "base_cost": 5000, "growth": 1.46, "power": 2.0,
		"desc": "Produit des Noyaux en continu, même hors-ligne."},
	{"id": "drone", "name": "Essaim de drones", "icon": "drone", "color": "#6DB5FF", "base_cost": 2000, "growth": 1.36, "power": 1.0,
		"desc": "Produit du Savoir en continu et repère les minerais rares."},
	{"id": "reactor", "name": "Centrale énergétique", "icon": "reactor", "color": "#FFB86B", "base_cost": 1400, "growth": 1.42, "power": 0.0,
		"desc": "Fournit 5 énergie par niveau. Sans énergie suffisante, les machines tournent au ralenti (minimum 35 %)."},
]

const POWER_BASE := 5.0
const POWER_BASE_PER_LEVEL := 5.0
const POWER_MIN_EFFICIENCY := 0.35

# Multiplie le coût en Savoir de toutes les technologies (progression long terme).
const TECH_COST_SCALE := 20
const TECH_CORE_SCALE := 4

const TECH_BRANCHES := [
	{"id": "destruction", "name": "Destruction", "icon": "pickaxe", "color": "#FF9E7A"},
	{"id": "extraction", "name": "Extraction", "icon": "shard", "color": "#5FF3E0"},
	{"id": "automation", "name": "Automatisation", "icon": "sentinel", "color": "#A78BFA"},
	{"id": "energy", "name": "Énergie", "icon": "bolt", "color": "#FFD36A"},
]

const TECHS := [
	# Destruction
	{"id": "frappe", "branch": "destruction", "name": "Frappe affûtée", "icon": "pickaxe", "max_level": 5, "cost_base": 8, "growth": 1.6, "cores": 0,
		"desc": "+15 % de dégâts du pic par niveau."},
	{"id": "precision", "branch": "destruction", "name": "Point de rupture", "icon": "star", "max_level": 5, "cost_base": 14, "growth": 1.65, "cores": 0, "requires": ["frappe:1"],
		"desc": "+3 % de chance critique par niveau."},
	{"id": "cadence", "branch": "destruction", "name": "Rythme tellurique", "icon": "echo", "max_level": 5, "cost_base": 18, "growth": 1.65, "cores": 0, "requires": ["frappe:2"],
		"desc": "+10 % d'effet du combo et +0,02 s de fenêtre par niveau."},
	{"id": "fureur", "branch": "destruction", "name": "Fureur solaire", "icon": "flame", "max_level": 5, "cost_base": 30, "growth": 1.7, "cores": 1, "requires": ["precision:1"],
		"desc": "+20 % de dégâts du pic pendant la Ruée par niveau."},
	{"id": "execution", "branch": "destruction", "name": "Exécution parfaite", "icon": "comete", "max_level": 3, "cost_base": 60, "growth": 1.8, "cores": 3, "requires": ["fureur:2"], "prestige_req": 1,
		"desc": "+0,35 au multiplicateur critique par niveau."},
	# Extraction
	{"id": "triage", "branch": "extraction", "name": "Tri du minerai", "icon": "shard", "max_level": 5, "cost_base": 8, "growth": 1.6, "cores": 0,
		"desc": "+10 % d'éclats par niveau."},
	{"id": "prospection", "branch": "extraction", "name": "Prospection fine", "icon": "boussole", "max_level": 5, "cost_base": 16, "growth": 1.65, "cores": 0, "requires": ["triage:1"],
		"desc": "+2 % de chance de minerai rare et +0,4 % de chance de grande veine par niveau."},
	{"id": "veines", "branch": "extraction", "name": "Chercheuse de veines", "icon": "gem", "max_level": 5, "cost_base": 24, "growth": 1.7, "cores": 0, "requires": ["prospection:1"],
		"desc": "+12 % d'éclats des filons dorés, minerais rares et grandes veines par niveau. +10 % d'effet des événements par niveau."},
	{"id": "profondeur", "branch": "extraction", "name": "Cartographie des abysses", "icon": "depth", "max_level": 5, "cost_base": 34, "growth": 1.7, "cores": 0, "requires": ["triage:2"],
		"desc": "+10 % d'éclats dans les profondeurs (niveau 1 et plus) et -8 % sur le coût de déblocage des profondeurs par niveau."},
	{"id": "elan", "branch": "extraction", "name": "Élan du mineur", "icon": "bolt", "max_level": 5, "cost_base": 48, "growth": 1.75, "cores": 2, "requires": ["profondeur:2"],
		"desc": "+12 % d'éclats sur les coups et fractures du joueur par niveau. N'affecte pas les machines."},
	# Automatisation
	{"id": "moteurs", "branch": "automation", "name": "Moteurs renforcés", "icon": "drill", "max_level": 5, "cost_base": 10, "growth": 1.6, "cores": 0,
		"desc": "+15 % de dégâts de la Foreuse par niveau."},
	{"id": "lien", "branch": "automation", "name": "Lien de la Sentinelle", "icon": "sentinel", "max_level": 5, "cost_base": 16, "growth": 1.65, "cores": 0, "requires": ["moteurs:1"],
		"desc": "+15 % de dégâts et +5 % de cadence de la Sentinelle par niveau."},
	{"id": "pompes", "branch": "automation", "name": "Pompes haute pression", "icon": "extractor", "max_level": 5, "cost_base": 22, "growth": 1.65, "cores": 0, "requires": ["moteurs:1"],
		"desc": "+15 % de rendement de l'Extracteur par niveau."},
	{"id": "essaim", "branch": "automation", "name": "Essaim coordonné", "icon": "drone", "max_level": 5, "cost_base": 28, "growth": 1.7, "cores": 1, "requires": ["pompes:1"],
		"desc": "+15 % de Savoir des drones et +1 % de chance de minerai rare par niveau."},
	{"id": "autonomie", "branch": "automation", "name": "Autonomie complète", "icon": "moon", "max_level": 5, "cost_base": 52, "growth": 1.75, "cores": 2, "requires": ["essaim:2"], "prestige_req": 1,
		"desc": "+10 % de gains hors-ligne et +1 h de plafond hors-ligne par niveau."},
	# Énergie
	{"id": "reseau", "branch": "energy", "name": "Réseau maillé", "icon": "bolt", "max_level": 5, "cost_base": 10, "growth": 1.6, "cores": 0,
		"desc": "+10 % de capacité énergétique par niveau."},
	{"id": "optimisation", "branch": "energy", "name": "Optimisation des flux", "icon": "gear", "max_level": 5, "cost_base": 18, "growth": 1.65, "cores": 0, "requires": ["reseau:1"],
		"desc": "+10 % de rendement des machines alimentées par niveau."},
	{"id": "surcharge", "branch": "energy", "name": "Surcharge contrôlée", "icon": "flame", "max_level": 5, "cost_base": 28, "growth": 1.7, "cores": 1, "requires": ["optimisation:1"],
		"desc": "+15 % d'effet des événements miniers par niveau."},
	{"id": "recyclage", "branch": "energy", "name": "Recyclage thermique", "icon": "refinery", "max_level": 5, "cost_base": 36, "growth": 1.7, "cores": 1, "requires": ["optimisation:2"],
		"desc": "+20 % de production de Noyaux et -4 % de consommation d'énergie des machines par niveau (jusqu'à -30 %)."},
	{"id": "singularite", "branch": "energy", "name": "Singularité", "icon": "reactor", "max_level": 1, "cost_base": 120, "growth": 1.0, "cores": 8, "requires": ["recyclage:2", "surcharge:2"], "prestige_req": 1,
		"desc": "Fusion : +20 % aux dégâts du pic, aux machines, à l'énergie et +10 % d'éclats."},
]

const SEALS := [
	{"id": "voie_destruction", "name": "Voie de la Destruction", "icon": "pickaxe", "color": "#FF9E7A", "desc": "+25 % de dégâts du pic et +0,15 au multiplicateur critique par niveau.", "max_level": 3, "cost_base": 3, "cost_step": 3, "prestige_req": 1},
	{"id": "voie_extraction", "name": "Voie de l'Extraction", "icon": "gem", "color": "#5FF3E0", "desc": "+20 % d'éclats et +3 % de chance de minerai rare par niveau.", "max_level": 3, "cost_base": 3, "cost_step": 3, "prestige_req": 1},
	{"id": "voie_automatisation", "name": "Voie de l'Automatisation", "icon": "sentinel", "color": "#A78BFA", "desc": "+20 % de rendement des machines et +15 % de gains hors-ligne par niveau.", "max_level": 3, "cost_base": 3, "cost_step": 3, "prestige_req": 1},
	{"id": "memoire_empire", "name": "Mémoire de l'Empire", "icon": "book", "color": "#6DB5FF", "desc": "+20 % de Savoir et +20 % de Noyaux par niveau.", "max_level": 3, "cost_base": 4, "cost_step": 2, "prestige_req": 1},
	{"id": "cartographie", "name": "Cartes éternelles", "icon": "depth", "color": "#71F5B4", "desc": "Les profondeurs débloquées restent ouvertes après chaque Renaissance.", "max_level": 1, "cost_base": 15, "cost_step": 0, "prestige_req": 3},
	{"id": "eveil_faille", "name": "Éveil de la Faille", "icon": "core", "color": "#FFB86B", "desc": "Ouvre la Faille Primordiale, biome ultime, ses profondeurs et son gardien légendaire.", "max_level": 1, "cost_base": 30, "cost_step": 0, "prestige_req": 6},
]

# ---------------------------------------------------------------------------
# Événements miniers (temporaires, non bloquants)
# ---------------------------------------------------------------------------

const EVENTS := [
	{"id": "filon_riche", "name": "Veine dorée", "desc": "+75 % d'éclats sur tous les coups et fractures.", "color": "#FFD36A", "biome": -1, "duration": 30.0, "shard_mult": 0.75},
	{"id": "surcharge_machines", "name": "Surcharge des machines", "desc": "+60 % de cadence automatique et +30 % de Savoir.", "color": "#A78BFA", "biome": -1, "duration": 35.0, "speed_mult": 0.60, "research_mult": 0.30},
	{"id": "faille_instable", "name": "Faille instable", "desc": "+50 % de Noyaux et +4 % de chance de minerai rare.", "color": "#FF7D8A", "biome": -1, "duration": 30.0, "core_mult": 0.50, "rare_add": 0.04},
	{"id": "aube_percante", "name": "Aube perçante", "desc": "+15 % de chance critique et +40 % d'éclats.", "color": "#5FF3E0", "biome": 0, "duration": 28.0, "crit_add": 0.15, "shard_mult": 0.40},
	{"id": "jade_seve", "name": "Sève de jade", "desc": "+5 % de chance de minerai rare et +50 % de Savoir.", "color": "#71F5B4", "biome": 1, "duration": 30.0, "rare_add": 0.05, "research_mult": 0.50},
	{"id": "saphir_maree", "name": "Marée saphir", "desc": "+65 % d'éclats et +10 % de chance critique.", "color": "#6DB5FF", "biome": 2, "duration": 30.0, "shard_mult": 0.65, "crit_add": 0.10},
	{"id": "ambre_souffle", "name": "Souffle de forge", "desc": "+50 % d'effet du combo et +65 % d'éclats.", "color": "#FFB05C", "biome": 3, "duration": 28.0, "combo_mult": 0.50, "shard_mult": 0.65},
	{"id": "nova_pluie", "name": "Pluie d'étoiles", "desc": "+1 Noyau par filon brisé et +40 % d'éclats.", "color": "#C5B4FF", "biome": 4, "duration": 25.0, "core_per_break": 1.0, "shard_mult": 0.40},
	{"id": "faille_echo", "name": "Écho primordial", "desc": "+100 % d'éclats et +50 % de Noyaux.", "color": "#FFE6A8", "biome": 5, "duration": 30.0, "shard_mult": 1.0, "core_mult": 0.50},
]

const BOSS_MECHANICS := {
	"voile": {"name": "Voile d'aurore", "desc": "Phase 2 : les machines infligent -50 % de dégâts."},
	"regeneration": {"name": "Sève régénérante", "desc": "Phase 2 : se régénère si tu arrêtes de frapper 2 s."},
	"maree": {"name": "Marée changeante", "desc": "Phase 2 : coups du joueur -35 %. Phase 3 : machines -50 %."},
	"forge": {"name": "Armure de forge", "desc": "Chaque phase renforce la résistance aux machines ; les critiques percent l'armure."},
	"nova": {"name": "Cœur stellaire", "desc": "Fenêtres d'ouverture périodiques : +50 % de dégâts toutes les 10 s pendant 3,5 s."},
	"primordiale": {"name": "Écho primitif", "desc": "Phase 2 : coups du joueur -30 %. Phase 3 : machines -50 % et régénération."},
}

# ---------------------------------------------------------------------------
# Chroniques de l'empire : objectifs permanents court, moyen et long terme
# ---------------------------------------------------------------------------

const MILESTONES := [
	{"id": "m_first_depth", "name": "Premier pas sous terre", "desc": "Débloquer une profondeur 1.", "stat": "depths_unlocked", "target": 2, "reward": {"crystals": 2, "research": 10}, "icon": "depth", "color": "#5FF3E0"},
	{"id": "m_rare", "name": "Le filon rare", "desc": "Briser 3 minerais rares.", "stat": "rare_blocks", "target": 3, "reward": {"crystals": 2, "cores": 1}, "icon": "gem", "color": "#FFB86B"},
	{"id": "m_machines", "name": "Usine vivante", "desc": "Construire 8 installations dans l'empire.", "stat": "machines_bought", "target": 8, "reward": {"cores": 2, "stardust": 1}, "icon": "factory", "color": "#C5B4FF"},
	{"id": "m_techs", "name": "Ère de la connaissance", "desc": "Étudier 8 technologies.", "stat": "techs_bought", "target": 8, "reward": {"cores": 2, "stardust": 1}, "icon": "tech", "color": "#5FF3E0"},
	{"id": "m_cycles", "name": "Boucle maîtrisée", "desc": "Effectuer 2 Renaissances.", "stat": "prestiges", "target": 2, "reward": {"crystals": 4, "cores": 2}, "icon": "sun", "color": "#FFD36A"},
	{"id": "m_depths", "name": "Maître des profondeurs", "desc": "Débloquer 6 profondeurs au total.", "stat": "depths_unlocked", "target": 6, "reward": {"stardust": 2, "cores": 3}, "icon": "map", "color": "#6DB5FF"},
	{"id": "m_collections", "name": "Codex vivant", "desc": "Compléter 4 collections de profondeur.", "stat": "collections_done", "target": 4, "reward": {"crystals": 4, "stardust": 2}, "icon": "book", "color": "#71F5B4"},
	{"id": "m_legend", "name": "Chasseuse de légendes", "desc": "Vaincre 2 gardiens légendaires.", "stat": "legendary_bosses", "target": 2, "reward": {"stardust": 2, "cores": 4}, "icon": "crown", "color": "#FFD36A"},
	{"id": "m_seals", "name": "Sceaux éternels", "desc": "Graver 3 sceaux de l'empire.", "stat": "seals_owned", "target": 3, "reward": {"stardust": 2, "cores": 3}, "icon": "seal", "color": "#FFE6A8"},
	{"id": "m_faille", "name": "Au-delà du monde", "desc": "Débloquer la Faille Primordiale.", "stat": "faille_unlocked", "target": 1, "reward": {"stardust": 5, "cores": 5}, "icon": "core", "color": "#FFB86B"},
	{"id": "m_empire", "name": "Empereur mineur", "desc": "Atteindre 30 niveaux de technologies.", "stat": "techs_bought", "target": 30, "reward": {"stardust": 6, "crystals": 8}, "icon": "trophy", "color": "#FFE6A8"},
]

# ---------------------------------------------------------------------------
# V3 — Doctrines, atelier de raffinage, modes de machines, biomes, expéditions
# ---------------------------------------------------------------------------

const DOCTRINES := [
	{"id": "destructeur", "name": "Doctrine du Destructeur", "short": "Destructeur", "icon": "pickaxe", "color": "#FF9E7A",
		"desc": "Pic, critiques, combo et gardiens.", "bonus": "+25 % dégâts du pic, +5 % critique", "malus": "Machines -15 %",
		"damage_mult": 1.25, "crit_add": 0.05, "machine_mult": 0.85},
	{"id": "industriel", "name": "Doctrine de l'Industriel", "short": "Industriel", "icon": "drill", "color": "#A78BFA",
		"desc": "Machines, énergie, automatisation et hors-ligne.", "bonus": "Machines +25 %, énergie +15 %, hors-ligne +15 %", "malus": "Dégâts du pic -15 %",
		"machine_mult": 1.25, "power_cap_mult": 1.15, "offline_mult": 1.15, "damage_mult": 0.85},
	{"id": "prospecteur", "name": "Doctrine du Prospecteur", "short": "Prospecteur", "icon": "boussole", "color": "#71F5B4",
		"desc": "Minerais rares, découvertes, Codex et expéditions.", "bonus": "Rare +5 %, veines +1,5 %, cristaux et expéditions +20 %", "malus": "Éclats -8 %",
		"rare_add": 0.05, "vein_add": 0.015, "crystal_mult": 1.20, "expedition_mult": 1.20, "shard_mult": 0.92},
	{"id": "alchimiste", "name": "Doctrine de l'Alchimiste", "short": "Alchimiste", "icon": "refinery", "color": "#FFD36A",
		"desc": "Transformation, raffinage et optimisation économique.", "bonus": "Rendement de raffinage +35 %, coûts -15 %, éclats +5 %", "malus": "Dégâts du pic -10 %",
		"refine_yield": 1.35, "refine_cost_mult": 0.85, "shard_mult": 1.05, "damage_mult": 0.90},
]

const ORE_CATEGORIES := [
	{"id": "commun", "name": "Cristaux communs", "color": "#5FF3E0"},
	{"id": "rare", "name": "Minerais rares", "color": "#FFD36A"},
	{"id": "energetique", "name": "Minéraux énergétiques", "color": "#6DB5FF"},
	{"id": "industriel", "name": "Minerais industriels", "color": "#FFB05C"},
	{"id": "primordial", "name": "Ressources primordiales", "color": "#FF7D8A"},
	{"id": "exceptionnel", "name": "Matériaux exceptionnels", "color": "#FFE6A8"},
]

const REFINERY_RECIPES := [
	{"id": "eclats", "name": "Fonte d'éclats", "icon": "shard", "color": "#FFD36A", "out": "shards", "unlock": "start",
		"desc": "Fond des cristaux communs en éclats immédiats.", "cost": {"commun": 12}},
	{"id": "savoir", "name": "Concentration de savoir", "icon": "book", "color": "#5FF3E0", "out": "research", "unlock": "rare",
		"desc": "Distille un minerai rare avec des cristaux communs pour produire du Savoir.", "cost": {"commun": 8, "rare": 1}},
	{"id": "cristal", "name": "Cristallisation", "icon": "crystal", "color": "#C5B4FF", "out": "crystal", "unlock": "energetique",
		"desc": "Condense des minéraux énergétiques en un cristal d'affinage.", "cost": {"commun": 18, "energetique": 3}},
	{"id": "module", "name": "Module d'optimisation", "icon": "gear", "color": "#FF9E7A", "out": "module", "unlock": "machines",
		"desc": "Assemble un module à installer sur une machine (+15 % rendement, -10 % énergie).", "cost": {"commun": 16, "energetique": 4, "rare": 2}},
	{"id": "primordiale", "name": "Distillation primordiale", "icon": "star", "color": "#FFE6A8", "out": "stardust", "unlock": "faille",
		"desc": "Transforme les matériaux de la Faille en poussière stellaire.", "cost": {"rare": 6, "primordial": 4, "exceptionnel": 1}},
]

const MACHINE_MODULES := [
	{"id": "optimisation", "name": "Module d'optimisation", "icon": "gear", "color": "#5FF3E0",
		"desc": "+15 % de rendement de la machine et -10 % de consommation d'énergie.", "output_mult": 1.15, "power_mult": 0.90},
]

const MACHINE_MODES := {
	"drill": [
		{"id": "perforation", "name": "Perforation", "desc": "+25 % contre les blocs ordinaires, -25 % contre les gardiens.", "damage_mult": 1.25, "boss_mult": 0.75},
		{"id": "brise_armure", "name": "Brise-armure", "desc": "Ignore la moitié de l'armure des blocs en frappe automatique.", "armor_ignore": 0.5},
		{"id": "surcharge", "name": "Surcharge", "desc": "+35 % de dégâts, mais +30 % de consommation d'énergie.", "damage_mult": 1.35, "power_mult": 1.30},
	],
	"extractor": [
		{"id": "rendement", "name": "Rendement", "desc": "+20 % de production d'éclats.", "pps_mult": 1.20},
		{"id": "prospection", "name": "Prospection", "desc": "-10 % de production, +2 % de chance de minerai rare.", "pps_mult": 0.90, "rare_add": 0.02},
		{"id": "profondeur", "name": "Profondeur", "desc": "+40 % en profondeur, -15 % en surface.", "pps_depth": 1.40, "pps_surface": 0.85},
	],
	"conveyor": [
		{"id": "rapide", "name": "Transport rapide", "desc": "+50 % aux bonus d'éclats par fracture du convoyeur.", "break_bonus_mult": 1.50},
		{"id": "tri", "name": "Tri", "desc": "+25 % de minerais récoltés sur les fractures.", "ore_mult": 1.25},
		{"id": "optimisation", "name": "Optimisation", "desc": "+10 % de rendement de l'Extracteur.", "extractor_mult": 1.10},
	],
	"refinery": [
		{"id": "noyaux", "name": "Noyaux", "desc": "+25 % de Noyaux, +15 % de consommation d'énergie.", "cps_mult": 1.25, "power_mult": 1.15},
		{"id": "rendement", "name": "Rendement", "desc": "+5 % de Noyaux, -25 % de consommation d'énergie.", "cps_mult": 1.05, "power_mult": 0.75},
		{"id": "specialise", "name": "Spécialisé", "desc": "+15 % de Noyaux et +10 % de rendement des recettes de l'atelier.", "cps_mult": 1.15, "refine_yield": 1.10},
	],
	"drone": [
		{"id": "recherche", "name": "Recherche", "desc": "+25 % de Savoir, +10 % de consommation d'énergie.", "rps_mult": 1.25, "power_mult": 1.10},
		{"id": "prospection", "name": "Prospection", "desc": "-10 % de Savoir, +2 % de chance de minerai rare.", "rps_mult": 0.90, "rare_add": 0.02},
		{"id": "exploration", "name": "Exploration", "desc": "+15 % aux récompenses d'expédition.", "expedition_mult": 0.15},
	],
	"reactor": [
		{"id": "capacite", "name": "Capacité", "desc": "+15 % de capacité énergétique.", "capacity_mult": 1.15},
		{"id": "rendement", "name": "Rendement", "desc": "-12 % de consommation d'énergie globale.", "global_demand_mult": 0.88},
		{"id": "surcharge", "name": "Surcharge", "desc": "+25 % de capacité, +8 % de consommation globale.", "capacity_mult": 1.25, "global_demand_mult": 1.08},
	],
}

const BIOME_PASSIVES := [
	{"id": "aube", "name": "Résonance solaire", "desc": "Minerais +15 %. En profondeur : +3 % de critique et +10 % de dégâts critiques (instables)."},
	{"id": "jade", "name": "Sève de jade", "desc": "Minerais +25 % et Savoir des fractures +15 % (+5 % par profondeur)."},
	{"id": "saphir", "name": "Marée céleste", "desc": "Le rendement des machines oscille de ±8 % (+2 % par profondeur) au rythme de la marée."},
	{"id": "ambre", "name": "Chaleur de forge", "desc": "Machines +12 % (+4 % par profondeur), mais consommation d'énergie +8 %."},
	{"id": "nova", "name": "Vulnérabilité stellaire", "desc": "Fenêtres de 3,5 s toutes les 10 s : dégâts du pic +15 % (+5 % par profondeur)."},
	{"id": "faille", "name": "Évolution primordiale", "desc": "Chaque frappe sur un filon augmente les dégâts de +4 % (max +20 %). Minerais +30 %."},
]

const EXPEDITION_DIFFICULTIES := [
	{"id": "exploration", "name": "Exploration", "desc": "Découverte de la Faille, cinq salles, risque faible.", "rooms": 5, "hp_mult": 1.0, "reward_mult": 1.0, "unlock_wins": 0, "cores": 2, "research": 20, "crystals": 1, "stardust": 0, "module_kits": 0},
	{"id": "descente", "name": "Descente profonde", "desc": "Six salles, gardiens plus résistants, butin renforcé.", "rooms": 6, "hp_mult": 1.4, "reward_mult": 1.5, "unlock_wins": 1, "cores": 3, "research": 35, "crystals": 2, "stardust": 0, "module_kits": 0},
	{"id": "instabilite", "name": "Instabilité", "desc": "Sept salles, deux choix de bonus, matériaux primordiaux.", "rooms": 7, "hp_mult": 1.9, "reward_mult": 2.2, "unlock_wins": 3, "cores": 5, "research": 55, "crystals": 3, "stardust": 1, "module_kits": 1},
	{"id": "cataclysme", "name": "Cataclysme", "desc": "Huit salles, deux choix de bonus, gardiens enchaînés.", "rooms": 8, "hp_mult": 2.6, "reward_mult": 3.2, "unlock_wins": 6, "cores": 8, "research": 90, "crystals": 4, "stardust": 2, "module_kits": 1},
	{"id": "origine", "name": "Origine", "desc": "Dix salles, l'épreuve ultime de la Faille.", "rooms": 10, "hp_mult": 3.6, "reward_mult": 4.8, "unlock_wins": 10, "cores": 12, "research": 140, "crystals": 6, "stardust": 3, "module_kits": 2},
]

const EXPEDITION_ROOMS := {
	5: ["extraction", "event", "guardian", "reward", "boss"],
	6: ["extraction", "event", "guardian", "reward", "extraction", "boss"],
	7: ["extraction", "event", "guardian", "reward", "extraction", "guardian", "boss"],
	8: ["extraction", "event", "guardian", "reward", "extraction", "guardian", "reward", "boss"],
	10: ["extraction", "event", "guardian", "reward", "extraction", "event", "guardian", "reward", "guardian", "boss"],
}

const EXPEDITION_BUFFS := [
	{"id": "pic", "name": "Pic surpuissant", "desc": "+60 % de dégâts du pic pendant l'expédition.", "icon": "pickaxe", "color": "#FF9E7A"},
	{"id": "crit", "name": "Faille critique", "desc": "+15 % de chance critique et +0,5 au multiplicateur critique.", "icon": "star", "color": "#FFD36A"},
	{"id": "gardien", "name": "Brise-gardien", "desc": "+35 % de dégâts contre les gardiens et le boss.", "icon": "crown", "color": "#C5B4FF"},
	{"id": "butin", "name": "Sac sans fond", "desc": "+30 % aux récompenses de l'expédition.", "icon": "gem", "color": "#71F5B4"},
	{"id": "soin", "name": "Armure de sable", "desc": "-15 % de PV des gardiens et du boss.", "icon": "seal", "color": "#6DB5FF"},
	{"id": "elan", "name": "Élan de la Faille", "desc": "+15 % de dégâts par exemplaire, cumulable.", "icon": "bolt", "color": "#FFE6A8"},
]

const EXPEDITION_ROOM_NAMES := {
	"extraction": ["Galerie effondrée", "Veine vive", "Chambre de forage", "Couloir de lave"],
	"event": ["Souffle instable", "Écho de la Faille", "Courant primordial", "Salle scellée"],
	"guardian": ["Antre du gardien", "Sentinelle de pierre", "Gardien mineur"],
	"reward": ["Trésor de salle", "Autel des bonus"],
	"boss": ["Cœur de l'expédition", "Trône du colosse"],
}

const ETERNAL_SPECS := [
	{"id": "origine", "name": "Origine", "icon": "sun", "color": "#FFD36A", "max_level": 3, "cost_cores": 20, "cost_research": 200, "growth": 1.8,
		"desc": "+6 % d'éclats par niveau."},
	{"id": "destruction", "name": "Destruction", "icon": "pickaxe", "color": "#FF9E7A", "max_level": 3, "cost_cores": 20, "cost_research": 200, "growth": 1.8,
		"desc": "+8 % de dégâts du pic, +0,01 de chance critique et +0,10 au multiplicateur critique par niveau."},
	{"id": "industrie", "name": "Industrie", "icon": "drill", "color": "#A78BFA", "max_level": 3, "cost_cores": 20, "cost_research": 200, "growth": 1.8,
		"desc": "+8 % de rendement des machines, +5 % de capacité énergétique et +6 % de gain hors-ligne par niveau."},
	{"id": "exploration", "name": "Exploration", "icon": "boussole", "color": "#71F5B4", "max_level": 3, "cost_cores": 20, "cost_research": 200, "growth": 1.8,
		"desc": "+1,5 pt de chance rare, +0,3 pt de chance de grande veine, +6 % de cristaux et +8 % de récompenses d'expédition par niveau."},
]
const ETERNAL_RESPEC_CORES := 25

# Contrats d'exploitation : objectifs renouvelables par paliers, un contrat principal à la fois.
const CONTRACT_MAX_TIERS := 8
const CONTRACT_TARGET_GROWTH := 1.80
const CONTRACT_REWARD_GROWTH := 1.30
const CONTRACT_ORE_GROWTH := 1.20
const CONTRACT_STARDUST_GROWTH := 1.15
const CONTRACT_MODULE_KIT_MAX_PER_TIER := 1
const CONTRACTS := [
	{"id": "veines", "name": "Moisson de veines", "desc": "Briser %s grandes veines.", "icon": "gem", "color": "#FFB86B",
		"metric": "veins", "target": 4, "growth": 1.8, "unlock": "machines",
		"reward": {"crystals": 3, "research": 30, "ores": {"rare": 1}}, "module_every": 4},
	{"id": "gardien", "name": "Chasse aux gardiens", "desc": "Vaincre %s gardiens.", "icon": "crown", "color": "#C5B4FF",
		"metric": "bosses", "target": 1, "growth": 1.85, "unlock": "machines",
		"reward": {"cores": 2, "research": 60, "crystals": 2}, "module_every": 3},
	{"id": "atelier", "name": "Fonderie de l'atelier", "desc": "Réaliser %s raffinages à l'atelier.", "icon": "refinery", "color": "#5FF3E0",
		"metric": "refines", "target": 2, "growth": 1.8, "unlock": "machines",
		"reward": {"crystals": 3, "research": 40, "ores": {"rare": 1}}, "module_every": 4},
	{"id": "profondeur", "name": "Grands fonds", "desc": "Briser %s filons en profondeur (Prof. 1 ou plus).", "icon": "depth", "color": "#6DB5FF",
		"metric": "depth_breaks", "target": 25, "growth": 1.8, "unlock": "machines",
		"reward": {"crystals": 2, "research": 40, "ores": {"rare": 1}}, "module_every": 4},
	{"id": "tri", "name": "Tri sélectif", "desc": "Briser %s filons précieux avec le Convoyeur en mode Tri.", "icon": "conveyor", "color": "#FFD36A",
		"metric": "tri_breaks", "target": 5, "growth": 1.8, "unlock": "conveyor",
		"reward": {"crystals": 4, "cores": 1, "ores": {"rare": 1, "industriel": 2}}, "module_every": 4},
	{"id": "expedition", "name": "Expéditions exigeantes", "desc": "Terminer %s expéditions en difficulté Descente ou plus.", "icon": "boussole", "color": "#FF7D8A",
		"metric": "expeditions_hard", "target": 1, "growth": 1.85, "unlock": "expeditions",
		"reward": {"stardust": 1, "research": 80, "cores": 3}, "module_every": 3},
	{"id": "faille", "name": "Éclats de la Faille", "desc": "Briser %s filons dans la Faille Primordiale.", "icon": "core", "color": "#FFE6A8",
		"metric": "faille_breaks", "target": 30, "growth": 1.8, "unlock": "faille",
		"reward": {"stardust": 1, "research": 100, "ores": {"primordial": 2, "exceptionnel": 1}}, "module_every": 4},
]

const BLESSING_SHARDS := [150, 250, 400, 600, 850, 1200, 2000]
const BLESSING_CRYSTALS := [1, 1, 2, 2, 3, 3, 5]


static func biome(idx: int) -> Dictionary:
	return BIOMES[clampi(idx, 0, BIOMES.size() - 1)]


static func eternal_challenge(id: String) -> Dictionary:
	return find_def(ETERNAL_CHALLENGES, id)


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
		"empire": suffix = "aux machines et hors-ligne"
		_: suffix = "de bonus"
	return "+%d %% %s" % [pct, suffix]


static func constellation_cost(def: Dictionary, level: int) -> int:
	if def.is_empty() or level >= int(def.max_level):
		return -1
	return int(def.cost_base) + int(def.cost_step) * level


static func machine(id: String) -> Dictionary:
	return find_def(MACHINES, id)


static func doctrine(id: String) -> Dictionary:
	return find_def(DOCTRINES, id)


static func recipe(id: String) -> Dictionary:
	return find_def(REFINERY_RECIPES, id)


static func module_def(id: String) -> Dictionary:
	return find_def(MACHINE_MODULES, id)


static func machine_mode_def(machine_id: String, mode_id: String) -> Dictionary:
	var modes = MACHINE_MODES.get(machine_id, [])
	if modes is Array:
		for def in modes:
			if String(def.get("id", "")) == mode_id:
				return def
	return {}


static func eternal_spec(id: String) -> Dictionary:
	return find_def(ETERNAL_SPECS, id)


static func expedition_difficulty(idx: int) -> Dictionary:
	return EXPEDITION_DIFFICULTIES[clampi(idx, 0, EXPEDITION_DIFFICULTIES.size() - 1)]


static func expedition_buff(id: String) -> Dictionary:
	return find_def(EXPEDITION_BUFFS, id)


static func contract(id: String) -> Dictionary:
	return find_def(CONTRACTS, id)


static func ore_category(ore_def: Dictionary) -> String:
	var b := int(ore_def.get("biome", 0))
	if b == 5:
		return "exceptionnel" if bool(ore_def.get("rare", false)) else "primordial"
	if bool(ore_def.get("rare", false)):
		return "rare"
	if b in [2, 4]:
		return "energetique"
	if b == 3:
		return "industriel"
	return "commun"


static func tech(id: String) -> Dictionary:
	return find_def(TECHS, id)


static func seal(id: String) -> Dictionary:
	return find_def(SEALS, id)


static func event_def(id: String) -> Dictionary:
	return find_def(EVENTS, id)


static func milestone(id: String) -> Dictionary:
	return find_def(MILESTONES, id)


static func tech_branch(id: String) -> Dictionary:
	return find_def(TECH_BRANCHES, id)


static func ore(id: String) -> Dictionary:
	return find_def(ORES, id)


static func depth_def(biome_idx: int, depth_idx: int) -> Dictionary:
	var b := clampi(biome_idx, 0, DEPTHS.size() - 1)
	var list: Array = DEPTHS[b]
	return list[clampi(depth_idx, 0, list.size() - 1)]


static func depth_count(biome_idx: int) -> int:
	return (DEPTHS[clampi(biome_idx, 0, DEPTHS.size() - 1)] as Array).size()


static func biome_depth_count() -> int:
	return DEPTHS.size()


static var _depth_ores_cache: Dictionary = {}


static func ores_for_depth(biome_idx: int, depth_idx: int) -> Dictionary:
	## Retourne {"common": [id...], "rare": id} pour une profondeur.
	var key := "%d:%d" % [biome_idx, depth_idx]
	if _depth_ores_cache.has(key):
		return _depth_ores_cache[key]
	var common: Array = []
	var rare := ""
	for def in ORES:
		if int(def.biome) == biome_idx and int(def.depth) == depth_idx:
			if bool(def.rare):
				rare = String(def.id)
			else:
				common.append(String(def.id))
	var out := {"common": common, "rare": rare}
	_depth_ores_cache[key] = out
	return out


static func all_ore_ids() -> Array:
	var out: Array = []
	for def in ORES:
		out.append(String(def.id))
	return out
