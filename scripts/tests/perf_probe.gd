extends Node
## Sonde de performance : mesure le temps de trame, le temps de script, les appels de dessin
## et des micro-coûts (HUD, sauvegarde, synthèse audio). À lancer avec une fenêtre :
## godot --path . res://scenes/perf_probe.tscn

const PHASE_FRAMES := 180

var main
var _measuring := false
var _frame_us: Array = []
var _cpu_ms: Array = []
var _draws: Array = []
var _prims: Array = []
var _last_usec := 0


func _ready() -> void:
	call_deferred("_run")


func _process(_delta: float) -> void:
	var t := Time.get_ticks_usec()
	if _measuring:
		_frame_us.append(float(t - _last_usec) / 1000.0)
		_cpu_ms.append(float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0)
		_draws.append(float(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		_prims.append(float(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	_last_usec = t


func _make_state(level_max: bool) -> Dictionary:
	var st: Dictionary = Game.logic.new_state(Game.now(), Game.today(), Game.yesterday())
	st.tutorial_seen = true
	st.hint_forge_seen = true
	st.hint_relic_seen = true
	if level_max:
		st.upgrades = {"pickaxe": 14, "resonance": 14, "sentinel": 14, "fortune": 14}
		st.relics = {"plume": 2, "graine": 2, "boussole": 2, "comete": 2, "oeil": 2}
		st.biomes_unlocked = [true, true, true, true, true]
		st.current_biome = 4
		st.shards = 482500
		st.crystals = 64
	return st


func _apply_state(level_max: bool) -> void:
	if main._modal_open:
		main.close_modal()
	Game.replace_state_for_debug(_make_state(level_max))
	Game.persist_enabled = false
	main._pending_aurore_tier = 0
	main.mine_view._banner_t = 0.0
	main.mine_view.clear_banner_queue()
	main.mine_view.fx.clear_all()
	main.show_tab("mine", false)
	if level_max:
		main.background.set_visual_tiers(5, 5, true)
	await get_tree().create_timer(0.45).timeout


func _measure(phase_name: String, frames: int, on_frame: Callable = Callable()) -> void:
	# Chauffe : stabilise les calques, le shader et les polices.
	for i in 24:
		if on_frame.is_valid():
			on_frame.call(-1)
		await get_tree().process_frame
	_frame_us.clear()
	_cpu_ms.clear()
	_draws.clear()
	_prims.clear()
	_measuring = true
	for i in frames:
		if on_frame.is_valid():
			on_frame.call(i)
		await get_tree().process_frame
	_measuring = false
	if _frame_us.is_empty():
		print("PERF %s: aucune trame" % phase_name)
		return
	var sorted_frames: Array = _frame_us.duplicate()
	sorted_frames.sort()
	var n := sorted_frames.size()
	var median := float(sorted_frames[n / 2])
	var p95 := float(sorted_frames[mini(n - 1, int(ceil(float(n) * 0.95)) - 1)])
	var worst := float(sorted_frames[n - 1])
	var sum_cpu := 0.0
	var sum_draw := 0.0
	var sum_prim := 0.0
	var sum_ms := 0.0
	for i in n:
		sum_ms += float(_frame_us[i])
		sum_cpu += float(_cpu_ms[i])
		sum_draw += float(_draws[i])
		sum_prim += float(_prims[i])
	print("PERF %s frames=%d median_ms=%.2f avg_ms=%.2f p95_ms=%.2f worst_ms=%.2f avg_cpu_ms=%.2f draw_calls=%.0f primitives=%.0f" % [
		phase_name, n, median, sum_ms / float(n), p95, worst, sum_cpu / float(n), sum_draw / float(n), sum_prim / float(n)
	])


func _run() -> void:
	Engine.max_fps = 0
	Game.persist_enabled = false
	Game.pending_offline = {}
	Game.load_note = ""
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var win := get_window()
	print("PERF_ENV godot=%s display=%s window=%dx%d renderer=%s gpu=%s vsync=%s" % [
		Engine.get_version_info().get("string", "?"), DisplayServer.get_name(), win.size.x, win.size.y,
		ProjectSettings.get_setting("rendering/renderer/rendering_method", "?"),
		RenderingServer.get_video_adapter_name(),
		str(DisplayServer.window_get_vsync_mode()) if DisplayServer.get_name() != "headless" else "n/a"
	])
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame

	# 1. Début de partie, Mine inactive (aucune Sentinelle).
	await _apply_state(false)
	await _measure("start_idle", PHASE_FRAMES)

	# 2. Palier maximal, Mine au repos (Sentinelle neutralisée pour un rendu stable).
	await _apply_state(true)
	Game.state.auto_timer = -100000.0
	await _measure("max_idle", PHASE_FRAMES)

	# Diagnostic optionnel : isoler shader plein écran, décor vectoriel et Mine.
	if OS.get_environment("BM_PERF_DIAG") == "1":
		await _apply_state(true)
		Game.state.auto_timer = -100000.0
		main.mine_view.visible = false
		await _measure("diag_bg_only", 120)
		main.mine_view.visible = true
		main.background._shader_rect.visible = false
		await _measure("diag_no_shader_rect", 120)
		main.background._shader_rect.visible = true
		main.background.visible = false
		await _measure("diag_no_background", 120)
		main.background.visible = true
		# Script du décor coupé : le décor reste dessiné depuis le cache de commandes.
		main.background.set_process(false)
		await _measure("diag_bg_script_off", 120)
		main.background.set_process(true)
		# Script de la Mine coupé : le cristal reste dessiné depuis le cache.
		main.mine_view.set_process(false)
		main.mine_view.block_view.set_process(false)
		main.mine_view.fx.set_process(false)
		await _measure("diag_mine_script_off", 120)
		main.mine_view.set_process(true)
		main.mine_view.block_view.set_process(true)
		main.mine_view.fx.set_process(true)

	# 3. Palier maximal, frappes régulières (10 par seconde).
	await _apply_state(true)
	Game.state.auto_timer = -100000.0
	await _measure("max_taps", PHASE_FRAMES, func(i: int) -> void:
		if i >= 0 and i % 6 == 0:
			main.debug_tap()
	)

	# 4. Palier maximal, onglet Forge ouvert.
	await _apply_state(true)
	Game.state.auto_timer = -100000.0
	main.show_tab("forge")
	await get_tree().create_timer(0.2).timeout
	await _measure("forge_max", PHASE_FRAMES)

	# 5. Palier maximal, Ruée active (rayons, shader de chaleur).
	await _apply_state(true)
	Game.state.auto_timer = -100000.0
	await _measure("max_fever", 150, func(i: int) -> void:
		if i >= 0:
			Game.state.fever_end = Game.now() + 30.0
	)

	# Micro-coût du HUD (rafraîchissement complet).
	main.show_tab("mine")
	await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in 1500:
		main._refresh_hud()
	var hud_us := float(Time.get_ticks_usec() - t0) / 1500.0
	print("MICRO refresh_hud_us=%.1f" % hud_us)

	# Micro-coût de la synthèse audio complète.
	var sfx_script = load("res://scripts/sfx.gd")
	var micro_sfx = sfx_script.new()
	var t1 := Time.get_ticks_usec()
	micro_sfx._build_streams()
	var sfx_ms := float(Time.get_ticks_usec() - t1) / 1000.0
	micro_sfx.free()
	print("MICRO sfx_build_ms=%.1f" % sfx_ms)

	# Micro-coût d'une sauvegarde atomique (JSON + copie de secours + renommage).
	var dir := "user://perf_probe_save"
	var tmp_file := "block_miner_perf.tmp"
	var save_file := "block_miner_perf.json"
	var bak_file := "block_miner_perf.bak"
	var abs_dir := ProjectSettings.globalize_path(dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	Game.persist_enabled = false
	var st_text := JSON.stringify(Game.state)
	var t2 := Time.get_ticks_usec()
	for i in 8:
		preload("res://scripts/game.gd").write_save_atomic(dir, save_file, bak_file, tmp_file, st_text)
	var save_ms := float(Time.get_ticks_usec() - t2) / 8000.0
	print("MICRO save_atomic_ms=%.2f json_bytes=%d" % [save_ms, st_text.length()])
	for f in [save_file, bak_file, tmp_file]:
		var p := abs_dir.path_join(f)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	DirAccess.remove_absolute(abs_dir)
	print("PERF_DONE")
	get_tree().quit(0)
