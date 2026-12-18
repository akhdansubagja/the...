class_name AudioManager
extends Node

const MIX_RATE: int = 22050
const POOL_SIZE: int = 10
const COOLDOWN_MSEC: int = 45

static var instance: AudioManager = null
static var _muted_state: bool = false

var muted: bool = false

var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _streams: Dictionary = {}
var _volumes_db: Dictionary = {}
var _last_played_msec: Dictionary = {}

func _enter_tree() -> void:
	instance = self

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	instance = self
	muted = muted or _muted_state
	_create_player_pool()
	_synthesize_all_sounds()

func _exit_tree() -> void:
	for player in _players:
		if is_instance_valid(player):
			if player.playing:
				player.stop()
			player.stream = null
	_players.clear()
	_streams.clear()
	if instance == self:
		instance = null

## Memainkan efek suara berdasarkan ID secara aman (tanpa error jika belum di-tree atau muted).
static func play_sfx(sound_id: String, pitch_jitter: float = 0.05, volume_offset_db: float = 0.0) -> void:
	if instance == null or not is_instance_valid(instance):
		return
	if instance.muted or not instance.is_inside_tree():
		return
	instance._play_internal(sound_id, pitch_jitter, volume_offset_db)

static func set_muted(value: bool) -> void:
	_muted_state = value
	if instance != null and is_instance_valid(instance):
		instance.muted = value
		if value:
			instance._stop_all_players()

static func is_muted() -> bool:
	if instance != null and is_instance_valid(instance):
		return instance.muted
	return _muted_state

func _create_player_pool() -> void:
	_players.clear()
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		player.bus = &"Master"
		add_child(player)
		_players.append(player)

func _stop_all_players() -> void:
	for player in _players:
		if is_instance_valid(player) and player.playing:
			player.stop()

func _play_internal(sound_id: String, pitch_jitter: float, volume_offset_db: float) -> void:
	if _players.is_empty() or not _streams.has(sound_id):
		return

	var now_msec: int = Time.get_ticks_msec()
	if _last_played_msec.has(sound_id):
		if now_msec - int(_last_played_msec[sound_id]) < COOLDOWN_MSEC:
			return
	_last_played_msec[sound_id] = now_msec

	var player: AudioStreamPlayer = null
	for candidate in _players:
		if is_instance_valid(candidate) and not candidate.playing:
			player = candidate
			break
	if player == null:
		player = _players[_next_player_idx]
		_next_player_idx = (_next_player_idx + 1) % _players.size()
	if not is_instance_valid(player):
		return

	player.stream = _streams[sound_id] as AudioStreamWAV
	player.volume_db = float(_volumes_db.get(sound_id, -4.0)) + volume_offset_db
	if pitch_jitter > 0.0:
		player.pitch_scale = randf_range(maxf(0.5, 1.0 - pitch_jitter), 1.0 + pitch_jitter)
	else:
		player.pitch_scale = 1.0
	player.play()

