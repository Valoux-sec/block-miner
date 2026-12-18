extends Node
## Autoload « Sfx » : tous les sons sont synthétisés localement (aucun fichier externe).
## Les effets courts sont prêts au démarrage ; la musique et le son de Renaissance sont calculés
## dans un fil secondaire (lancé seulement si la musique est activée) pour ne pas retarder
## l'affichage de la première trame.

const RATE := 22050
const MUSIC_RATE := 11025
const VOICES := 10
const BASE_DB := {
	"hit": -10.0, "crit": -5.0, "shatter": -5.0, "boss_hit": -7.0,
	"boss_spawn": -5.0, "boss_defeat": -3.0, "fever": -4.0, "buy": -7.0,
	"ui": -13.0, "error": -12.0, "claim": -6.0, "relic": -4.0,
	"prestige": -3.0, "unlock": -5.0
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music_player: AudioStreamPlayer
var _sfx_on := true
var _music_on := true
var _rng := RandomNumberGenerator.new()
var _ready_done := false
var _music_started := false
var _music_cancel := false
var _music_thread: Thread = null


func _ready() -> void:
	_rng.seed = 987654321
	_build_sfx_short()
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	_music_player.volume_db = -17.0
	add_child(_music_player)
	_ready_done = true
	set_process(false)
	call_deferred("_ensure_music_started")


func _exit_tree() -> void:
	_music_cancel = true
	if _music_thread != null:
		_music_thread.wait_to_finish()
		_music_thread = null


func apply_settings(settings: Dictionary) -> void:
	_sfx_on = bool(settings.get("sfx", true))
	_music_on = bool(settings.get("music", true))
	if not _ready_done:
		return
	if not _sfx_on:
		for p in _players:
			p.stop()
	if not _music_on:
		_music_player.stop()
		return
	_ensure_music_started()
	_music_player.stream_paused = false
	if not _music_player.playing and _music_player.stream != null:
		_music_player.play()


func _ensure_music_started() -> void:
	if _music_started or not _music_on:
		return
	_music_started = true
	_music_thread = Thread.new()
	var err := _music_thread.start(_audio_worker)
	if err != OK:
		_music_thread = null
		_finish_audio({"music": _build_music_samples(), "prestige": _build_prestige_samples()})
	else:
		set_process(true)


func _audio_worker() -> Dictionary:
	## Construit en arrière-plan la musique et le son de Renaissance (les plus longs).
	var out := {}
	var music := _build_music_samples()
	if _music_cancel:
		return {}
	out["music"] = music
	var prestige := _build_prestige_samples()
	if _music_cancel:
		return {}
	out["prestige"] = prestige
	return out


func _finish_audio(result: Dictionary) -> void:
	if result.has("prestige") and not _streams.has("prestige"):
		_streams["prestige"] = _to_wav(result.prestige)
	if result.has("music"):
		var wav := _to_wav(result.music, true, MUSIC_RATE)
		_streams["music"] = wav
		_music_player.stream = wav
		if _music_on:
			_music_player.stream_paused = false
			if not _music_player.playing:
				_music_player.play()


func _process(_delta: float) -> void:
	if _music_thread == null or _music_thread.is_alive():
		return
	var result: Dictionary = _music_thread.wait_to_finish()
	_music_thread = null
	set_process(false)
	if not result.is_empty():
		_finish_audio(result)


func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0, jitter: float = 0.04) -> void:
	if not _sfx_on or not _ready_done:
		return
	# La Renaissance est rare : si son son n'est pas encore prêt (musique désactivée au
	# démarrage ou fil en cours), on le synthétise à la demande plutôt que de rester muet.
	if sound == "prestige" and not _streams.has("prestige"):
		_streams["prestige"] = _to_wav(_build_prestige_samples())
	var stream: AudioStream = _streams.get(sound, null)
	if stream == null:
		return
	var picked: AudioStreamPlayer = null
	for i in _players.size():
		var idx := (_next + i) % _players.size()
		if not _players[idx].playing:
			picked = _players[idx]
			_next = (idx + 1) % _players.size()
			break
	if picked == null:
		picked = _players[_next]
		_next = (_next + 1) % _players.size()
	picked.stream = stream
	picked.pitch_scale = clampf(pitch * (1.0 + _rng.randf_range(-jitter, jitter)), 0.5, 2.5)
	picked.volume_db = float(BASE_DB.get(sound, -8.0)) + volume_db
	picked.play()


