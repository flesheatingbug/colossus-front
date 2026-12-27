extends Node
## Sound effects with position, plus music that ducks under the biggest blasts.

const LEVEL := {"mg": 0.42, "ac": 0.75, "shot": 0.85, "pulse": 0.5, "flame": 0.34, "rail": 0.95, "srm": 0.55, "lrm": 0.6, "mortar": 0.85, "boom": 0.95, "bigboom": 1.15, "crumble": 0.9, "stomp": 0.5, "clang": 0.3, "hurt": 0.75, "kill": 1.1, "hot": 0.4, "ui": 0.25, "order": 0.28, "door": 0.75, "crack": 0.85, "erupt": 1.1, "wind": 0.55}
const DUCK := ["bigboom", "kill", "rail", "crumble", "erupt"]

var bank := {}
var last := {}
var players: Array[AudioStreamPlayer3D] = []
var flat: Array[AudioStreamPlayer] = []
var next_player := 0
var next_flat := 0
var song := AudioStreamPlayer.new()
var song_name := ""
var duck_time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var fx := AudioServer.get_bus_index("Effects")
	var room := AudioEffectReverb.new()
	room.room_size = 0.75
	room.damping = 0.6
	room.wet = 0.16
	room.predelay_msec = 40.0
	AudioServer.add_bus_effect(fx, room)
	var squash := AudioEffectCompressor.new()
	squash.threshold = -10.0
	squash.ratio = 5.0
	squash.attack_us = 3000.0
	squash.release_ms = 140.0
	AudioServer.add_bus_effect(fx, squash)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for sound: String in LEVEL:
		var list: Array[AudioStream] = []
		if ResourceLoader.exists("res://assets/sfx/%s.wav" % sound):
			list.append(load("res://assets/sfx/%s.wav" % sound))
		for i in range(1, 4):
			var path := "res://assets/sfx/%s_%d.wav" % [sound, i]
			if ResourceLoader.exists(path):
				list.append(load(path))
		bank[sound] = list
	for i in 28:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Effects"
		p.unit_size = 34.0
		p.max_distance = 260.0
		p.attenuation_filter_cutoff_hz = 3200.0
		p.attenuation_filter_db = -20.0
		p.panning_strength = 0.8
		add_child(p)
		players.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		flat.append(p)
	song.bus = "Music"
	song.volume_db = -5.0
	add_child(song)


func _process(delta: float) -> void:
	duck_time = maxf(0.0, duck_time - delta)
	var goal := -10.0 if duck_time > 0.0 else 0.0
	var bus := AudioServer.get_bus_index("Music")
	var now := AudioServer.get_bus_volume_db(bus)
	AudioServer.set_bus_volume_db(bus, lerpf(now, goal, 1.0 - exp(-delta * (30.0 if goal < now else 3.0))))


func set_enabled(effects: bool, music_on: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Effects"), not effects)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not music_on)


func _pick(sound: String, volume: float) -> AudioStream:
	var now := Time.get_ticks_msec()
	var gap := 90 if sound == "flame" else 45
	var list: Array = bank.get(sound, [])
	if list.is_empty() or volume <= 0.02 or now - int(last.get(sound, -999)) < gap:
		return null
	last[sound] = now
	if sound in DUCK and volume > 0.45:
		duck_time = 0.4
	return list.pick_random()


func at(sound: String, pos: Vector3, volume := 1.0) -> void:
	var stream := _pick(sound, volume)
	if stream == null:
		return
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = stream
	p.global_position = pos
	p.volume_db = linear_to_db(float(LEVEL[sound]) * volume)
	p.pitch_scale = randf_range(0.9, 1.09)
	p.play()


func play(sound: String, volume := 1.0) -> void:
	var stream := _pick(sound, volume)
	if stream == null:
		return
	var p := flat[next_flat]
	next_flat = (next_flat + 1) % flat.size()
	p.stream = stream
	p.volume_db = linear_to_db(float(LEVEL[sound]) * volume)
	p.play()


func music(track: String) -> void:
	if track == song_name:
		return
	song_name = track
	song.stream = load("res://assets/music/%s.ogg" % track)
	song.play()
