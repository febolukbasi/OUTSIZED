extends Node
## Sound: pooled 3D one-shots, ambience, the resize silence, and music that grows with the player.

const STEMS := ["box", "pad", "pluck", "bass", "drums", "choir", "brass"]

var cache := {}
var pool: Array[AudioStreamPlayer3D] = []
var ui: AudioStreamPlayer
var stems := {}
var loops := {}
var lp: AudioEffectLowPassFilter
var intensity := 0.0       ## Spectacles raise this to bring in drums and brass.
var _duck := 0.0


func _ready() -> void:
	for b: String in ["World", "Music", "Sfx"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b)
		AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_send(AudioServer.get_bus_index("World"), "Sfx")
	# "World" is muffled during the breath before a WHOMP; the WHOMP itself plays on "Sfx".
	lp = AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 20500
	AudioServer.add_bus_effect(AudioServer.get_bus_index("World"), lp)
	for i in 28:
		var p := AudioStreamPlayer3D.new()
		p.bus = "World"
		add_child(p)
		pool.append(p)
	ui = AudioStreamPlayer.new()
	ui.bus = "Sfx"
	ui.max_polyphony = 6
	add_child(ui)
	for s: String in STEMS:
		stems[s] = _loop("mus_" + s, "Music")
	for s: String in ["wind", "rain", "city", "engine", "water"]:
		loops[s] = _loop(s, "World")
	Settings.apply()


func _loop(n: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var st := stream(n).duplicate() as AudioStreamOggVorbis
	st.loop = true
	p.stream = st
	p.bus = bus
	p.volume_db = -60
	add_child(p)
	p.play()
	return p


func stream(n: String) -> AudioStream:
	if not cache.has(n):
		cache[n] = load("res://assets/audio/%s.ogg" % n)
	return cache[n]


func play(n: String, pos: Vector3, vol := 0.0, pitch := 1.0, reach := 30.0, bus := "World") -> void:
	for p in pool:
		if not p.playing:
			p.stream = stream(n)
			p.global_position = pos
			p.volume_db = vol
			p.pitch_scale = clampf(pitch * randf_range(0.95, 1.05), 0.1, 4.0)
			p.unit_size = reach * 0.25
			p.max_distance = reach * 8.0
			p.bus = bus
			p.play()
			return


func click(n := "ui", vol := -8.0, pitch := 1.0) -> void:
	ui.stream = stream(n)
	ui.volume_db = vol
	ui.pitch_scale = pitch
	ui.play()


## Pull all world sound away for a moment.
func hush(sec: float) -> void:
	_duck = maxf(_duck, sec)


func _process(d: float) -> void:
	_duck = maxf(_duck - d, 0.0)
	var i := AudioServer.get_bus_index("World")
	lp.cutoff_hz = lerpf(lp.cutoff_hz, 260.0 if _duck > 0.0 else 20500.0, minf(1.0, d * (40.0 if _duck > 0.0 else 9.0)))
	AudioServer.set_bus_volume_db(i, lerpf(AudioServer.get_bus_volume_db(i), -26.0 if _duck > 0.0 else 0.0, minf(1.0, d * 30.0)))
	intensity = maxf(intensity - d * 0.12, 0.0)
	var s := 0.0
	var on := Game.me() != null
	if on:
		s = log(maxf(Game.me().sc(), 0.001)) / log(2.0)   # doublings from normal size
	var mix := {
		"box": clampf(-s * 0.5, 0, 1) if on else 0.7,
		"pad": clampf(1.0 + s * 0.35, 0, 1) * 0.6 if on else 0.6,
		"pluck": clampf(1.0 - absf(s) * 0.12, 0.0, 1.0) * 0.45,
		"bass": clampf(0.35 + s * 0.35 + intensity, 0, 1) if on else 0.0,
		"drums": clampf(s * 0.3 - 0.2 + intensity, 0, 1) if on else 0.0,
		"choir": clampf(s * 0.35 - 0.9 + intensity * 0.4, 0, 1) if on else 0.0,
		"brass": clampf(s * 0.3 - 0.7 + intensity * 0.7, 0, 1) if on else 0.0,
	}
	var duckm := 0.15 if _duck > 0.0 else 1.0
	for k: String in mix:
		_to(stems[k], mix[k] * duckm, d * 1.5 if _duck <= 0.0 else d * 30.0)


func ambient(k: String, level: float) -> void:
	_to(loops[k], level, get_process_delta_time() * 3.0)


func _to(p: AudioStreamPlayer, lin: float, w: float) -> void:
	p.volume_db = linear_to_db(maxf(lerpf(db_to_linear(p.volume_db), lin, minf(w, 1.0)), 0.0005))