func _synthesize_all_sounds() -> void:
	_streams.clear()
	_volumes_db = {
		"slash": -5.0,
		"shoot": -6.5,
		"cannon": -3.5,
		"zap": -6.0,
		"hit": -8.5,
		"coin": -5.0,
		"build": -4.0,
		"upgrade": -3.5,
		"repair": -4.5,
		"sell": -5.0,
		"wave_start": -3.0,
		"boss": -2.5,
		"base_hit": -2.5,
		"game_over": -3.0,
		"ui_click": -8.0,
	}

	_streams["slash"] = _synth_sweep_noise(0.11, 960.0, 240.0, 0.32, 0.45, 0.45, 0.0, 0.0, 0.004, 2.2, 0.0, 11)
	_streams["shoot"] = _synth_sweep_noise(0.09, 780.0, 185.0, 0.62, 0.16, 0.35, 0.0, 0.0, 0.002, 2.5, 0.10, 22)
	_streams["cannon"] = _synth_sweep_noise(0.32, 145.0, 36.0, 0.68, 0.42, 0.12, 0.0, 0.0, 0.004, 1.8, 0.15, 33)
	_streams["zap"] = _synth_sweep_noise(0.12, 720.0, 1320.0, 0.52, 0.12, 0.60, 58.0, 260.0, 0.003, 1.7, 0.45, 44)
	_streams["hit"] = _synth_sweep_noise(0.075, 210.0, 75.0, 0.55, 0.20, 0.18, 0.0, 0.0, 0.002, 2.6, 0.0, 55)
	_streams["coin"] = _synth_notes([
		[0.0, 987.77, 987.77, 0.075, 0.45],
		[0.06, 1318.51, 1318.51, 0.17, 0.55],
	], "chime", 0.0, 66)
	_streams["build"] = _synth_notes([
		[0.0, 290.0, 165.0, 0.07, 0.52],
		[0.018, 460.0, 280.0, 0.08, 0.36],
	], "wood", 0.26, 77)
	_streams["upgrade"] = _synth_notes([
		[0.0, 523.25, 523.25, 0.12, 0.45],
		[0.09, 783.99, 783.99, 0.22, 0.55],
	], "chime", 0.0, 88)
	_streams["repair"] = _synth_notes([
		[0.0, 587.33, 620.0, 0.13, 0.42],
		[0.095, 880.0, 880.0, 0.20, 0.48],
	], "warm", 0.0, 99)
	_streams["sell"] = _synth_notes([
		[0.0, 1318.51, 1280.0, 0.08, 0.45],
		[0.065, 880.0, 860.0, 0.16, 0.45],
	], "chime", 0.0, 110)
	_streams["wave_start"] = _synth_notes([
		[0.0, 392.0, 392.0, 0.14, 0.48],
		[0.12, 587.33, 587.33, 0.28, 0.58],
	], "horn", 0.0, 121)
	_streams["boss"] = _synth_notes([
		[0.0, 110.0, 103.83, 0.52, 0.58],
		[0.0, 55.0, 51.91, 0.55, 0.32],
	], "horn", 0.0, 132)
	_streams["base_hit"] = _synth_sweep_noise(0.28, 155.0, 40.0, 0.72, 0.48, 0.15, 0.0, 0.0, 0.003, 1.9, 0.20, 143)
	_streams["game_over"] = _synth_notes([
		[0.0, 329.63, 326.0, 0.18, 0.45],
		[0.17, 293.66, 290.0, 0.18, 0.45],
		[0.34, 220.0, 210.0, 0.36, 0.52],
	], "warm", 0.0, 154)
	_streams["ui_click"] = _synth_sweep_noise(0.032, 920.0, 440.0, 0.42, 0.08, 0.35, 0.0, 0.0, 0.0015, 3.0, 0.0, 165)

func _synth_sweep_noise(
	duration: float,
	freq_start: float,
	freq_end: float,
	tone_amp: float,
	noise_amp: float,
	noise_lp: float,
	fm_rate: float,
	fm_depth: float,
	attack_sec: float,
	decay_pow: float,
	square_blend: float,
	seed_val: int
) -> AudioStreamWAV:
	var num_samples: int = maxi(1, roundi(duration * float(MIX_RATE)))
	var samples := PackedFloat32Array()
	samples.resize(num_samples)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var phase: float = 0.0
	var lp_state: float = 0.0
	var denom: float = float(maxi(1, num_samples - 1))

	for i in range(num_samples):
		var t_norm: float = float(i) / denom
		var t_sec: float = float(i) / float(MIX_RATE)
		var env: float = _envelope(t_sec, duration, attack_sec, decay_pow)
		var freq: float = freq_start * pow(maxf(0.05, freq_end / maxf(1.0, freq_start)), t_norm)
		if fm_rate > 0.0:
			freq += sin(TAU * fm_rate * t_sec) * fm_depth
		phase += TAU * maxf(20.0, freq) / float(MIX_RATE)

		var sine_val: float = sin(phase)
		var tone_val: float = sine_val
		if square_blend > 0.0:
			var saturated: float = clampf(sine_val * 3.0, -1.0, 1.0)
			tone_val = lerpf(sine_val, saturated, square_blend)

		var raw_noise: float = rng.randf_range(-1.0, 1.0)
		lp_state = lerpf(lp_state, raw_noise, clampf(noise_lp, 0.02, 1.0))
		samples[i] = (tone_val * tone_amp + lp_state * noise_amp) * env

	return _make_wav_from_samples(samples)

