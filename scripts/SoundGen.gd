class_name SoundGen
extends Node

## Pure GDScript procedural billiard audio synthesizer.
## Generates crisp phenolic ball clacks, leather cue hits, cushion thuds,
## hollow pocket drops, foul buzz, and victory chime at startup.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 12

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0

var _snd_ball: AudioStreamWAV
var _snd_cue: AudioStreamWAV
var _snd_cushion: AudioStreamWAV
var _snd_pocket: AudioStreamWAV
var _snd_foul: AudioStreamWAV
var _snd_win: AudioStreamWAV
var _snd_whoosh: AudioStreamWAV
var _snd_bonk: AudioStreamWAV
var _snd_parry: AudioStreamWAV
var _snd_ko: AudioStreamWAV
var _snd_chalk: AudioStreamWAV
var _snd_miscue: AudioStreamWAV
var _snd_roar: AudioStreamWAV
var _snd_purr: AudioStreamWAV
var _snd_powerup: AudioStreamWAV
var _snd_jump: AudioStreamWAV
var _snd_land: AudioStreamWAV
var _snd_vape_inhale: AudioStreamWAV
var _snd_vape_exhale: AudioStreamWAV
var _snd_case_tick: AudioStreamWAV
var _snd_case_open: AudioStreamWAV
var _snd_case_drop: AudioStreamWAV
var _snd_case_gold: AudioStreamWAV
var _snd_phone_pop: AudioStreamWAV
var _snd_slot_pull: AudioStreamWAV
var _snd_slot_win: AudioStreamWAV
var _snd_match_chime: AudioStreamWAV
var _snd_pee_splash: AudioStreamWAV
var _snd_toilet_flush: AudioStreamWAV

var _last_ball_sound_ms: int = 0
var muted: bool = false

func _ready() -> void:
	for _i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

	_snd_ball = _gen_ball_clack()
	_snd_cue = _gen_cue_hit()
	_snd_cushion = _gen_cushion_thud()
	_snd_pocket = _gen_pocket_drop()
	_snd_foul = _gen_foul_tone()
	_snd_win = _gen_win_chime()
	_snd_whoosh = _gen_whoosh()
	_snd_bonk = _gen_bonk()
	_snd_parry = _gen_parry()
	_snd_ko = _gen_ko()
	_snd_chalk = _gen_chalk_rub()
	_snd_miscue = _gen_miscue()
	_snd_roar = _gen_tiger_roar()
	_snd_purr = _gen_tiger_purr()
	_snd_powerup = _gen_powerup_chime()
	_snd_jump = _gen_jump()
	_snd_land = _gen_land()
	_snd_vape_inhale = _gen_vape_inhale()
	_snd_vape_exhale = _gen_vape_exhale()
	_snd_case_tick = _gen_case_tick()
	_snd_case_open = _gen_case_open()
	_snd_case_drop = _gen_case_drop()
	_snd_case_gold = _gen_case_gold()
	_snd_phone_pop = _gen_phone_pop()
	_snd_slot_pull = _gen_slot_pull()
	_snd_slot_win = _gen_slot_win()
	_snd_match_chime = _gen_match_chime()
	_snd_pee_splash = _gen_pee_splash()
	_snd_toilet_flush = _gen_toilet_flush()