func _notification(what: int) -> void:
	if what == NOTIFICATION_ACCESSIBILITY_UPDATE:
		# Autoload sans interface (et ses lecteurs audio) : masqué aux lecteurs d'écran.
		var element: RID = get_accessibility_element()
		if element.is_valid():
			AccessibilityServer.update_set_flag(element, AccessibilityServer.FLAG_HIDDEN, true)


# --- Synthèse ---------------------------------------------------------------

func _new_samples(duration: float, rate: int = RATE) -> PackedFloat32Array:
	var arr := PackedFloat32Array()
	arr.resize(int(duration * rate))
	return arr


func _to_wav(samples: PackedFloat32Array, loop: bool = false, rate: int = RATE) -> AudioStreamWAV:
	var n := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _add_tone(buf: PackedFloat32Array, start: float, dur: float, freq0: float, freq1: float, amp: float, decay: float, wave: int = 0, attack: float = 0.004, rate: int = RATE) -> void:
	## wave : 0 sinus, 1 triangle adouci, 2 carré filtré.
	## Enveloppe et phase sont récursives : pas d'exp() ni de lerp() par échantillon.
	var s0 := int(start * rate)
	var n := int(dur * rate)
	var buf_n := buf.size()
	if n <= 0 or s0 < 0 or s0 >= buf_n:
		return
	var limit := mini(n, buf_n - s0)
	var attack_n := attack * float(rate)
	var env := 1.0
	var env_mul := exp(-decay / float(rate))
	var phase := 0.0
	var inc := TAU * freq0 / float(rate)
	var inc_step := TAU * (freq1 - freq0) / float(rate) / float(maxi(1, n - 1))
	for i in limit:
		if (i & 511) == 0 and _music_cancel:
			return
		phase += inc
		inc += inc_step
		var e := env
		if float(i) < attack_n:
			e *= float(i) / attack_n
		var s := 0.0
		if wave == 0:
			s = sin(phase)
		elif wave == 1:
			# Triangle exact (équivalent à (2/π)·asin(sin(phase))), sans asin.
			var u := phase * 0.15915494309189535 + 0.75
			s = 4.0 * absf(u - floorf(u) - 0.5) - 1.0
		else:
			s = sin(phase) + 0.33 * sin(phase * 3.0) + 0.2 * sin(phase * 5.0)
		buf[s0 + i] += s * amp * e
		env *= env_mul


func _add_noise(buf: PackedFloat32Array, start: float, dur: float, amp: float, decay: float, rate: int = RATE) -> void:
	var s0 := int(start * rate)
	var n := int(dur * rate)
	var buf_n := buf.size()
	if n <= 0 or s0 < 0 or s0 >= buf_n:
		return
	var limit := mini(n, buf_n - s0)
	var env := 1.0
	var env_mul := exp(-decay / float(rate))
	var rng := _rng
	for i in limit:
		buf[s0 + i] += (rng.randf() * 2.0 - 1.0) * amp * env
		env *= env_mul


func _build_streams() -> void:
	## Synthèse complète synchrone (tests et mesures).
	_build_sfx_short()
	_streams["prestige"] = _to_wav(_build_prestige_samples())
	_streams["music"] = _build_music()


