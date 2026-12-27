class_name Field
extends Node3D
## What every battlefield shares: obstacles, hazards, the lie of the land, and the best way through.

signal building_fell(o: Obstacle)

enum { SAFE, LAVA, RUBBLE, QUICKSAND, ICE, WATER, BOG, TRAIL }

const HALF := Vector2(90, 112)
const CELL := 4.0 ## Pathfinding and obstacle lookup.
const GRID := Vector2i(45, 56)
const FINE := 2.0 ## Hazards and heights.
const FGRID := Vector2i(90, 112)
const PATH_COST := [0.0, 14.0, 0.6, 6.0, 0.6, 9.0, 0.7, 0.0]

var obstacles: Array[Obstacle] = []
var buckets: Array = []
var hazards := PackedByteArray()
var heights := PackedFloat32Array() ## Empty means flat.
var nav := AStarGrid2D.new()
var rng := RandomNumberGenerator.new()

var has_base := false ## Keeps a square clear for a fort; set before generate.
var base_y := 0.0

var home := 4 ## Which machines feel at home here; see GameData.TERRAINS.
var goal := "Take the city"
var grip := 7.0 ## Lower is more slippery.
var cooling := 1.0
var storm := 0.0 ## Seconds of blinding weather left.
var hides_from_radar := false
var footprints := 0.0 ## How dark footprints are.
var dust := Color(0.25, 0.24, 0.23)
var rubble_tones := ["#8a847a", "#77726a", "#6b4c40", "#5f6268"]


func generate(field_seed: int) -> void:
	rng.seed = field_seed
	hazards.resize(FGRID.x * FGRID.y)
	buckets.resize(GRID.x * GRID.y)
	for i in buckets.size():
		buckets[i] = []
	_build()
	nav.region = Rect2i(Vector2i.ZERO, GRID)
	nav.cell_size = Vector2(CELL, CELL)
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	for i in buckets.size():
		_weigh(i)


func _build() -> void:
	pass


## Called every step of the battle, for eruptions and weather.
func tick(_delta: float, _battle: Battle) -> void:
	pass


# ----- questions -----

static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int((p.x + HALF.x) / CELL), 0, GRID.x - 1), clampi(int((p.y + HALF.y) / CELL), 0, GRID.y - 1))


static func fine_of(p: Vector2) -> int:
	var c := Vector2i(((p + HALF) / FINE).floor())
	return -1 if c.x < 0 or c.y < 0 or c.x >= FGRID.x or c.y >= FGRID.y else c.y * FGRID.x + c.x


func hazard(p: Vector2) -> int:
	var i := fine_of(p)
	return SAFE if i < 0 else hazards[i]


func set_hazard(p: Vector2, code: int) -> void:
	var i := fine_of(p)
	if i >= 0:
		hazards[i] = code


func height(p: Vector2) -> float:
	if heights.is_empty():
		return 0.0
	var g := ((p + HALF) / FINE).clamp(Vector2.ZERO, Vector2(FGRID) - Vector2(1.001, 1.001))
	var c := Vector2i(g)
	var f := g - Vector2(c)
	var i := c.y * FGRID.x + c.x
	return lerpf(lerpf(heights[i], heights[i + 1], f.x), lerpf(heights[i + FGRID.x], heights[i + FGRID.x + 1], f.x), f.y)


func on_ground(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, height(p) + up, p.y)


func near(p: Vector2) -> Array:
	var c := cell_of(p)
	return buckets[c.y * GRID.x + c.x]


## A shot's own team never hits its own fort.
func hit(p: Vector2, team := -1) -> Obstacle:
	for o: Obstacle in near(p):
		if not o.dead and (team < 0 or o.team != team) and o.holds(p):
			return o
	return null


## First thing in the way between two points, ignoring cars.
func blocker(a: Vector2, b: Vector2, stop_short := 1.0, team := -1) -> Obstacle:
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.01)
	var s := 2.0
	while s < length - stop_short:
		var p := a + dir * s
		for o: Obstacle in near(p):
			if not o.dead and o.kind != "car" and (team < 0 or o.team != team) and o.holds(p):
				return o
		s += 1.6
	return null


