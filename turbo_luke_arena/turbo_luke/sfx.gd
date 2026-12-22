extends Node
## Placeholder sounds, generated in code so there are no audio files to manage.

const T = preload("tuning.gd")
const RATE := 22050
var bank := {}
var voices: Array[AudioStreamPlayer] = []
var engine := AudioStreamPlayer.new()
var jet := AudioStreamPlayer.new()
var next := 0
var muted := false
var level := 1.0

func _ready() -> void:
	for i in 14:
		var a := AudioStreamPlayer.new()
		add_child(a)
		voices.append(a)
	# name: [seconds, start Hz, end Hz, noise 0-1, decay, loudness]
	var recipes := {
		"boom": [0.9, 95.0, 28.0, 0.75, 5.0, 1.0], "whip": [0.14, 2400.0, 500.0, 0.7, 14.0, 0.55],
		"jump": [0.25, 180.0, 620.0, 0.1, 7.0, 0.5], "land": [0.18, 110.0, 50.0, 0.4, 14.0, 0.6],
		"sling": [0.4, 320.0, 1300.0, 0.2, 5.0, 0.55], "clang": [0.3, 420.0, 160.0, 0.45, 10.0, 0.8],
		"cutout": [0.9, 260.0, 30.0, 0.35, 2.5, 0.9], "relight": [0.45, 70.0, 420.0, 0.5, 4.0, 0.7],
		"ignite": [0.5, 140.0, 300.0, 0.85, 5.0, 0.7], "rev": [0.4, 90.0, 210.0, 0.25, 3.5, 0.45],
		"gem": [0.16, 1250.0, 1900.0, 0.0, 12.0, 0.3], "beep": [0.07, 1500.0, 1500.0, 0.0, 6.0, 0.35],
		"launch": [0.5, 700.0, 180.0, 0.7, 4.5, 0.5], "deflect": [0.3, 900.0, 2600.0, 0.15, 8.0, 0.7],
		"skid": [0.55, 1500.0, 500.0, 0.6, 4.0, 0.55], "swish": [0.22, 900.0, 300.0, 0.95, 10.0, 0.5], "bonk": [0.28, 330.0, 90.0, 0.35, 11.0, 0.95],
		"crumble": [0.8, 240.0, 50.0, 0.95, 4.5, 0.9], "creak": [0.18, 210.0, 330.0, 0.3, 8.0, 0.25],
		"gate": [1.2, 60.0, 240.0, 0.25, 1.5, 0.8], "warn": [0.12, 520.0, 520.0, 0.0, 4.0, 0.35]}
	for k in recipes:
		bank[k] = _make(recipes[k])
	engine.stream = _loop(55.0, 0.12)
	jet.stream = _loop(38.0, 0.9)
	for p in [engine, jet]:
		add_child(p)
		p.volume_db = -80
		p.play()

func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w

func _make(r: Array) -> AudioStreamWAV:
	var n := int(r[0] * RATE)
	var b := PackedByteArray()
	b.resize(n * 2)
	var ph := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		var hz := lerpf(r[1], r[2], t / r[0])
		ph += hz / RATE
		low = lerpf(low, randf_range(-1, 1), clampf(hz / 900.0, 0.12, 0.9))
		var s := lerpf(signf(fmod(ph, 1.0) - 0.5) * 0.5, low * 1.6, r[3])
		b.encode_s16(i * 2, int(clampf(s * exp(-t * r[4]) * r[5], -1, 1) * 30000.0))
	return _wav(b)

func _loop(hz: float, noise: float) -> AudioStreamWAV:
	var n := int(RATE / hz) * 40
	var b := PackedByteArray()
	b.resize(n * 2)
	var low := 0.0
	for i in n:
		var x := fmod(float(i) / int(RATE / hz), 1.0)
		low = lerpf(low, randf_range(-1, 1), 0.3)
		var edge := minf(1.0, minf(i, n - i) / 400.0)
		var s := lerpf((x * 2.0 - 1.0) * 0.6 + 0.3 * sin(x * TAU * 2.0), low * 1.4 * edge, noise)
		b.encode_s16(i * 2, int(clampf(s, -1, 1) * 24000.0))
	var w := _wav(b)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w

func _db(x: float) -> float:
	return -80.0 if muted else linear_to_db(maxf(0.0001, x * T.v.volume * level))

func play(k: String) -> void:
	var a := voices[next]
	next = (next + 1) % voices.size()
	a.stream = bank[k]
	a.pitch_scale = randf_range(0.93, 1.08)
	a.volume_db = _db(0.7)
	a.play()

func hum(speed: float, turbo: bool, alive: bool, roar := 0.0) -> void:
	engine.pitch_scale = clampf(0.6 + speed / 45.0, 0.3, 4.0)
	engine.volume_db = _db(0.16 if alive else 0.0)
	jet.pitch_scale = clampf(0.8 + speed / 90.0 + roar * 0.8, 0.3, 3.0)
	jet.volume_db = _db(0.0 if not alive else (0.42 + roar * 0.4 if turbo else 0.08))