func _synth_notes(notes: Array, timbre: String, tap_amp: float, seed_val: int) -> AudioStreamWAV:
	var total_duration: float = 0.05
	for entry in notes:
		var start_t: float = float(entry[0])
		var dur_t: float = float(entry[3])
		total_duration = maxf(total_duration, start_t + dur_t)

	var num_samples: int = maxi(1, roundi(total_duration * float(MIX_RATE)))
	var samples := PackedFloat32Array()
	samples.resize(num_samples)

	var attack_sec: float = 0.004
	var decay_pow: float = 2.0
	match timbre:
		"warm":
			attack_sec = 0.012
			decay_pow = 1.5
		"horn":
			attack_sec = 0.025
			decay_pow = 1.3
		"wood":
			attack_sec = 0.002
			decay_pow = 2.8

	for entry in notes:
		var start_sec: float = float(entry[0])
		var f_start: float = float(entry[1])
		var f_end: float = float(entry[2])
		var dur_sec: float = float(entry[3])
		var amp: float = float(entry[4])

		var start_idx: int = clampi(roundi(start_sec * float(MIX_RATE)), 0, num_samples - 1)
		var note_samples: int = maxi(1, roundi(dur_sec * float(MIX_RATE)))
		var note_denom: float = float(maxi(1, note_samples - 1))
		var phase: float = 0.0

		for j in range(note_samples):
			var idx: int = start_idx + j
			if idx >= num_samples:
				break
			var u: float = float(j) / note_denom
			var t_note: float = float(j) / float(MIX_RATE)
			var freq: float = lerpf(f_start, f_end, u)
			phase += TAU * maxf(20.0, freq) / float(MIX_RATE)

			var wave: float = 0.0
			match timbre:
				"warm":
					wave = sin(phase) * 0.80 + sin(phase * 2.0) * 0.14 + sin(phase * 0.5) * 0.06
				"horn":
					wave = sin(phase) * 0.60 + sin(phase * 2.0) * 0.26 + sin(phase * 3.0) * 0.10 + sin(phase * 4.0) * 0.04
				"wood":
					wave = sin(phase) * 0.75 + sin(phase * 2.35) * 0.25
				_:
					wave = sin(phase) * 0.78 + sin(phase * 2.0) * 0.18 + sin(phase * 3.0) * 0.04

			var env: float = _envelope(t_note, dur_sec, attack_sec, decay_pow)
			samples[idx] += wave * amp * env

	if tap_amp > 0.0:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_val
		var tap_len: int = mini(num_samples, roundi(0.012 * float(MIX_RATE)))
		var lp: float = 0.0
		for i in range(tap_len):
			lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.35)
			var env: float = pow(1.0 - float(i) / float(maxi(1, tap_len)), 2.5)
			samples[i] += lp * tap_amp * env

	return _make_wav_from_samples(samples)

func _envelope(t_sec: float, duration: float, attack_sec: float, decay_pow: float) -> float:
	if duration <= 0.0 or t_sec < 0.0 or t_sec > duration:
		return 0.0
	var atk: float = clampf(t_sec / maxf(0.001, attack_sec), 0.0, 1.0)
	var rem: float = clampf(1.0 - (t_sec / duration), 0.0, 1.0)
	return atk * pow(rem, decay_pow)

func _make_wav_from_samples(samples: PackedFloat32Array) -> AudioStreamWAV:
	var count: int = samples.size()
	var peak: float = 0.0
	for s in samples:
		peak = maxf(peak, absf(s))
	var norm: float = 0.90 / peak if peak > 0.90 else 1.0

	var edge_fade: int = mini(44, count / 4)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)

	for i in range(count):
		var fade: float = 1.0
		if edge_fade > 0:
			if i < edge_fade:
				fade = float(i) / float(edge_fade)
			elif i >= count - edge_fade:
				fade = float(count - 1 - i) / float(edge_fade)
		var s16: int = clampi(roundi(samples[i] * norm * fade * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, s16)

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream
