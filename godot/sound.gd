extends Node
## Geräusche ohne Audiodateien: Motor (Diesel), Fahrtwind, Regen, Hupe, Aufprall, Haltestellen-Gong.
## Der Motor wird laufend aus Sinus-Obertönen und Rauschen erzeugt (AudioStreamGenerator).

const RATE := 22050.0

var main
var engine: AudioStreamPlayer
var gen: AudioStreamGeneratorPlayback
var fx: AudioStreamPlayer
var horn_player: AudioStreamPlayer
var horn_wav: AudioStreamWAV
var crash_wav: AudioStreamWAV
var chime_wav: AudioStreamWAV
var whoosh_wav: AudioStreamWAV
var whoosh_player: AudioStreamPlayer
var boost_k := 0.0
var hiss_lp := 0.0
var hiss_lp2 := 0.0
var whooshes := 0
var super_wav: AudioStreamWAV
var super_player: AudioStreamPlayer
var phase := 0.0
var phase2 := 0.0
var rpm := 0.0
var load_k := 0.0
var noise_lp := 0.0
var rain_lp := 0.0
var stein_lp := 0.0
var stein_ph := 0.0
var volume := 0.8
var rng := RandomNumberGenerator.new()


func setup(m) -> void:
	main = m
	engine = AudioStreamPlayer.new()
	var g := AudioStreamGenerator.new()
	g.mix_rate = RATE
	g.buffer_length = 0.15
	engine.stream = g
	add_child(engine)
	engine.play()
	gen = engine.get_stream_playback()
	fx = AudioStreamPlayer.new()
	add_child(fx)
	horn_player = AudioStreamPlayer.new()
	add_child(horn_player)
	horn_wav = _make_horn()
	crash_wav = _make_crash()
	chime_wav = _make_chime()
	whoosh_wav = _make_whoosh()
	whoosh_player = AudioStreamPlayer.new()
	add_child(whoosh_player)
	super_wav = _make_super()
	super_player = AudioStreamPlayer.new()
	add_child(super_player)


## Vor dem Szenenabbau alle laufenden Tonquellen anhalten. Der Audiothread
## darf danach keine neuen Motor-Samples mehr aus dem Generator beziehen.
func shutdown() -> void:
	gen = null
	for player in [engine, fx, horn_player, whoosh_player, super_player]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null


func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	var db: float = linear_to_db(maxf(volume, 0.001))
	engine.volume_db = db - 4.0
	fx.volume_db = db
	horn_player.volume_db = db - 2.0
	whoosh_player.volume_db = db + 1.0
	super_player.volume_db = db - 1.0


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(RATE)
	var b := PackedByteArray()
	b.resize(samples.size() * 2)
	for i in range(samples.size()):
		b.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	w.data = b
	return w


func _make_horn() -> AudioStreamWAV:
	var n := int(RATE * 0.7)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in range(n):
		var t: float = float(i) / RATE
		var env: float = minf(1.0, t * 40.0) * minf(1.0, (0.7 - t) * 20.0)
		var a: float = sign(sin(TAU * 349.0 * t)) * 0.25 + sin(TAU * 349.0 * t) * 0.2
		var b: float = sign(sin(TAU * 440.0 * t)) * 0.2 + sin(TAU * 440.0 * t) * 0.15
		s[i] = (a + b) * env * 0.6
	return _wav(s)


func _make_crash() -> AudioStreamWAV:
	var n := int(RATE * 0.6)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in range(n):
		var t: float = float(i) / RATE
		var env: float = exp(-t * 7.0)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.35)
		var thump: float = sin(TAU * (60.0 - t * 40.0) * t) * exp(-t * 12.0)
		var clank: float = sin(TAU * 820.0 * t) * sin(TAU * 1310.0 * t) * exp(-t * 9.0)
		s[i] = (lp * 0.8 + thump * 0.9 + clank * 0.3) * env
	return _wav(s)


func _make_chime() -> AudioStreamWAV:
	var n := int(RATE * 1.1)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in range(n):
		var t: float = float(i) / RATE
		var a: float = sin(TAU * 784.0 * t) * exp(-t * 4.0)
		var t2: float = maxf(0.0, t - 0.32)
		var b: float = sin(TAU * 622.0 * t2) * exp(-t2 * 4.0) * (1.0 if t > 0.32 else 0.0)
		s[i] = (a + b) * 0.35
	return _wav(s)


## Nitro-Zündung: dumpfer Schlag, dann Rauschen, das nach oben zieht ("Wusch")
func _make_whoosh() -> AudioStreamWAV:
	var n := int(RATE * 1.3)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var ph := 0.0
	for i in range(n):
		var t: float = float(i) / RATE
		var nz: float = rng.randf_range(-1.0, 1.0)
		# Filter öffnet sich in 0,35 s und schließt sich danach langsam
		var cut: float = 0.04 + 0.5 * minf(1.0, t / 0.35) * exp(-maxf(0.0, t - 0.35) * 2.2)
		lp = lerpf(lp, nz, cut)
		lp2 = lerpf(lp2, lp, cut)
		var env: float = minf(1.0, t / 0.04) * exp(-t * 2.4)
		var band: float = (lp - lp2) * 2.2 + lp2 * 0.8
		ph += (70.0 - 35.0 * minf(1.0, t * 3.0)) / RATE
		var thump: float = sin(TAU * ph) * exp(-t * 9.0) * 0.9
		var crack: float = nz * exp(-t * 45.0) * 0.5
		s[i] = clampf(band * env * 1.3 + thump + crack, -1.0, 1.0) * 0.8
	return _wav(s)


