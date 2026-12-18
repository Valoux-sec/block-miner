extends Node
## Test permanent du démarrage réel : avec la musique coupée dans les réglages,
## la musique et le son de Renaissance ne doivent pas être synthétisés au lancement ;
## leur réactivation doit ensuite les préparer en arrière-plan et lancer la lecture.

var _ok := 0
var _fail := 0


func _check(cond: bool, name: String) -> void:
	if cond:
		_ok += 1
		print("  [OK] " + name)
	else:
		_fail += 1
		print("  [ÉCHEC] " + name)


func _ready() -> void:
	# Exécuté dans la même trame que le démarrage : l'appel différé planifié par Sfx._ready
	# n'a pas encore eu lieu. On coupe la musique avant d'instancier main, comme avec une
	# sauvegarde où la musique est désactivée.
	Game.persist_enabled = false
	Game.pending_offline = {}
	var st: Dictionary = Game.logic.new_state(Game.now(), Game.today(), Game.yesterday())
	st.settings.music = false
	Game.replace_state_for_debug(st)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main = scene.instantiate()
	add_child(main)
	call_deferred("_run", main)


func _run(main) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_check(bool(Sfx._ready_done) and bool(Sfx._streams.has("hit")) and not Sfx._streams.has("music") and not Sfx._streams.has("prestige") and not bool(Sfx._music_on) and not bool(Sfx._music_started) and Sfx._music_thread == null and Sfx._music_player.stream == null and not bool(Sfx._music_player.playing), "démarrage réel, musique coupée : effets courts prêts, musique et Renaissance non synthétisées")
	_check(not bool(Game.state.settings.music) and main._current_tab == "mine", "démarrage réel : réglage Musique coupé respecté et Mine affichée")
	main._on_setting("music", true)
	_check(bool(Game.state.settings.music) and bool(Sfx._music_on) and bool(Sfx._music_started) and Sfx._music_thread != null, "réactivation au démarrage : synthèse de la musique lancée en arrière-plan")
	var deadline: int = Time.get_ticks_msec() + 10000
	while Sfx._music_thread != null and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	var music_stream = Sfx._streams.get("music", null)
	_check(Sfx._music_thread == null and music_stream is AudioStreamWAV and (music_stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD and (music_stream as AudioStreamWAV).mix_rate == 11025 and (music_stream as AudioStreamWAV).data.size() > 0 and Sfx._streams.has("prestige"), "musique et Renaissance synthétisées en arrière-plan après réactivation")
	_check(Sfx._music_player.stream == music_stream and bool(Sfx._music_player.playing) and not bool(Sfx._music_player.stream_paused), "lecteur de musique prêt et en lecture après réactivation")
	print("RÉSULTAT DÉMARRAGE: %d réussis, %d échoués" % [_ok, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
