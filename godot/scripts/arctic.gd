class_name Arctic
extends Wild
## Ridges of ice, slippery snow, and frozen lakes that give way under heavy machines.

var strain := {}
var holes: Array[MeshInstance3D] = []


func _init() -> void:
	home = 0
	goal = "Take the ice field"
	grip = 3.2
	cooling = 1.35
	footprints = 0.75
	relief = 0.8
	sink = {ICE: 0.4}
	rubble_tones = ["#a9c4d4", "#c8dbe6", "#86a6ba"]
	stone = "#8594a3"
	dust = Color(0.62, 0.68, 0.76)
	look = {"base": "snow", "path": "rock", "haz": "ice", "base_a": "#8d9bab", "base_b": "#76879a", "path_col": "#6c7680", "haz_col": "#2f6a80"}


func _build() -> void:
	var a := noise(1, 39.0)
	var b := noise(2, 34.0)
	_mark(func(p: Vector2) -> int: return ICE if a.get_noise_2dv(p) > 0.13 else SAFE)
	_ground()
	_each(4.3, func(p: Vector2) -> void:
		if absf(b.get_noise_2dv(p)) < 0.07 and a.get_noise_2dv(p) < 0.17:
			var s := rng.randf_range(1.2, 2.1)
			_simple("ice", p, 1.05 * s, 80, Props.named("ice%d" % rng.randi_range(0, 2)), rng.randf() * TAU, Vector3(s, s, s)))
	_stones(420)
	_edge(["ice0", "stone%s0" % stone, "ice1", "ice2"], 2.0, 4.6)


## Heavy machines wear the ice down as they stand on it. Returns true if it breaks.
func load_ice(p: Vector2, weight: float) -> bool:
	var i := fine_of(p)
	strain[i] = strain.get(i, 0.0) + weight
	if strain[i] < 0.6:
		return false
	break_ice(p)
	return true


func break_ice(p: Vector2) -> void:
	if holes.size() >= 70:
		return
	var r := rng.randf_range(3.8, 5.2)
	for x in range(-6, 7, 2):
		for y in range(-6, 7, 2):
			var q := p + Vector2(x, y)
			if Vector2(x, y).length() < r and hazard(q) == ICE:
				set_hazard(q, WATER)
	var g := Geo.new()
	var pts := PackedVector3Array()
	var sides := 22
	for i in sides:
		var a := TAU * i / sides
		pts.append(Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.82, 1.14))
	for i in sides:
		g._tri(Vector3.ZERO, pts[(i + 1) % sides], pts[i], Vector3.UP, Vector3.UP, Vector3.UP, Color("#0a1c28"))
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.006, 0.018, 0.028)
	water.roughness = 0.04
	water.metallic_specular = 0.7
	var hole := _mesh_node(g.commit(ArrayMesh.new(), water), on_ground(p, 0.07 + holes.size() * 0.001))
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holes.append(hole)
	# broken plates floating at the rim
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf()
		var plate := Geo.new()
		plate.b(rng.randf_range(0.8, 1.8), 0.22, rng.randf_range(0.7, 1.4), 0, 0, 0, Color("#9fc0d2"), Vector3.ZERO, 0.03, Vector2(0.8, 0.8))
		var n := _mesh_node(plate.commit(ArrayMesh.new(), Mats.named("ice")), on_ground(p + Vector2(cos(a), sin(a)) * r * rng.randf_range(0.5, 0.98), 0.12), rng.randf() * TAU)
		n.rotation.x = rng.randf_range(-0.22, 0.22)
		n.rotation.z = rng.randf_range(-0.22, 0.22)
	var c := cell_of(p)
	for y in range(maxi(0, c.y - 1), mini(GRID.y, c.y + 2)):
		for x in range(maxi(0, c.x - 1), mini(GRID.x, c.x + 2)):
			_weigh(y * GRID.x + x)
