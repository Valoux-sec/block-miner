extends SceneTree
## Simulation d'équilibrage (outil de développement).
## godot --headless --path . --script res://scripts/tests/sim_balance.gd

const LogicScript = preload("res://scripts/game_logic.gd")


func _initialize() -> void:
	var logic = LogicScript.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261217
	var s: Dictionary = logic.new_state(0.0, "2026-12-17", "2026-12-16")
	var t := 1000.0
	var dt := 1.0 / 3.0
	var next_unlock := 1
	var unlock_time := {0: 0.0}
	var buy_counts := {"pickaxe": 0, "resonance": 0, "sentinel": 0, "fortune": 0}
	var prestige_time := -1.0
	var prestige_done := false
	var nova_time := -1.0
	var max_seconds := 4200.0
	var steps := int(max_seconds / dt)
	for step in steps:
		t += dt
		logic.tap(s, t, rng)
		# Première Renaissance dès qu'elle est disponible.
		if not prestige_done and logic.can_prestige(s):
			prestige_time = t - 1000.0
			logic.prestige(s)
			prestige_done = true
			next_unlock = 1
		# Dépense de la poussière stellaire dans les constellations.
		for cid in ["clarte", "puissance", "heritage", "maree", "etoile", "ruee"]:
			var ccost: int = logic.constellation_cost(s, cid)
			if ccost >= 0 and int(s.stardust) >= ccost:
				logic.buy_constellation(s, cid)
		# Déblocage des sanctuaires dès que possible.
		if next_unlock < 5:
			var cost: int = int(GameData.biome(next_unlock).unlock_cost)
			if int(s.shards) >= cost:
				logic.unlock_biome(s, next_unlock)
				if not unlock_time.has(next_unlock):
					unlock_time[next_unlock] = t - 1000.0
				if next_unlock == 4 and nova_time < 0.0:
					nova_time = t - 1000.0
				next_unlock += 1
		# Stratégie d'achat : équilibrée, une amélioration par pas si possible.
		for attempt in 3:
			var target := "pickaxe"
			var u_sent: int = logic.upgrade_level(s, "sentinel")
			var u_fort: int = logic.upgrade_level(s, "fortune")
			var u_res: int = logic.upgrade_level(s, "resonance")
			var u_pick: int = logic.upgrade_level(s, "pickaxe")
			# Après la Renaissance, on plafonne les améliorations pour économiser vers Nova.
			if prestige_done and u_pick >= 40 and u_sent >= 12 and u_fort >= 8 and u_res >= 8:
				break
			if u_sent < mini(8, 1 + u_pick / 4):
				target = "sentinel"
			elif u_fort < mini(10, u_pick / 5):
				target = "fortune"
			elif u_res < mini(10, u_pick / 5):
				target = "resonance"
			elif u_sent < 1 + u_pick / 4:
				target = "sentinel"
			var cost_u: int = logic.get_upgrade_cost(s, target)
			if int(s.shards) >= cost_u:
				logic.buy_upgrade(s, target)
				buy_counts[target] += 1
			else:
				break
		# Frappes automatiques.
		logic.tick_auto(s, t, rng, dt)
	var nova_after_prestige := -1.0
	if nova_time >= 0.0 and prestige_time >= 0.0:
		nova_after_prestige = nova_time - prestige_time
	var summary := {
		"sim_minutes": max_seconds / 60.0,
		"taps": int(s.stats.taps),
		"blocks": int(s.stats.blocks_broken),
		"bosses": int(s.stats.bosses_defeated),
		"shards_now": int(s.shards),
		"run_earned": int(s.run_shards_earned),
		"relics": logic.relics_owned(s),
		"unlock_seconds": unlock_time,
		"prestige_seconds": prestige_time,
		"nova_seconds": nova_time,
		"nova_after_prestige_seconds": nova_after_prestige,
		"prestiges": int(s.stats.prestiges),
		"constellations": s.constellations.duplicate(),
		"buy_counts": buy_counts,
		"levels": s.upgrades.duplicate(),
		"current_biome": int(s.current_biome),
		"pickaxe_damage": snappedf(logic.pickaxe_damage(s), 0.1),
		"sentinel_dps": snappedf(logic.sentinel_dps(s), 0.1),
		"offline_sps": snappedf(logic.offline_sps(s), 0.1)
	}
	print(JSON.stringify(summary, "  "))
	quit(0)