func play_event(event_type: String, intensity: float = 0.8) -> void:
	if muted:
		return
	var now_ms := Time.get_ticks_msec()
	match event_type:
		"ball":
			# Subtle throttle on dense break collisions to avoid clipping
			if now_ms - _last_ball_sound_ms < 14:
				return
			_last_ball_sound_ms = now_ms
			var pitch: float = randf_range(0.94, 1.08) + intensity * 0.05
			_play_stream(_snd_ball, linear_to_db(clampf(intensity * 0.85, 0.05, 0.9)), pitch)
		"cue":
			_play_stream(_snd_cue, linear_to_db(clampf(intensity * 0.85 + 0.1, 0.12, 0.95)), randf_range(0.96, 1.04))
		"cushion":
			_play_stream(_snd_cushion, linear_to_db(clampf(intensity * 0.72, 0.08, 0.78)), randf_range(0.92, 1.06))
		"pocket":
			_play_stream(_snd_pocket, linear_to_db(clampf(intensity * 0.82, 0.3, 0.88)), randf_range(0.94, 1.05))
		"foul":
			_play_stream(_snd_foul, -8.0, 1.0)
		"win":
			_play_stream(_snd_win, -6.0, 1.0)
		"whoosh":
			_play_stream(_snd_whoosh, -7.0, randf_range(0.92, 1.12))
		"bonk":
			_play_stream(_snd_bonk, -2.5, randf_range(0.90, 1.14))
		"parry":
			_play_stream(_snd_parry, -3.5, randf_range(0.95, 1.12))
		"ko":
			_play_stream(_snd_ko, -3.0, 1.0)
		"chalk":
			_play_stream(_snd_chalk, -6.5, randf_range(0.94, 1.06))
		"miscue":
			_play_stream(_snd_miscue, -3.5, randf_range(0.95, 1.08))
		"roar":
			_play_stream(_snd_roar, -3.0, randf_range(0.92, 1.05))
		"purr":
			_play_stream(_snd_purr, -6.0, randf_range(0.95, 1.05))
		"powerup":
			_play_stream(_snd_powerup, -5.0, randf_range(0.96, 1.04))
		"jump":
			_play_stream(_snd_jump, -10.0, randf_range(0.95, 1.08))
		"land":
			_play_stream(_snd_land, -10.5, randf_range(0.92, 1.08))
		"vape_inhale":
			_play_stream(_snd_vape_inhale, -6.5, randf_range(0.96, 1.05))
		"vape_exhale":
			_play_stream(_snd_vape_exhale, -5.5, randf_range(0.94, 1.06))
		"case_tick":
			_play_stream(_snd_case_tick, -7.5, randf_range(0.97, 1.04))
		"case_open":
			_play_stream(_snd_case_open, -6.0, 1.0)
		"case_drop":
			_play_stream(_snd_case_drop, -5.0, 1.0)
		"case_gold":
			_play_stream(_snd_case_gold, -2.5, 1.0)
		"phone_pop":
			_play_stream(_snd_phone_pop, -8.5, randf_range(0.96, 1.05))
		"slot_pull":
			_play_stream(_snd_slot_pull, -5.0, randf_range(0.95, 1.05))
		"slot_win":
			_play_stream(_snd_slot_win, -3.5, 1.0)
		"match_chime":
			_play_stream(_snd_match_chime, -4.5, 1.0)
		"pee_splash":
			_play_stream(_snd_pee_splash, linear_to_db(clampf(intensity * 0.45, 0.08, 0.55)), randf_range(0.88, 1.24))
		"toilet_flush":
			_play_stream(_snd_toilet_flush, -4.0, 1.0)

func _play_stream(stream: AudioStreamWAV, vol_db: float, pitch: float) -> void:
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	p.stream = stream
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()

func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32767, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

func _gen_ball_clack() -> AudioStreamWAV:
	# Authentic crisp phenolic resin clack (very sharp transient + high ceramic partials)
	var dur: float = 0.075
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env_click: float = exp(-t * 210.0)
		var env_ring: float = exp(-t * 78.0)
		var s: float = (
			sin(TAU * 2350.0 * t) * 0.42 +
			sin(TAU * 3890.0 * t) * 0.30 +
			sin(TAU * 5620.0 * t) * 0.18
		) * env_ring
		s += rng.randf_range(-1.0, 1.0) * 0.45 * env_click
		s += sin(TAU * 980.0 * t) * 0.16 * env_click
		buf[i] = clampf(s * 0.92, -1.0, 1.0)
	return _make_wav(buf)

func _gen_cue_hit() -> AudioStreamWAV:
	# Chalked leather tip striking cue ball
	var dur: float = 0.09
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = sin(TAU * 320.0 * t) * 0.45 * exp(-t * 65.0)
		s += sin(TAU * 1420.0 * t) * 0.35 * exp(-t * 140.0)
		s += rng.randf_range(-1.0, 1.0) * 0.30 * exp(-t * 240.0)
		buf[i] = clampf(s * 0.95, -1.0, 1.0)
	return _make_wav(buf)

func _gen_cushion_thud() -> AudioStreamWAV:
	# Warm rubber/wood rail rebound thud
	var dur: float = 0.13
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = sin(TAU * 118.0 * t) * 0.62 * exp(-t * 34.0)
		s += sin(TAU * 215.0 * t) * 0.28 * exp(-t * 52.0)
		s += sin(TAU * 420.0 * t) * 0.10 * exp(-t * 90.0)
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_pocket_drop() -> AudioStreamWAV:
	# Hollow leather cup rattle with double-bounce tail
	var dur: float = 0.28
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 109
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		# Initial drop thump
		s += (sin(TAU * 165.0 * t) * 0.55 + rng.randf_range(-0.2, 0.2)) * exp(-t * 32.0)
		# Second cup rattle at 75ms
		if t > 0.075:
			var t2: float = t - 0.075
			s += (sin(TAU * 290.0 * t2) * 0.38 + sin(TAU * 520.0 * t2) * 0.18) * exp(-t2 * 48.0)
		# Third soft settle at 155ms
		if t > 0.155:
			var t3: float = t - 0.155
			s += sin(TAU * 230.0 * t3) * 0.22 * exp(-t3 * 55.0)
		buf[i] = clampf(s * 0.85, -1.0, 1.0)
	return _make_wav(buf)

