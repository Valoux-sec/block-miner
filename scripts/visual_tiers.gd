class_name VisualTiers
extends RefCounted
## Paliers visuels : la progression des améliorations et des reliques change
## l'apparence du jeu par paliers, comme les sanctuaires changent le décor.

const MAX_TIER := 5
const LEVEL_THRESHOLDS := [0, 2, 5, 9, 14]
const GLOBAL_THRESHOLDS := [0, 6, 16, 30, 50]
const UPGRADE_IDS := ["pickaxe", "resonance", "sentinel", "fortune"]
const NAMES := {
	"pickaxe": ["Bois d'aube", "Acier du matin", "Orbe solaire", "Cristal d'azur", "Lame stellaire"],
	"resonance": ["Écho", "Onde", "Harmonie", "Résonance", "Symphonie"],
	"sentinel": ["Voile", "Éclaireuse", "Gardienne", "Archonte", "Étoile gardienne"],
	"fortune": ["Reflet", "Veine", "Fil d'or", "Couronne d'or", "Trésor céleste"],
	"aurore": ["Aurore naissante", "Voile d'opale", "Cœur prismatique", "Couronne solaire", "Éclat céleste"],
}
const COLORS := {
	"pickaxe": ["#DCE7F8", "#5FF3E0", "#FFD36A", "#6DB5FF", "#C5B4FF"],
	"resonance": ["#FFD36A", "#FFB86B", "#FF7D8A", "#C5B4FF", "#5FF3E0"],
	"sentinel": ["#A78BFA", "#B8A4FF", "#6DB5FF", "#5FF3E0", "#FFD36A"],
	"fortune": ["#FFB05C", "#FFD36A", "#FFE6A8", "#FF9E7A", "#FFF3C8"],
	"aurore": ["#5FF3E0", "#6DB5FF", "#C5B4FF", "#FFD36A", "#FFF3C8"],
}


static func _tier_from_thresholds(value: int, thresholds: Array) -> int:
	var tier := 1
	for i in thresholds.size():
		if value >= int(thresholds[i]):
			tier = i + 1
	return clampi(tier, 1, MAX_TIER)


static func tier_for_level(level: int) -> int:
	return _tier_from_thresholds(level, LEVEL_THRESHOLDS)


static func upgrade_tier(state: Dictionary, id: String) -> int:
	if not UPGRADE_IDS.has(id):
		return 1
	var ups: Dictionary = state.get("upgrades", {})
	return tier_for_level(int(ups.get(id, 0)))


static func total_upgrade_levels(state: Dictionary) -> int:
	var ups: Dictionary = state.get("upgrades", {})
	var total := 0
	for id in UPGRADE_IDS:
		total += maxi(0, int(ups.get(id, 0)))
	return total


static func global_tier(state: Dictionary) -> int:
	return _tier_from_thresholds(total_upgrade_levels(state), GLOBAL_THRESHOLDS)


static func _label(table: Dictionary, key: String, tier: int) -> String:
	var arr: Array = table.get(key, [])
	if arr.is_empty():
		return ""
	return String(arr[clampi(tier, 1, MAX_TIER) - 1])


static func _color(table: Dictionary, key: String, tier: int) -> Color:
	var arr: Array = table.get(key, [])
	if arr.is_empty():
		return Color.WHITE
	return Color(String(arr[clampi(tier, 1, MAX_TIER) - 1]))


static func upgrade_name(id: String, tier: int) -> String:
	return _label(NAMES, id, tier)


static func upgrade_color(id: String, tier: int) -> Color:
	return _color(COLORS, id, tier)


static func aurore_name(tier: int) -> String:
	return _label(NAMES, "aurore", tier)


static func aurore_color(tier: int) -> Color:
	return _color(COLORS, "aurore", tier)


static func global_summary(state: Dictionary) -> Dictionary:
	var total := total_upgrade_levels(state)
	var tier := _tier_from_thresholds(total, GLOBAL_THRESHOLDS)
	var start := int(GLOBAL_THRESHOLDS[tier - 1])
	var next_tier := -1
	if tier < MAX_TIER:
		next_tier = int(GLOBAL_THRESHOLDS[tier])
	var progress := 1.0
	if next_tier > start:
		progress = clampf(float(total - start) / float(next_tier - start), 0.0, 1.0)
	return {
		"tier": tier, "name": aurore_name(tier), "color": aurore_color(tier),
		"total": total, "start": start, "next_threshold": next_tier, "progress": progress,
	}


static func relic_total(state: Dictionary) -> int:
	var relics: Dictionary = state.get("relics", {})
	var total := 0
	for def in GameData.RELICS:
		total += maxi(0, int(relics.get(String(def.id), 0)))
	return total


static func relic_colors(state: Dictionary) -> Array:
	var out: Array = []
	var relics: Dictionary = state.get("relics", {})
	for def in GameData.RELICS:
		if int(relics.get(String(def.id), 0)) > 0:
			out.append(Color(String(def.color)))
	return out


static func tiers_for_state(state: Dictionary) -> Dictionary:
	var out := {}
	for id in UPGRADE_IDS:
		out[id] = upgrade_tier(state, id)
	out["aurore"] = global_tier(state)
	out["relic_total"] = relic_total(state)
	out["relic_colors"] = relic_colors(state)
	return out


static func fingerprint(state: Dictionary) -> int:
	## Empreinte numérique compacte des paliers visuels (évite les chaînes par trame).
	var key := 0
	var ups: Dictionary = state.get("upgrades", {})
	for id in UPGRADE_IDS:
		key = (key << 3) | upgrade_tier(state, id)
	key = (key << 3) | global_tier(state)
	var relics: Dictionary = state.get("relics", {})
	for def in GameData.RELICS:
		key = (key << 4) | clampi(int(relics.get(String(def.id), 0)), 0, 15)
	return key