func _build_sfx_short() -> void:
	# Coup de pic.
	var b := _new_samples(0.11)
	_add_tone(b, 0.0, 0.11, 640.0, 360.0, 0.46, 32.0, 0, 0.002)
	_add_tone(b, 0.0, 0.08, 1280.0, 900.0, 0.14, 48.0)
	_add_noise(b, 0.0, 0.05, 0.20, 80.0)
	_streams["hit"] = _to_wav(b)

	# Coup critique.
	b = _new_samples(0.24)
	_add_tone(b, 0.0, 0.22, 920.0, 960.0, 0.38, 18.0)
	_add_tone(b, 0.02, 0.20, 1380.0, 1480.0, 0.28, 20.0)
	_add_tone(b, 0.06, 0.18, 2200.0, 2400.0, 0.18, 26.0)
	_add_noise(b, 0.0, 0.04, 0.16, 90.0)
	_streams["crit"] = _to_wav(b)

	# Éclatement de cristal.
	b = _new_samples(0.46)
	_add_tone(b, 0.0, 0.36, 150.0, 52.0, 0.55, 11.0)
	_add_noise(b, 0.0, 0.34, 0.34, 12.0)
	_add_noise(b, 0.0, 0.08, 0.25, 45.0)
	var tinkles := [[0.015, 1760.0], [0.07, 2349.0], [0.13, 2960.0], [0.2, 3520.0], [0.26, 2637.0]]
	for k in tinkles:
		_add_tone(b, float(k[0]), 0.18, float(k[1]), float(k[1]) * 0.98, 0.22, 24.0)
	_streams["shatter"] = _to_wav(b)

	# Impact sur un gardien.
	b = _new_samples(0.24)
	_add_tone(b, 0.0, 0.22, 120.0, 62.0, 0.5, 15.0)
	_add_tone(b, 0.0, 0.16, 520.0, 340.0, 0.22, 26.0, 1)
	_add_noise(b, 0.0, 0.08, 0.3, 50.0)
	_streams["boss_hit"] = _to_wav(b)

	# Apparition d'un gardien.
	b = _new_samples(0.7)
	_add_tone(b, 0.0, 0.65, 82.0, 58.0, 0.45, 4.0, 1, 0.05)
	_add_tone(b, 0.08, 0.5, 196.0, 196.0, 0.26, 5.0, 1, 0.02)
	_add_tone(b, 0.22, 0.48, 262.0, 247.0, 0.24, 5.0, 1, 0.02)
	_add_tone(b, 0.38, 0.32, 392.0, 370.0, 0.2, 7.0, 1, 0.02)
	_add_noise(b, 0.0, 0.2, 0.16, 14.0)
	_streams["boss_spawn"] = _to_wav(b)

	# Victoire sur un gardien.
	b = _new_samples(1.0)
	_add_tone(b, 0.0, 0.7, 140.0, 42.0, 0.6, 6.0)
	_add_noise(b, 0.0, 0.3, 0.36, 10.0)
	var notes := [392.0, 523.25, 659.25, 783.99, 1046.5]
	for i in notes.size():
		_add_tone(b, 0.08 + 0.09 * i, 0.55, notes[i], notes[i], 0.3, 7.0, 0, 0.005)
		_add_tone(b, 0.08 + 0.09 * i, 0.45, notes[i] * 2.0, notes[i] * 2.0, 0.1, 12.0)
	_streams["boss_defeat"] = _to_wav(b)

	# Ruée d'Aurore.
	b = _new_samples(0.85)
	var arp := [440.0, 554.37, 659.25, 880.0, 1108.73, 1318.51, 1760.0]
	for i in arp.size():
		_add_tone(b, 0.055 * i, 0.45, arp[i], arp[i], 0.28, 8.0, 0, 0.004)
		_add_tone(b, 0.055 * i, 0.3, arp[i] * 2.0, arp[i] * 2.0, 0.09, 13.0)
	_add_tone(b, 0.0, 0.75, 220.0, 1320.0, 0.13, 2.5, 0, 0.08)
	_streams["fever"] = _to_wav(b)

	# Achat.
	b = _new_samples(0.3)
	_add_tone(b, 0.0, 0.22, 523.25, 523.25, 0.34, 14.0)
	_add_tone(b, 0.07, 0.22, 783.99, 783.99, 0.34, 14.0)
	_add_tone(b, 0.07, 0.2, 1568.0, 1568.0, 0.1, 22.0)
	_streams["buy"] = _to_wav(b)

	# Clic d'interface.
	b = _new_samples(0.055)
	_add_tone(b, 0.0, 0.05, 620.0, 460.0, 0.36, 55.0, 0, 0.002)
	_add_noise(b, 0.0, 0.02, 0.1, 120.0)
	_streams["ui"] = _to_wav(b)

	# Refus.
	b = _new_samples(0.16)
	_add_tone(b, 0.0, 0.14, 170.0, 130.0, 0.28, 18.0, 2, 0.004)
	_streams["error"] = _to_wav(b)

	# Récompense réclamée.
	b = _new_samples(0.52)
	var claim_notes := [523.25, 659.25, 783.99, 1046.5, 1318.51]
	for i in claim_notes.size():
		_add_tone(b, 0.06 * i, 0.4, claim_notes[i], claim_notes[i], 0.3, 9.0, 0, 0.004)
		_add_tone(b, 0.06 * i, 0.3, claim_notes[i] * 2.0, claim_notes[i] * 2.0, 0.08, 14.0)
	_streams["claim"] = _to_wav(b)

	# Relique découverte.
	b = _new_samples(0.8)
	var rel_notes := [880.0, 1108.73, 1318.51, 1760.0, 2217.46, 2637.02]
	for i in rel_notes.size():
		_add_tone(b, 0.075 * i, 0.5, rel_notes[i], rel_notes[i], 0.20, 9.0, 0, 0.004)
	_add_tone(b, 0.0, 0.7, 220.0, 220.0, 0.18, 3.0, 1, 0.06)
	_streams["relic"] = _to_wav(b)

	# Sanctuaire débloqué.
	b = _new_samples(0.75)
	_add_tone(b, 0.0, 0.6, 146.83, 146.83, 0.3, 3.5, 1, 0.05)
	_add_tone(b, 0.0, 0.55, 220.0, 220.0, 0.24, 4.0, 1, 0.05)
	for i in [293.66, 440.0, 587.33, 880.0]:
		_add_tone(b, 0.12, 0.5, i, i, 0.2, 6.0, 0, 0.01)
	_streams["unlock"] = _to_wav(b)



