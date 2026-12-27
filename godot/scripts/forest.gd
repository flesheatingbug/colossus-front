class_name Forest
extends Wild
## Winding trails between close-packed firs. Small machines squeeze through, heavy ones trample, fire spreads.


func _init() -> void:
	home = 1
	goal = "Take the forest"
	hides_from_radar = true
	footprints = 0.5
	relief = 0.7
	sink = {BOG: 0.4}
	rubble_tones = ["#6e5b44", "#77756a", "#4c3d2c"]
	stone = "#77756a"
	dust = Color(0.20, 0.17, 0.12)
	look = {"base": "grass", "path": "dirt", "haz": "mud", "base_a": "#4a5a24", "base_b": "#5c5a2a", "path_col": "#5a452c", "haz_col": "#3a3420"}


func _build() -> void:
	var a := noise(1, 44.0)
	var b := noise(2, 27.0)
	var c := noise(3, 25.0)
	var trail := func(p: Vector2) -> bool: return absf(a.get_noise_2dv(p)) < 0.075 or b.get_noise_2dv(p) > 0.36
	_mark(func(p: Vector2) -> int: return BOG if c.get_noise_2dv(p) < -0.44 else (TRAIL if trail.call(p) else SAFE))
	_ground()
	_each(5.3, func(p: Vector2) -> void:
		if not trail.call(p) and c.get_noise_2dv(p) > -0.40 and rng.randf() < 0.93:
			_tree(p, 1.12))
	_tufts(9000, ["#8a9a48", "#a0a452", "#6f8440", "#b8a660"], [BOG, TRAIL])
	_stones(500)
	_edge(["fir0", "fir1", "fir2", "fir1"], 1.3, 2.0)