func _gen_foul_tone() -> AudioStreamWAV:
	var dur: float = 0.26
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = lerpf(240.0, 175.0, t / dur)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0)) * exp(-t * 3.0)
		buf[i] = clampf((sin(TAU * freq * t) * 0.65 + sin(TAU * freq * 1.5 * t) * 0.2) * env * 0.7, -1.0, 1.0)
	return _make_wav(buf)

func _gen_win_chime() -> AudioStreamWAV:
	var dur: float = 0.65
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k in range(notes.size()):
			var start_t: float = float(k) * 0.08
			if t >= start_t:
				var dt: float = t - start_t
				s += sin(TAU * notes[k] * dt) * exp(-dt * 5.2) * 0.28
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_whoosh() -> AudioStreamWAV:
	var dur: float = 0.19
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 313
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		var noise: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.18 + 0.25 * env)
		var tone: float = sin(TAU * lerpf(160.0, 420.0, env) * t) * 0.15
		buf[i] = clampf((lp * 0.78 + tone) * env, -1.0, 1.0)
	return _make_wav(buf)

func _gen_bonk() -> AudioStreamWAV:
	# Juicy hollow wooden cue BONK!
	var dur: float = 0.22
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = lerpf(420.0, 155.0, clampf(t * 7.5, 0.0, 1.0))
		var s: float = sin(TAU * freq * t) * 0.72 * exp(-t * 20.0)
		s += sin(TAU * freq * 2.1 * t) * 0.32 * exp(-t * 38.0)
		s += rng.randf_range(-1.0, 1.0) * 0.35 * exp(-t * 140.0)
		buf[i] = clampf(s * 0.95, -1.0, 1.0)
	return _make_wav(buf)

func _gen_parry() -> AudioStreamWAV:
	# Crisp wood-on-wood cue clash parry!
	var dur: float = 0.15
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = (
			sin(TAU * 1120.0 * t) * 0.45 +
			sin(TAU * 1840.0 * t) * 0.35 +
			sin(TAU * 2960.0 * t) * 0.22
		) * exp(-t * 42.0)
		s += rng.randf_range(-1.0, 1.0) * 0.40 * exp(-t * 180.0)
		buf[i] = clampf(s * 0.92, -1.0, 1.0)
	return _make_wav(buf)

func _gen_ko() -> AudioStreamWAV:
	# Dramatic boxing-bell / comic knockdown gong!
	var dur: float = 0.85
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = (
			sin(TAU * 660.0 * t) * 0.45 +
			sin(TAU * 1335.0 * t) * 0.26 +
			sin(TAU * 2010.0 * t) * 0.14 +
			sin(TAU * 110.0 * t) * 0.30 * exp(-t * 5.0)
		) * exp(-t * 2.8)
		buf[i] = clampf(s * 0.9, -1.0, 1.0)
	return _make_wav(buf)

func _gen_chalk_rub() -> AudioStreamWAV:
	# Authentic dry powdery scrape-scrape-scrape of blue chalk cube on leather cue tip
	var dur: float = 0.72
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 811
	var hp_prev: float = 0.0
	var bp_state: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		# 4 brisk circular rubbing strokes
		var stroke_env: float = pow(maxf(0.0, sin(t * PI * 4.0 / dur)), 0.65)
		var white: float = rng.randf_range(-1.0, 1.0)
		var hp: float = white - hp_prev * 0.62
		hp_prev = white
		bp_state = lerpf(bp_state, hp, 0.36)
		var grit: float = (bp_state * 0.75 + sin(TAU * 1650.0 * t) * 0.08 * white) * stroke_env
		buf[i] = clampf(grit * 0.68, -1.0, 1.0)
	return _make_wav(buf)

