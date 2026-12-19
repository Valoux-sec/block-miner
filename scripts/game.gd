extends Node
## Autoload « Game » : état vivant, sauvegarde atomique, hors-ligne, horloge.

signal state_changed
signal daily_changed
signal settings_changed
signal offline_ready(info)
signal assisted_prestige_done(reward: int)

const LogicScript = preload("res://scripts/game_logic.gd")
const SAVE_FILE := "block_miner_save.json"
const BACKUP_FILE := "block_miner_save.bak"
const TMP_FILE := "block_miner_save.tmp"
const AUTOSAVE_INTERVAL := 5.0
const URGENT_SAVE_DELAY := 0.6

var logic = LogicScript.new()
var state: Dictionary = {}
var rng := RandomNumberGenerator.new()
var pending_offline: Dictionary = {}
var persist_enabled := true
var load_note := ""

var _dirty := false
var _urgent_save_in := -1.0
var _autosave_elapsed := 0.0
var _day_elapsed := 0.0
var _today := ""
var _yesterday := ""
var _tz_bias := 0.0
var _tz_loaded_at := -100000.0


func _ready() -> void:
	rng.randomize()
	refresh_dates()
	_load_game()
	set_process(true)


func now() -> float:
	return Time.get_unix_time_from_system()


func refresh_dates() -> void:
	var unix := Time.get_unix_time_from_system()
	# Le fuseau système est relu au lancement puis toutes les 5 minutes (évite un appel natif par frappe).
	if _today == "" or absf(unix - _tz_loaded_at) > 300.0:
		_tz_loaded_at = unix
		_tz_bias = float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0
	_today = Time.get_date_string_from_unix_time(int(unix + _tz_bias))
	_yesterday = Time.get_date_string_from_unix_time(int(unix + _tz_bias - 86400.0))


func today() -> String:
	if _today == "":
		refresh_dates()
	return _today


func yesterday() -> String:
	if _yesterday == "":
		refresh_dates()
	return _yesterday


static func read_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	if text.strip_edges() == "":
		return {}
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}


static func read_save_with_backup(dir_path: String, save_file: String, backup_file: String) -> Dictionary:
	var base := ProjectSettings.globalize_path(dir_path)
	var raw := read_json_file(base.path_join(save_file))
	if not raw.is_empty():
		return {"data": raw, "restored": false}
	var backup := read_json_file(base.path_join(backup_file))
	if not backup.is_empty():
		return {"data": backup, "restored": true}
	return {"data": {}, "restored": false}


static func write_save_atomic(dir_path: String, save_file: String, backup_file: String, tmp_file: String, text: String) -> bool:
	var base := ProjectSettings.globalize_path(dir_path)
	DirAccess.make_dir_recursive_absolute(base)
	var tmp_path := base.path_join(tmp_file)
	var save_path := base.path_join(save_file)
	var backup_path := base.path_join(backup_file)
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_warning("Block Miner : impossible d'écrire la sauvegarde.")
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(save_path):
		var old_text := FileAccess.get_file_as_string(save_path)
		var old_parsed = JSON.parse_string(old_text) if old_text.strip_edges() != "" else null
		# Ne remplace le .bak que si l'ancienne sauvegarde principale est un JSON valide.
		if old_parsed is Dictionary:
			var bf := FileAccess.open(backup_path, FileAccess.WRITE)
			if bf != null:
				bf.store_string(old_text)
				bf.close()
		DirAccess.remove_absolute(save_path)
	var err := DirAccess.rename_absolute(tmp_path, save_path)
	if err != OK:
		push_warning("Block Miner : renommage de sauvegarde impossible (%d)." % err)
		return false
	return true


static func apply_loaded_state(raw: Dictionary, t: float, today: String, yesterday: String, logic) -> Dictionary:
	var state: Dictionary = logic.sanitize_state(raw)
	logic.ensure_daily(state, today, yesterday)
	# Un last_seen absent ou invalide ne doit jamais offrir le plafond hors-ligne.
	if float(state.get("last_seen", 0.0)) <= 0.0:
		state.last_seen = t
	if float(state.get("created_at", 0.0)) <= 0.0:
		state.created_at = t
	var offline: Dictionary = logic.apply_offline(state, t)
	return {"state": state, "offline": offline}


func _load_game() -> void:
	var t := now()
	load_note = ""
	var loaded: Dictionary = read_save_with_backup("user://", SAVE_FILE, BACKUP_FILE)
	var raw: Dictionary = loaded.get("data", {})
	if bool(loaded.get("restored", false)):
		load_note = "Sauvegarde de secours restaurée."
	if raw.is_empty():
		state = logic.new_state(t, today(), yesterday())
		state.created_at = t
		state.last_seen = t
		pending_offline = {}
	else:
		var prepared: Dictionary = apply_loaded_state(raw, t, today(), yesterday(), logic)
		state = prepared.get("state", {})
		pending_offline = prepared.get("offline", {})
		if int(pending_offline.get("shards", 0)) > 0 or int(pending_offline.get("research", 0)) > 0 or int(pending_offline.get("cores", 0)) > 0:
			_dirty = true
	persist()


func persist() -> bool:
	if not persist_enabled or state.is_empty():
		return false
	if logic == null:
		return false
	state.last_seen = now()
	var text := JSON.stringify(state)
	var ok: bool = write_save_atomic("user://", SAVE_FILE, BACKUP_FILE, TMP_FILE, text)
	if ok:
		_dirty = false
		_urgent_save_in = -1.0
	return ok


func _schedule_urgent_save(delay: float = URGENT_SAVE_DELAY) -> void:
	# Évite une écriture disque synchrone à chaque casse de filon pendant les rafales.
	if _urgent_save_in < 0.0 or delay < _urgent_save_in:
		_urgent_save_in = delay


func _process(delta: float) -> void:
	if state.is_empty():
		return
	if _urgent_save_in >= 0.0:
		_urgent_save_in -= delta
		if _urgent_save_in <= 0.0:
			_urgent_save_in = -1.0
			if _dirty:
				persist()
	_autosave_elapsed += delta
	if _autosave_elapsed >= AUTOSAVE_INTERVAL:
		_autosave_elapsed = 0.0
		if _dirty:
			persist()
	_day_elapsed += delta
	if _day_elapsed >= 2.0:
		_day_elapsed = 0.0
		check_day_change()


func _notification(what: int) -> void:
	if what == NOTIFICATION_ACCESSIBILITY_UPDATE:
		# Autoload sans interface : masqué aux lecteurs d'écran (TalkBack).
		var element: RID = get_accessibility_element()
		if element.is_valid():
			AccessibilityServer.update_set_flag(element, AccessibilityServer.FLAG_HIDDEN, true)
		return
	if state.is_empty():
		return
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			persist()
			get_tree().quit()
		NOTIFICATION_APPLICATION_PAUSED:
			persist()
		NOTIFICATION_APPLICATION_RESUMED:
			refresh_dates()
			if check_day_change():
				pass
			var info: Dictionary = logic.apply_offline(state, now())
			if int(info.get("shards", 0)) > 0 or int(info.get("research", 0)) > 0 or int(info.get("cores", 0)) > 0:
				pending_offline = info
				_dirty = true
				persist()
				offline_ready.emit(info)


func _get_focused_accessibility_element() -> RID:
	# Sans focus clavier, le repli d'accessibilité vise la fenêtre au lieu de cet autoload masqué.
	var w := get_window()
	return w.get_accessibility_element() if w != null else RID()


func check_day_change() -> bool:
	refresh_dates()
	if _today != String(state.daily.get("date", "")):
		logic.ensure_daily(state, _today, _yesterday)
		_dirty = true
		daily_changed.emit()
		state_changed.emit()
		return true
	return false


func _mark_changed() -> void:
	logic.onboarding_sync(state)
	_dirty = true
	state.last_seen = now()
	state_changed.emit()


func consume_offline() -> Dictionary:
	var info := pending_offline
	pending_offline = {}
	return info


func replace_state_for_debug(new_state: Dictionary) -> void:
	logic.onboarding_sync(new_state)
	state = new_state
	persist_enabled = false
	pending_offline = {}
	state_changed.emit()


func reset_game() -> void:
	state = logic.new_state(now(), today(), yesterday())
	pending_offline = {}
	_dirty = true
	persist()
	state_changed.emit()
	daily_changed.emit()


# --- Actions de jeu ---------------------------------------------------------

func tap_now() -> Dictionary:
	if check_day_change():
		pass
	var ev: Dictionary = logic.tap(state, now(), rng)
	var onboarding_changed := logic.onboarding_sync(state)
	_dirty = true
	var hints: Array = logic.take_hints(state)
	ev["hints"] = hints
	if bool(ev.get("broke", false)) or String(ev.get("relic_drop", "")) != "" or not hints.is_empty() or onboarding_changed:
		# Les moments importants sont sauvegardés très vite, hors de la trame de frappe.
		_schedule_urgent_save()
	return ev


func tick(delta: float) -> Array:
	if state.is_empty() or delta <= 0.0:
		return []
	var before_shards := int(state.shards)
	var before_research := int(state.get("research", 0))
	var before_cores := int(state.get("cores", 0))
	var before_total := int(state.stats.get("total_shards_earned", 0))
	var events: Array = logic.tick_auto(state, now(), rng, minf(delta, 0.5))
	# La production continue des machines (Extracteur, Drones, Raffinerie) crédite l'état
	# sans événement de frappe : elle doit aussi déclencher la sauvegarde automatique.
	var produced := int(state.shards) != before_shards or int(state.get("research", 0)) != before_research \
		or int(state.get("cores", 0)) != before_cores or int(state.stats.get("total_shards_earned", 0)) != before_total
	if not events.is_empty() or produced:
		_dirty = true
		if not events.is_empty():
			var hints: Array = logic.take_hints(state)
			if not hints.is_empty():
				events[0]["hints"] = hints
			for ev in events:
				if (bool(ev.get("broke", false)) and String(ev.get("relic_drop", "")) != "") or not hints.is_empty():
					_schedule_urgent_save()
					break
	return events


func buy_upgrade(id: String) -> bool:
	if logic.buy_upgrade(state, id):
		_mark_changed()
		persist()
		return true
	return false


func refine_relic(id: String) -> bool:
	if logic.refine_relic(state, id):
		_mark_changed()
		persist()
		return true
	return false


func buy_constellation(id: String) -> bool:
	if logic.buy_constellation(state, id):
		_mark_changed()
		persist()
		return true
	return false


func unlock_biome(idx: int) -> bool:
	if logic.unlock_biome(state, idx):
		_mark_changed()
		persist()
		return true
	return false


func travel_biome(idx: int) -> bool:
	if logic.travel_biome(state, idx):
		_mark_changed()
		persist()
		return true
	return false


func buy_machine(id: String) -> bool:
	if logic.buy_machine(state, id):
		_mark_changed()
		persist()
		return true
	return false


func buy_tech(id: String) -> bool:
	if logic.buy_tech(state, id):
		_mark_changed()
		persist()
		return true
	return false


func buy_seal(id: String) -> bool:
	if logic.buy_seal(state, id):
		_mark_changed()
		persist()
		return true
	return false


func buy_stardust_well() -> bool:
	if logic.buy_stardust_well(state):
		_mark_changed()
		persist()
		return true
	return false


func unlock_depth(biome_idx: int, depth_idx: int) -> bool:
	if logic.unlock_depth(state, biome_idx, depth_idx):
		_mark_changed()
		persist()
		return true
	return false


func travel_depth(biome_idx: int, depth_idx: int) -> bool:
	if logic.travel_depth(state, biome_idx, depth_idx):
		_mark_changed()
		persist()
		return true
	return false


func claim_milestone(id: String) -> bool:
	if logic.claim_milestone(state, id):
		_mark_changed()
		persist()
		return true
	return false


func buy_eternal() -> bool:
	if logic.buy_eternal(state):
		_mark_changed()
		persist()
		return true
	return false


func claim_challenge() -> Dictionary:
	var res: Dictionary = logic.claim_challenge(state)
	if bool(res.get("ok", false)):
		_mark_changed()
		persist()
	return res


func claim_biome_mastery(biome_idx: int) -> Dictionary:
	var res: Dictionary = logic.claim_biome_mastery(state, biome_idx)
	if bool(res.get("ok", false)):
		_mark_changed()
		persist()
	return res


func start_eternal_challenge(id: String) -> bool:
	if logic.start_eternal_challenge(state, id):
		_mark_changed()
		persist()
		return true
	return false


func claim_eternal_challenge() -> Dictionary:
	var res: Dictionary = logic.claim_eternal_challenge(state)
	if bool(res.get("ok", false)):
		_mark_changed()
		persist()
	return res


func abandon_eternal_challenge() -> bool:
	if logic.abandon_eternal_challenge(state):
		_mark_changed()
		persist()
		return true
	return false


func prestige() -> int:
	var reward := logic.prestige(state)
	if reward > 0:
		_mark_changed()
		persist()
	return reward


