class_name Desert
extends Wild
## Canyons between mesas, quicksand, fuel tanks in the open, and sandstorms that blind everyone.

var next_storm := 20.0


func _init() -> void:
	home = 2
	goal = "Take the desert"
	footprints = 0.4
	cooling = 0.75
	relief = 1.1
	sink = {QUICKSAND: 0.45}
	rubble_tones = ["#94704a", "#a98a62", "#6a4c34"]
	stone = "#94704a"
	dust = Color(0.42, 0.31, 0.18)
	look = {"base": "sand", "path": "sand", "haz": "mud", "base_a": "#a88a5c", "base_b": "#8f7148", "path_col": "#8f7148", "haz_col": "#5c452a"}


func _extra_height(p: Vector2) -> float:
	var n := heights_noise
	return pow(1.0 - absf(n.get_noise_2d(p.x * 0.7, p.y * 1.6)), 5.0) * 1.3


var heights_noise := FastNoiseLite.new()


func _build() -> void:
	next_storm = rng.randf_range(14, 24)
	heights_noise = noise(9, 40.0)
	var a := noise(1, 37.0)
	var c := noise(3, 23.0)
	_mark(func(p: Vector2) -> int: return QUICKSAND if c.get_noise_2dv(p) > 0.38 else SAFE)
	_ground()
	_each(6.6, func(p: Vector2) -> void:
		if a.get_noise_2dv(p) > 0.25 and hazard(p) == SAFE:
			var s := rng.randf_range(1.35, 1.85)
			_simple("mesa", p, 1.95 * s, 460, Props.named("mesa%d" % rng.randi_range(0, 3)), rng.randf() * TAU, Vector3(s, rng.randf_range(1.5, 3.4), s), 0.4)
		elif rng.randf() < 0.055:
			var s := rng.randf_range(0.9, 1.5)
			_simple("cactus", p, 0.6 * s, 10, Props.named("cactus%d" % rng.randi_range(0, 2)), rng.randf() * TAU, Vector3(s, s, s)))
	for i in 9:
		var p := Vector2(rng.randf_range(-80, 80), rng.randf_range(-80, 80))
		if is_free(p, 4.0) and hazard(p) == SAFE and clear_of(p, 4.0):
			_fuel(p)
	_tufts(1100, ["#c8a868", "#b89858", "#a88c50"], [QUICKSAND])
	_stones(900)
	_edge(["mesa0", "mesa1", "mesa2", "mesa3"], 2.0, 4.2)


func tick(delta: float, battle: Battle) -> void:
	var env := battle.environment
	if storm > 0.0:
		storm -= delta
		for i in 2:
			if randf() < delta * 40.0:
				var p := battle.look + Vector2(randf_range(-55, 40), randf_range(-34, 34))
				battle.fx.emit("dust", Vector3(p.x, randf_range(1, 9), p.y), Vector3(randf_range(14, 24), 0, randf_range(2, 6)), randf_range(2.0, 4.0), Color(0.42, 0.30, 0.17), 0.3, 0.0)
		if storm <= 0.0:
			next_storm = randf_range(30, 44)
			battle.message.emit("The sandstorm clears", 1.6)
	else:
		next_storm -= delta
		if next_storm <= 0.0 and battle.over <= 0.0:
			storm = 12.0
			battle.message.emit("Sandstorm: radar is blind", 2.4)
			Sfx.play("wind")
	var k := 1.0 - exp(-delta * 1.3)
	env.fog_density = lerpf(env.fog_density, 0.022 if storm > 0.0 else 0.003, k)
	env.fog_light_color = env.fog_light_color.lerp(Color(0.34, 0.22, 0.12) if storm > 0.0 else Color(0.16, 0.10, 0.07), k)
