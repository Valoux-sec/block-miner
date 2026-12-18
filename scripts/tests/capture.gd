extends Node
## Capture des écrans du jeu pour inspection visuelle (à lancer avec une fenêtre, pas en headless).

const OUT_DIR := "user://block_miner_captures"

var main
var out_dir := ""


func _ready() -> void:
	call_deferred("_run")


func _snap(file_name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out_dir + "/" + file_name
	var err := img.save_png(path)
	print("CAPTURE %s -> %s (%dx%d) err=%d" % [file_name, path, img.get_width(), img.get_height(), err])


func _run() -> void:
	var env_dir := OS.get_environment("BM_CAPTURE_DIR")
	if env_dir != "":
		out_dir = env_dir
	else:
		out_dir = ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.persist_enabled = false
	Game.pending_offline = {}
	var st: Dictionary = Game.logic.new_state(Game.now(), Game.today(), Game.yesterday())
	st.shards = 248500
	st.crystals = 42
	st.stardust = 7
	st.upgrades = {"pickaxe": 12, "resonance": 5, "sentinel": 6, "fortune": 4}
	st.relics = {"plume": 2, "graine": 1, "boussole": 1, "comete": 0, "oeil": 0}
	st.constellations = {"clarte": 2, "puissance": 1, "heritage": 0, "maree": 1, "etoile": 0, "ruee": 0}
	st.stats.taps = 1234
	st.stats.blocks_broken = 87
	st.stats.bosses_defeated = 5
	st.stats.fevers_triggered = 9
	st.stats.crits = 64
	st.stats.total_shards_earned = 1240000
	st.stats.best_run_shards = 980000
	st.stats.prestiges = 1
	st.stats.stardust_earned = 7
	st.run_shards_earned = 980000
	st.daily.taps = 150
	st.daily.blocks = 20
	st.daily.crits = 25
	st.daily.fevers = 1
	st.daily.bosses = 1
	st.daily.goldens = 1
	st.biomes_unlocked = [true, true, false, false, false]
	st.tutorial_seen = true
	st.hint_forge_seen = true
	st.hint_relic_seen = true
	Game.replace_state_for_debug(st)

	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout

	# Simulation d'une encoche et d'une barre de gestes pour l'audit visuel.
	var safe_top := int(OS.get_environment("BM_SAFE_TOP"))
	var safe_bottom := int(OS.get_environment("BM_SAFE_BOTTOM"))
	if safe_top > 0 or safe_bottom > 0:
		main.debug_set_safe_insets(0.0, float(safe_top), 0.0, float(safe_bottom))
		await get_tree().process_frame

	await _snap("01_mine.png")

	# Frappe pour voir les effets.
	main.debug_tap()
	main.debug_tap()
	await get_tree().create_timer(0.08).timeout
	await _snap("02_mine_hit.png")

	main.show_tab("forge")
	await get_tree().create_timer(0.15).timeout
	await _snap("03_forge.png")

	main.show_tab("relics")
	await get_tree().create_timer(0.15).timeout
	await _snap("04_relics.png")

	main.show_tab("stars")
	await get_tree().create_timer(0.15).timeout
	await _snap("05_stars.png")

	main.show_tab("quests")
	await get_tree().create_timer(0.15).timeout
	await _snap("06_quests.png")

	main.show_tab("mine")
	await get_tree().process_frame
	main._open_modal("biomes")
	await get_tree().create_timer(0.15).timeout
	await _snap("07_biomes.png")
	main.close_modal()
	await get_tree().process_frame

	main._open_modal("settings")
	await get_tree().create_timer(0.15).timeout
	await _snap("08_settings.png")
	main.close_modal()
	await get_tree().process_frame

	Game.state.run_shards_earned = 15000000
	main._on_prestige_pressed()
	await get_tree().create_timer(0.15).timeout
	await _snap("09_prestige_confirm.png")
	main.close_modal()
	await get_tree().process_frame

	main._open_offline_modal({"seconds": 7200, "raw_seconds": 7200, "shards": 18450, "rate": 2.56})
	await get_tree().create_timer(0.15).timeout
	await _snap("10_offline.png")
	main.close_modal()
	await get_tree().process_frame

	# Gardien.
	Game.state.block = Game.logic._make_block(0, "boss", 77)
	await get_tree().create_timer(0.25).timeout
	await _snap("11_boss.png")

	# Ruée.
	Game.state.fever_end = Game.now() + 8.0
	Game.state.fever_meter = 0.0
	await get_tree().create_timer(0.7).timeout
	await _snap("12_fever.png")

	# Indice après le premier filon.
	var hint_state: Dictionary = Game.logic.new_state(Game.now(), Game.today(), Game.yesterday())
	hint_state.tutorial_seen = true
	Game.replace_state_for_debug(hint_state)
	main.show_tab("mine")
	await get_tree().process_frame
	Game.state.block.hp = 1.0
	main.debug_tap()
	await get_tree().create_timer(0.25).timeout
	await _snap("13_hint_forge.png")

	# Indice après la première relique (on efface l'indice Forge encore affiché).
	for toast_child in main.toast_layer.get_children():
		main.toast_layer.remove_child(toast_child)
		toast_child.queue_free()
	await get_tree().process_frame
	var relic_hint_state: Dictionary = Game.logic.new_state(Game.now(), Game.today(), Game.yesterday())
	relic_hint_state.tutorial_seen = true
	relic_hint_state.hint_forge_seen = true
	relic_hint_state.stats.blocks_broken = 1
	Game.replace_state_for_debug(relic_hint_state)
	main.show_tab("mine")
	await get_tree().process_frame
	Game.state.block = Game.logic._make_block(0, "boss", 99)
	Game.state.block.hp = 1.0
	main.debug_tap()
	await get_tree().create_timer(0.25).timeout
	await _snap("14_hint_relic.png")

	# Palier maximal : pickaxe stellaire, Sentinelle archonte, décor et poussière dorée.
	for toast_child in main.toast_layer.get_children():
		main.toast_layer.remove_child(toast_child)
		toast_child.queue_free()
	var high_state: Dictionary = Game.logic.new_state(Game.now(), Game.today(), Game.yesterday())
	high_state.shards = 482500
	high_state.crystals = 64
	high_state.stardust = 12
	high_state.upgrades = {"pickaxe": 14, "resonance": 14, "sentinel": 14, "fortune": 14}
	high_state.relics = {"plume": 2, "graine": 2, "boussole": 2, "comete": 2, "oeil": 2}
	high_state.biomes_unlocked = [true, true, true, true, true]
	high_state.current_biome = 4
	high_state.tutorial_seen = true
	high_state.hint_forge_seen = true
	high_state.hint_relic_seen = true
	Game.replace_state_for_debug(high_state)
	Game.state.auto_timer = -30.0
	main.show_tab("mine")
	main.mine_view._banner_t = 0.0
	await get_tree().create_timer(1.8).timeout
	await _snap("15_visual_tiers_max.png")
	main.show_tab("forge")
	await get_tree().create_timer(0.25).timeout
	await _snap("16_forge_tiers_max.png")

	# Aperçu optionnel des 5 paliers de la pioche (BM_CAPTURE_PICKAXE=1).
	if OS.get_environment("BM_CAPTURE_PICKAXE") == "1":
		var levels := [0, 2, 5, 9, 14]
		for i in 5:
			var p_state: Dictionary = Game.logic.new_state(Game.now(), Game.today(), Game.yesterday())
			p_state.shards = 248500
			p_state.crystals = 42
			p_state.stardust = 7
			p_state.upgrades = {"pickaxe": int(levels[i]), "resonance": 0, "sentinel": 0, "fortune": 0}
			p_state.tutorial_seen = true
			p_state.hint_forge_seen = true
			p_state.hint_relic_seen = true
			Game.replace_state_for_debug(p_state)
			Game.state.auto_timer = -30.0
			main.show_tab("mine")
			main.mine_view._banner_t = 0.0
			await get_tree().create_timer(0.45).timeout
			await _snap("17_pickaxe_tier%d.png" % (i + 1))
		# Frappe au palier maximal pour contrôler la traînée et l'éclat d'impact.
		main.debug_tap()
		await get_tree().create_timer(0.055).timeout
		await _snap("18_pickaxe_swing.png")
		# Palier maximal pendant la Ruée (superposition ailes, bannière et effets).
		Game.state.fever_end = Game.now() + 8.0
		Game.state.fever_meter = 0.0
		await get_tree().create_timer(0.6).timeout
		await _snap("19_pickaxe_tier5_fever.png")

	print("CAPTURES TERMINÉES")
	get_tree().quit(0)