func set_assisted_prestige_enabled(enabled: bool) -> bool:
	if logic.set_assisted_prestige_enabled(state, enabled):
		_mark_changed()
		persist()
		return true
	return false


func adjust_assisted_prestige_threshold(steps: int) -> bool:
	if logic.adjust_assisted_prestige_threshold(state, steps):
		_mark_changed()
		persist()
		return true
	return false


func set_assisted_prestige_confirm(value: bool) -> bool:
	if logic.set_assisted_prestige_confirm(state, value):
		_mark_changed()
		persist()
		return true
	return false


func check_assisted_prestige() -> int:
	var reward: int = logic.try_auto_assisted_prestige(state)
	if reward > 0:
		_mark_changed()
		persist()
		assisted_prestige_done.emit(reward)
	return reward


func claim_quest(index: int) -> Dictionary:
	var res: Dictionary = logic.claim_quest(state, index)
	if bool(res.get("ok", false)):
		_mark_changed()
		persist()
	return res


func claim_blessing() -> Dictionary:
	refresh_dates()
	var res: Dictionary = logic.claim_blessing(state, _today, _yesterday)
	if bool(res.get("ok", false)):
		_mark_changed()
		persist()
	return res


func claim_achievement(id: String) -> bool:
	if logic.claim_achievement(state, id):
		_mark_changed()
		persist()
		return true
	return false


func choose_doctrine(id: String) -> bool:
	if logic.choose_doctrine(state, id):
		_mark_changed()
		persist()
		return true
	return false


func cycle_machine_mode(machine_id: String) -> bool:
	if logic.cycle_machine_mode(state, machine_id):
		_mark_changed()
		persist()
		return true
	return false


func set_machine_mode(machine_id: String, mode_id: String) -> bool:
	if logic.set_machine_mode(state, machine_id, mode_id):
		_mark_changed()
		persist()
		return true
	return false


func install_module(machine_id: String) -> bool:
	if logic.install_module(state, machine_id):
		_mark_changed()
		persist()
		return true
	return false


func refine_recipe(id: String) -> Dictionary:
	var res: Dictionary = logic.refine(state, id)
	if bool(res.get("ok", false)):
		_mark_changed()
		persist()
	return res


func buy_eternal_spec(id: String) -> bool:
	if logic.buy_eternal_spec(state, id):
		_mark_changed()
		persist()
		return true
	return false


func respec_eternal_specs() -> bool:
	if logic.respec_eternal_specs(state):
		_mark_changed()
		persist()
		return true
	return false


func expedition_start(difficulty_idx: int) -> bool:
	var seed_value: int = int(rng.randi() & 0x7fffffff)
	if logic.expedition_start(state, difficulty_idx, seed_value):
		_mark_changed()
		persist()
		return true
	return false


func expedition_strike_now() -> Dictionary:
	var res: Dictionary = logic.expedition_strike(state, rng, now())
	if bool(res.get("ok", false)):
		_dirty = true
		state_changed.emit()
		if bool(res.get("broke", false)) or String(res.get("phase", "")) == "buff" or bool(res.get("completed", false)):
			_schedule_urgent_save()
		if bool(res.get("broke", false)):
			persist()
	return res


func expedition_choose_buff(option_index: int) -> bool:
	if logic.expedition_choose_buff(state, option_index):
		_mark_changed()
		persist()
		return true
	return false


func expedition_abandon() -> bool:
	if logic.expedition_abandon(state):
		_mark_changed()
		persist()
		return true
	return false


func set_active_contract(id: String) -> bool:
	if logic.set_active_contract(state, id):
		_mark_changed()
		persist()
		return true
	return false


func claim_contract(id: String) -> Dictionary:
	var res: Dictionary = logic.claim_contract(state, id)
	if bool(res.get("ok", false)):
		_mark_changed()
		persist()
	return res


func set_setting(key: String, value: bool) -> void:
	if not state.settings.has(key):
		return
	state.settings[key] = value
	_dirty = true
	persist()
	settings_changed.emit()


func skip_onboarding() -> bool:
	if logic.onboarding_skip(state):
		_mark_changed()
		persist()
		return true
	return false


func resume_onboarding() -> bool:
	if logic.onboarding_resume(state):
		_mark_changed()
		persist()
		return true
	return false


func vibrate(ms: int = 18) -> void:
	if not bool(state.get("settings", {}).get("vibrations", true)):
		return
	if OS.has_feature("mobile") or OS.get_name() in ["Android", "iOS"]:
		Input.vibrate_handheld(ms)
