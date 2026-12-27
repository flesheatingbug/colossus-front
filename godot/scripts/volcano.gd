class_name Volcano
extends Wild
## Lava rivers, ridges of basalt columns, and cones that throw burning rock at whoever is nearby.

var cones: Array[Obstacle] = []
var next_eruption := 8.0
var warned := false


func _init() -> void:
	home = 3
	goal = "Take the volcano"
	footprints = 0.35
	cooling = 0.85
	relief = 0.9
	sink = {LAVA: 0.9}
	rubble_tones = ["#4c4647", "#5d5555", "#393435"]
	stone = "#4c4647"
	dust = Color(0.13, 0.11, 0.11)
	look = {"base": "rock", "path": "basalt", "haz": "basalt", "base_a": "#484447", "base_b": "#5a504f", "path_col": "#3a3535", "haz_col": "#1a1414"}


func _build() -> void:
	next_eruption = rng.randf_range(6, 9)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var spots := [Vector3(side * rng.randf_range(24, 46), rng.randf_range(-16, 16), 17.0), Vector3(-side * rng.randf_range(36, 62), rng.randf_range(34, 58) * (1.0 if rng.randf() < 0.5 else -1.0), 10.5)]
	if has_base:
		# leave room for the fort beside the smaller cone
		spots[1].x = signf(spots[1].x) * maxf(absf(spots[1].x), 48.0)
	var a := noise(1, 46.0)
	var b := noise(2, 14.0)
	var c := noise(3, 38.0)
	_mark(func(p: Vector2) -> int:
		for s: Vector3 in spots:
			var d := p.distance_to(Vector2(s.x, s.y))
			if d < s.z + 5.0 + b.get_noise_2dv(p) * 5.0 and b.get_noise_2dv(p + Vector2(300, 0)) > -0.18:
				return LAVA
		return LAVA if absf(a.get_noise_2dv(p)) < 0.065 and b.get_noise_2dv(p) > -0.33 else SAFE)
	_ground()
	for s: Vector3 in spots:
		var k := s.z / 9.6
		var o := _simple("cone", Vector2(s.x, s.y), s.z, 1e9, Props.named("cone"), rng.randf() * TAU, Vector3(k, k * 0.95, k), 0.4)
		o.height = 11.4 * k * 0.95
		cones.append(o)
		var glow := OmniLight3D.new()
		glow.position = Vector3(s.x, o.height + 2.5, s.y)
		glow.light_color = Color(1.0, 0.32, 0.08)
		glow.light_energy = 14.0
		glow.omni_range = 26.0 * k * 0.7
		add_child(glow)
	_each(4.6, func(p: Vector2) -> void:
		if absf(c.get_noise_2dv(p)) < 0.058 and hazard(p) != LAVA and is_free(p, 4.0):
			var s := rng.randf_range(1.15, 1.9)
			_simple("basalt", p, 1.5 * s * 0.85, 120, Props.named("basalt%d" % rng.randi_range(0, 2)), rng.randf() * TAU, Vector3(s, s, s)))
	_lava_lights()
	_stones(800)
	_edge(["basalt0", "stone%s1" % stone, "basalt1", "stone%s2" % stone], 2.2, 4.4)


func _lava_lights() -> void:
	var placed: Array[Vector2] = []
	var most: int = [10, 24, 40][Settings.quality]
	for tries in 900:
		if placed.size() >= most:
			return
		var p := Vector2(rng.randf_range(-HALF.x, HALF.x), rng.randf_range(-HALF.y + 24, HALF.y - 24))
		if hazard(p) != LAVA or placed.any(func(q: Vector2) -> bool: return q.distance_to(p) < 13.0):
			continue
		placed.append(p)
		var l := OmniLight3D.new()
		l.position = on_ground(p, 1.6)
		l.light_color = Color(1.0, 0.30, 0.07)
		l.light_energy = 5.0
		l.omni_range = 15.0
		l.omni_attenuation = 1.2
		l.distance_fade_enabled = true
		l.distance_fade_begin = 95.0
		l.distance_fade_length = 25.0
		add_child(l)


func tick(delta: float, battle: Battle) -> void:
	for o in cones:
		if randf() < delta * 5.0:
			battle.fx.smoke(Vector3(o.pos.x + randf_range(-2, 2), o.height + 1.0, o.pos.y + randf_range(-2, 2)), 3.2, 0.09, 6.0)
		if randf() < delta * 7.0:
			battle.fx.sparks(Vector3(o.pos.x, o.height, o.pos.y), 2, 9.0)
	next_eruption -= delta
	if next_eruption > 0.0 or battle.over > 0.0:
		return
	next_eruption = randf_range(8, 13)
	var from: Obstacle = cones.pick_random()
	var top := Vector3(from.pos.x, from.height, from.pos.y)
	Sfx.at("erupt", top)
	battle.shake = minf(1.8, battle.shake + 0.9)
	battle.fx.boom(top + Vector3.UP * 4.5, 9.0)
	if not warned:
		warned = true
		battle.message.emit("Eruption: get clear of the red rings", 2.8)
	var living := battle.mechs.filter(func(m: Mech) -> bool: return m.alive)
	for i in 6:
		var m: Mech = living.pick_random()
		var at := (m.pos + Vector2(randf_range(-14, 14), randf_range(-14, 14))).clamp(-HALF + Vector2(4, 4), HALF - Vector2(4, 4))
		var time := randf_range(2.4, 3.8)
		battle.lob(top, at, time, {"kind": "lob", "splash": 6.5, "damage": 60.0, "rock": true}, -1, null)
		battle.fx.warn(on_ground(at, 0.35), 6.5, time)