func _build_prestige_samples() -> PackedFloat32Array:
	## Renaissance : nappe large et arpège montant (calculé hors du démarrage).
	var b := _new_samples(1.25)
	var pad_notes := [110.0, 164.81, 220.0, 329.63, 440.0, 659.25]
	for f in pad_notes:
		if _music_cancel:
			return PackedFloat32Array()
		_add_tone(b, 0.0, 1.2, f, f, 0.12, 2.0, 1, 0.18)
		_add_tone(b, 0.0, 1.1, f * 2.0, f * 2.0, 0.05, 3.0, 0, 0.2)
	for i in [523.25, 659.25, 783.99, 1046.5, 1318.51, 1567.98]:
		if _music_cancel:
			return PackedFloat32Array()
		_add_tone(b, 0.3 + 0.07 * (i - 523.25) / 100.0, 0.6, i, i, 0.12, 5.0, 0, 0.01)
	_add_tone(b, 0.0, 1.1, 90.0, 660.0, 0.12, 1.5, 0, 0.4)
	return b


func _build_music() -> AudioStreamWAV:
	return _to_wav(_build_music_samples(), true, MUSIC_RATE)


func _build_music_samples() -> PackedFloat32Array:
	## Boucle ambient de 8 secondes : quatre accords doux et un lent arpège.
	## Rendu à 11 025 Hz (large bande suffisante pour ces notes) avec oscillateurs récursifs.
	var rate := float(MUSIC_RATE)
	var buf := _new_samples(8.0, MUSIC_RATE)
	if _music_cancel:
		return PackedFloat32Array()
	buf.fill(0.0)
	# Fréquences alignées sur 0,125 Hz pour boucler proprement.
	var chords := [
		[110.0, 164.75, 220.0, 261.625, 329.625, 493.875],   # Am9
		[87.375, 130.75, 174.625, 220.0, 261.625, 329.625],  # Fmaj7
		[130.75, 196.0, 246.875, 293.625, 329.625, 392.0],   # Cmaj9
		[98.0, 196.0, 246.875, 293.625, 329.625, 440.0]      # G6
	]
	var chord_len := 2.0
	var n := int(chord_len * rate)
	var attack_f := 0.35 * rate
	var rel_start_f := (chord_len - 0.4) * rate
	var rel_len := 0.4 * rate
	var env_buf := PackedFloat32Array()
	env_buf.resize(n)
	for i in n:
		var e := 1.0
		var fi := float(i)
		if fi < attack_f:
			e = fi / attack_f
		if fi > rel_start_f:
			e = minf(e, float(n - i) / rel_len)
		env_buf[i] = maxf(0.0, e)
	var h_cos := cos(0.4)
	var h_sin := sin(0.4)
	var lfo_d := TAU * 0.25 / rate
	var lfo_cd := cos(lfo_d)
	var lfo_sd := sin(lfo_d)
	for c in 4:
		if _music_cancel:
			return PackedFloat32Array()
		var s0 := c * n
		var freqs: Array = chords[c]
		for f_i in freqs.size():
			var f: float = float(freqs[f_i])
			var k_amp := (0.075 if f_i < 3 else 0.05) * 0.9
			var d := TAU * f / rate
			var cd := cos(d)
			var sd := sin(d)
			var s := 0.0
			var co := 1.0
			var phi := float(f_i) * 0.9
			var ls := sin(phi)
			var lc := cos(phi)
			for i in n:
				if (i & 1023) == 0 and _music_cancel:
					return PackedFloat32Array()
				var harm := 2.0 * s * co * h_cos + (co * co - s * s) * h_sin
				var lfo := 0.86 + 0.14 * ls
				buf[s0 + i] += k_amp * lfo * (s + 0.18 * harm) * env_buf[i]
				var ns := s * cd + co * sd
				co = co * cd - s * sd
				s = ns
				var nls := ls * lfo_cd + lc * lfo_sd
				lc = lc * lfo_cd - ls * lfo_sd
				ls = nls
	# Lent arpège éthéré (notes courtes).
	var arp := [440.0, 523.25, 659.25, 783.99, 659.25, 587.33, 523.25, 493.88, 440.0, 523.25, 659.25, 880.0, 783.99, 659.25, 587.33, 523.25]
	for i in arp.size():
		if _music_cancel:
			return PackedFloat32Array()
		var t0 := 0.25 + 0.46 * i
		_add_tone(buf, t0, 0.75, arp[i], arp[i], 0.075, 5.2, 0, 0.012, MUSIC_RATE)
		_add_tone(buf, t0, 0.6, arp[i] * 2.0, arp[i] * 2.0, 0.022, 7.0, 0, 0.012, MUSIC_RATE)
	# Léger fondu interne aux extrémités pour éviter tout clic.
	var fade_n := int(0.01 * rate)
	var total := buf.size()
	for i in fade_n:
		var k := float(i) / float(fade_n)
		buf[i] *= k
		buf[total - 1 - i] *= k
	# Normalisation douce.
	var peak := 0.001
	for v in buf:
		peak = maxf(peak, absf(v))
	var gain := 0.72 / peak
	for i in total:
		buf[i] = clampf(buf[i] * gain, -0.95, 0.95)
	return buf