## Extra-Turbo: schnell aufsteigende Töne über einem hellen Rauschen
func _make_super() -> AudioStreamWAV:
	var n := int(RATE * 0.9)
	var s := PackedFloat32Array()
	s.resize(n)
	var notes := [523.25, 659.25, 783.99, 1046.5]
	var lp := 0.0
	for i in range(n):
		var t: float = float(i) / RATE
		var k: int = mini(int(t / 0.07), notes.size() - 1)
		var tn: float = t - float(k) * 0.07
		var f: float = notes[k]
		var env: float = exp(-tn * (6.0 if k < notes.size() - 1 else 3.0))
		var tone: float = (sin(TAU * f * t) + 0.4 * sin(TAU * f * 2.0 * t)) * env * 0.35
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.5)
		var air: float = lp * exp(-t * 3.0) * 0.12
		s[i] = tone + air
	return _wav(s)


func super_turbo() -> void:
	super_player.stream = super_wav
	super_player.play()


func whoosh() -> void:
	whooshes += 1
	whoosh_player.stream = whoosh_wav
	whoosh_player.play()


func horn() -> void:
	if not horn_player.playing:
		horn_player.stream = horn_wav
		horn_player.play()


func crash(v: float) -> void:
	fx.stream = crash_wav
	fx.volume_db = linear_to_db(maxf(volume, 0.001)) + clampf(v / 10.0, 0.2, 1.0) * 3.0 - 3.0
	fx.play()


func chime() -> void:
	fx.stream = chime_wav
	fx.volume_db = linear_to_db(maxf(volume, 0.001)) - 2.0
	fx.play()


func update(dt: float, bus) -> void:
	if gen == null:
		return
	var playing: bool = main.state != main.ST_MENU
	var spd: float = absf(bus.speed)
	var gas: bool = bus.controlled and Input.is_action_pressed("gas")
	# Drehzahl: steigt mit Tempo, in "Gängen" (Sägezahn), Leerlauf 0,25
	var gear_v: float = fmod(spd, 9.0) / 9.0
	var target_rpm: float = 0.25 + 0.55 * gear_v + minf(spd / 45.0, 0.3)
	if bus.boost_on:
		target_rpm += 0.25
	rpm = lerpf(rpm, target_rpm, clampf(dt * 4.0, 0.0, 1.0))
	load_k = lerpf(load_k, 1.0 if gas else 0.35, clampf(dt * 5.0, 0.0, 1.0))
	var wet: float = main.gfx.wetness if main.gfx else 0.0
	boost_k = lerpf(boost_k, 1.0 if (bus.boost_on and playing) else 0.0, clampf(dt * 6.0, 0.0, 1.0))
	var hiss_a: float = 0.25 + 0.25 * clampf(spd / 40.0, 0.0, 1.0)
	var frames: int = gen.get_frames_available()
	var base_f: float = 32.0 + rpm * 70.0
	var vol: float = (0.32 + 0.25 * load_k) if playing else 0.0
	var wind: float = clampf(spd / 40.0, 0.0, 1.0) * 0.35 if playing else 0.0
	var stein: float = bus.rumpeln * 0.3 if playing else 0.0
	for i in range(frames):
		phase = fmod(phase + base_f / RATE, 1.0)
		phase2 = fmod(phase2 + base_f * 0.5 / RATE, 1.0)
		# Diesel: tiefe Grundschwingung, Obertöne, Pulsieren der Zylinder
		var s: float = sin(TAU * phase) * 0.5 + sin(TAU * phase * 2.0) * 0.25 * load_k + sin(TAU * phase * 3.0) * 0.12
		s += sin(TAU * phase2) * 0.35
		var pulse: float = 0.6 + 0.4 * sin(TAU * phase * 0.25)
		noise_lp = lerpf(noise_lp, rng.randf_range(-1.0, 1.0), 0.08 + 0.2 * wind)
		rain_lp = lerpf(rain_lp, rng.randf_range(-1.0, 1.0), 0.6)
		var v: float = s * pulse * vol * 0.5 + noise_lp * (wind + 0.05 * load_k) + rain_lp * wet * 0.07
		if stein > 0.001:
			# Kopfsteinpflaster: Schläge im Takt der Steine (alle 16 cm)
			stein_ph = fmod(stein_ph + spd / 0.16 / RATE, 1.0)
			stein_lp = lerpf(stein_lp, rng.randf_range(-1.0, 1.0), 0.22)
			var schlag: float = sin(PI * stein_ph)
			v += (stein_lp * (0.3 + 0.9 * schlag * schlag) + (schlag - 0.64) * 0.25) * stein
		if boost_k > 0.01:
			# Nitro: helles Zischen (Rauschen ohne tiefe Anteile)
			var nz: float = rng.randf_range(-1.0, 1.0)
			hiss_lp = lerpf(hiss_lp, nz, hiss_a)
			hiss_lp2 = lerpf(hiss_lp2, hiss_lp, 0.05)
			v += (hiss_lp - hiss_lp2) * boost_k * 0.22
		gen.push_frame(Vector2(v, v))