## Direction to walk. Obstacles cost more the tougher they are, so machines weigh walking round against shooting through.
func route(from: Vector2, to: Vector2) -> Vector2:
	var path := nav.get_id_path(cell_of(from), cell_of(to))
	if path.size() < 2:
		return (to - from).normalized()
	var next := path[mini(2, path.size() - 1)]
	if nav.get_point_weight_scale(path[1]) >= 4.0 or nav.get_point_weight_scale(next) >= 4.0:
		next = path[1]
	return ((Vector2(next) + Vector2(0.5, 0.5)) * CELL - HALF - from).normalized()


## Ground a careful pilot would avoid.
func is_bad(p: Vector2, heavy: bool) -> bool:
	var h := hazard(p)
	return h == LAVA or h == QUICKSAND or h == WATER or (h == ICE and heavy)


func in_base(p: Vector2, pad := 0.0) -> bool:
	return has_base and absf(p.x) < Base.HALF.x + pad and absf(p.y - base_y) < Base.HALF.y + pad


## Outside the starting areas and any fort.
func clear_of(p: Vector2, pad := 0.0) -> bool:
	if in_base(p, pad):
		return false
	return absf(p.y) < HALF.y - 23.0 - pad


func _weigh(i: int) -> void:
	var c := Vector2i(i % GRID.x, i / GRID.x)
	var p := (Vector2(c) + Vector2(0.5, 0.5)) * CELL - HALF
	var w: float = 1.0 + PATH_COST[hazard(p)]
	for o: Obstacle in buckets[i]:
		if not o.dead and o.holds(p, 1.7):
			match o.kind:
				"building": w += 4.0 + o.armour / 22.0
				"tree": w += 5.0
				"fuel": w += 9.0
				"ice", "basalt": w += 10.0
				"mesa": w += 40.0
				"cone": w += 4000.0
				"wall": w += 22.0
				"turret", "capitol", "factory": w += 45.0
				"cactus": w += 1.5
				"car": w += 0.4
	nav.set_point_weight_scale(c, w)


func add(o: Obstacle) -> void:
	o.full = o.armour
	obstacles.append(o)
	var pad := (o.half if o.half.x > 0.0 else Vector2(o.radius, o.radius)) + Vector2(4, 4)
	var a := cell_of(o.pos - pad)
	var b := cell_of(o.pos + pad)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var i := y * GRID.x + x
			buckets[i].append(o)
			o.cells.append(i)


func reweigh(o: Obstacle) -> void:
	for i in o.cells:
		_weigh(i)


# ----- damage, overridden where it matters -----

func show_damage(_o: Obstacle) -> void:
	pass


func collapse(_o: Obstacle) -> void:
	pass


func topple(_p: Vector2, _r: float, _dir: Vector2) -> Vector2:
	return Vector2.INF


# ----- placing things -----

func _mesh_node(mesh: Mesh, at: Vector3, turn := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.rotation.y = turn
	add_child(m)
	return m


func _floor_body() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	add_child(body)


func _simple(kind: String, at: Vector2, r: float, armour: float, mesh: Mesh, turn: float, s := Vector3.ONE, sink := 0.0) -> Obstacle:
	var o := Obstacle.new()
	o.kind = kind
	o.pos = at
	o.radius = r
	o.armour = armour
	o.height = 2.0
	o.node = _mesh_node(mesh, on_ground(at, -sink), turn)
	o.node.scale = s
	add(o)
	return o


func _tree(at: Vector2, big := 1.0) -> void:
	if clear_of(at):
		var s := rng.randf_range(0.85, 1.25) * big
		_simple("tree", at, 1.15 * s, 26, Props.named("fir%d" % rng.randi_range(0, 2)), rng.randf() * TAU, Vector3(s, s * rng.randf_range(0.9, 1.25), s))


func _fuel(at: Vector2) -> void:
	if clear_of(at, 3.0):
		_simple("fuel", at, 1.6, 30, Props.named("fuel"), rng.randf() * TAU)


func is_free(at: Vector2, pad: float) -> bool:
	for o: Obstacle in near(at):
		if o.holds(at, pad):
			return false
	return true