func _gen_miscue() -> AudioStreamWAV:
	# Sharp metallic/woody cue-tip slip clack!
	var dur: float = 0.14
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = sin(TAU * lerpf(2800.0, 920.0, clampf(t * 14.0, 0.0, 1.0)) * t) * 0.55 * exp(-t * 48.0)
		s += rng.randf_range(-1.0, 1.0) * 0.55 * exp(-t * 130.0)
		buf[i] = clampf(s * 0.92, -1.0, 1.0)
	return _make_wav(buf)

func _gen_tiger_roar() -> AudioStreamWAV:
	# Deep fierce modulated feline tiger roar!
	var dur: float = 0.95
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var frac: float = t / dur
		var env: float = sin(PI * pow(frac, 0.55)) * exp(-frac * 1.1)
		var pitch: float = lerpf(138.0, 68.0, frac) + sin(TAU * 28.0 * t) * 14.0
		var growl: float = sin(TAU * pitch * t) * 0.45 + sin(TAU * pitch * 2.02 * t) * 0.28 + sin(TAU * pitch * 3.1 * t) * 0.16
		var rasp: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, rasp, 0.16 + 0.22 * env)
		var raw: float = tanh((growl + lp * 0.65) * 1.8) * env
		buf[i] = clampf(raw * 0.88, -1.0, 1.0)
	return _make_wav(buf)

func _gen_tiger_purr() -> AudioStreamWAV:
	# Warm happy rumbling tiger purr!
	var dur: float = 0.65
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		var pulse: float = 0.55 + 0.45 * sin(TAU * 24.0 * t)
		var s: float = (sin(TAU * 62.0 * t) * 0.55 + sin(TAU * 124.0 * t) * 0.25) * pulse * env
		buf[i] = clampf(s * 0.85, -1.0, 1.0)
	return _make_wav(buf)

func _gen_powerup_chime() -> AudioStreamWAV:
	# Chinese pentatonic jade bell arpeggio (D5, E5, G5, A5, D6)
	var dur: float = 0.62
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes: Array[float] = [587.33, 659.25, 783.99, 880.0, 1174.66]
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k in range(notes.size()):
			var st: float = float(k) * 0.065
			if t >= st:
				var dt: float = t - st
				s += (sin(TAU * notes[k] * dt) * 0.24 + sin(TAU * notes[k] * 2.0 * dt) * 0.08) * exp(-dt * 6.5)
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_jump() -> AudioStreamWAV:
	var dur: float = 0.14
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = lerpf(120.0, 260.0, t / dur)
		buf[i] = clampf(sin(TAU * freq * t) * sin(PI * t / dur) * 0.45, -1.0, 1.0)
	return _make_wav(buf)

func _gen_land() -> AudioStreamWAV:
	var dur: float = 0.12
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = sin(TAU * lerpf(115.0, 58.0, t / dur) * t) * 0.55 * exp(-t * 32.0)
		s += rng.randf_range(-0.25, 0.25) * exp(-t * 85.0)
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_vape_inhale() -> AudioStreamWAV:
	# Authentic e-cig coil sizzle/crackle + smooth air draw
	var dur: float = 0.58
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.16)
		var hp: float = white - hp_prev * 0.85
		hp_prev = white
		# Tiny micro-pops from hot vaporizer coil
		var pop: float = 0.0
		if rng.randf() < 0.008:
			pop = rng.randf_range(-0.85, 0.85)
		var s: float = (lp * 0.42 + hp * 0.26 + pop * 0.35) * env
		buf[i] = clampf(s * 0.88, -1.0, 1.0)
	return _make_wav(buf)

func _gen_vape_exhale() -> AudioStreamWAV:
	# Warm airy cloud exhale whoosh
	var dur: float = 0.72
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var frac: float = clampf(t / dur, 0.0, 1.0)
		var env: float = pow(sin(PI * frac), 0.7) * exp(-frac * 0.9)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, lerpf(0.24, 0.07, frac))
		buf[i] = clampf(lp * env * 0.92, -1.0, 1.0)
	return _make_wav(buf)

func _gen_case_tick() -> AudioStreamWAV:
	# Crisp CS:GO roulette slot tick!
	var dur: float = 0.032
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 901
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = sin(TAU * 1850.0 * t) * 0.55 * exp(-t * 190.0)
		s += sin(TAU * 3400.0 * t) * 0.30 * exp(-t * 260.0)
		s += rng.randf_range(-0.35, 0.35) * exp(-t * 340.0)
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_case_open() -> AudioStreamWAV:
	# Metallic CS:GO case latch unlock clack + low mechanical thump
	var dur: float = 0.22
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 902
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = sin(TAU * 180.0 * t) * 0.48 * exp(-t * 36.0)
		s += sin(TAU * 1240.0 * t) * 0.34 * exp(-t * 90.0)
		if t > 0.065:
			var dt: float = t - 0.065
			s += (sin(TAU * 2480.0 * dt) * 0.35 + rng.randf_range(-0.25, 0.25)) * exp(-dt * 110.0)
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_case_drop() -> AudioStreamWAV:
	# Clean modern reveal chime (Blue / Purple / Pink skin)
	var dur: float = 0.55
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes: Array[float] = [523.25, 659.25, 783.99]
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k in range(notes.size()):
			var st: float = float(k) * 0.055
			if t >= st:
				var dt: float = t - st
				s += (sin(TAU * notes[k] * dt) * 0.30 + sin(TAU * notes[k] * 2.0 * dt) * 0.10) * exp(-dt * 6.5)
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_case_gold() -> AudioStreamWAV:
	# Epic golden knife / covert reveal fanfare!
	var dur: float = 1.15
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.50, 1318.51, 1567.98]
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = sin(TAU * 130.81 * t) * 0.25 * exp(-t * 2.4)
		for k in range(notes.size()):
			var st: float = float(k) * 0.068
			if t >= st:
				var dt: float = t - st
				var shimmer: float = 1.0 + 0.08 * sin(TAU * 9.0 * dt)
				s += (sin(TAU * notes[k] * dt) * 0.22 + sin(TAU * notes[k] * 2.0 * dt) * 0.08) * exp(-dt * 3.8) * shimmer
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_phone_pop() -> AudioStreamWAV:
	var dur: float = 0.065
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = lerpf(580.0, 960.0, t / dur)
		buf[i] = clampf(sin(TAU * freq * t) * sin(PI * t / dur) * 0.42, -1.0, 1.0)
	return _make_wav(buf)

func _gen_slot_pull() -> AudioStreamWAV:
	var dur: float = 0.24
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = lerpf(320.0, 140.0, t / dur)
		var s: float = sin(TAU * freq * t) * 0.42 * exp(-t * 16.0)
		if t > 0.14:
			var dt: float = t - 0.14
			s += sin(TAU * 1680.0 * dt) * 0.48 * exp(-dt * 95.0)
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_slot_win() -> AudioStreamWAV:
	# Classic casino coin cascade arpeggio!
	var dur: float = 0.92
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes: Array[float] = [659.25, 783.99, 987.77, 1318.51, 1567.98, 1975.53]
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k in range(notes.size()):
			var st: float = float(k) * 0.075
			if t >= st:
				var dt: float = t - st
				s += (sin(TAU * notes[k] * dt) * 0.26 + sin(TAU * notes[k] * 2.5 * dt) * 0.10) * exp(-dt * 5.2)
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_match_chime() -> AudioStreamWAV:
	# Bright romantic dating-app "It's a Match!" double chord ding!
	var dur: float = 0.65
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes: Array[float] = [587.33, 880.0, 1174.66, 1479.98]
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var s: float = 0.0
		for k in range(notes.size()):
			var st: float = float(k) * 0.055
			if t >= st:
				var dt: float = t - st
				s += sin(TAU * notes[k] * dt) * 0.28 * exp(-dt * 6.0)
		buf[i] = clampf(s, -1.0, 1.0)
	return _make_wav(buf)

func _gen_pee_splash() -> AudioStreamWAV:
	# Crisp water droplet splash against porcelain
	var dur: float = 0.11
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 612
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * clampf(t / dur, 0.0, 1.0))
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.34)
		var bubble: float = sin(TAU * lerpf(640.0, 1420.0, t / dur) * t) * 0.22
		buf[i] = clampf((lp * 0.68 + bubble) * env, -1.0, 1.0)
	return _make_wav(buf)

func _gen_toilet_flush() -> AudioStreamWAV:
	# Swirling water flush whoosh!
	var dur: float = 1.35
	var n: int = int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var frac: float = clampf(t / dur, 0.0, 1.0)
		var env: float = sin(PI * pow(frac, 0.65))
		var swirl: float = 0.72 + 0.28 * sin(TAU * 4.5 * t)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, lerpf(0.26, 0.09, frac))
		var hum: float = sin(TAU * lerpf(210.0, 110.0, frac) * t) * 0.14
		buf[i] = clampf((lp * 0.85 + hum) * env * swirl, -1.0, 1.0)
	return _make_wav(buf)
