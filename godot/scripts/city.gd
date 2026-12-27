class_name City
extends Node3D
## Builds a city block by block and answers questions about it: what blocks a shot, and the best way through.

signal building_fell(o: Obstacle)

const HALF := Vector2(90, 112)
const BLOCK := 26.0
const CELL := 4.0
const GRID := Vector2i(45, 56)

var obstacles: Array[Obstacle] = []
var buckets: Array = []
var rubble := {}
var nav := AStarGrid2D.new()
var lamps: Array[Dictionary] = []
var falling: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var rubble_meshes: Array[ArrayMesh] = []


func generate(city_seed: int) -> void:
	rng.seed = city_seed
	buckets.resize(GRID.x * GRID.y)
	for i in buckets.size():
		buckets[i] = []
	_ground()
	for i in range(-3, 4):
		for j in range(-3, 4):
			_block(Vector2(i * BLOCK, j * BLOCK))
	for i in range(-3, 3):
		for j in range(-4, 4):
			for along_x in [false, true]:
				if rng.randf() < 0.42:
					continue
				var u := i * BLOCK + 13.0 + (3.5 if rng.randf() < 0.5 else -3.5)
				var v := j * BLOCK + rng.randf_range(-6.5, 6.5)
				_car(Vector2(v, u) if along_x else Vector2(u, v), along_x)
	_lamps()
	_skyline()
	nav.region = Rect2i(Vector2i.ZERO, GRID)
	nav.cell_size = Vector2(CELL, CELL)
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	for i in buckets.size():
		_weigh(i)


# ----- questions -----

static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int((p.x + HALF.x) / CELL), 0, GRID.x - 1), clampi(int((p.y + HALF.y) / CELL), 0, GRID.y - 1))


func near(p: Vector2) -> Array:
	var c := cell_of(p)
	return buckets[c.y * GRID.x + c.x]


func hit(p: Vector2) -> Obstacle:
	for o: Obstacle in near(p):
		if not o.dead and o.holds(p):
			return o
	return null


## First thing in the way between two points, ignoring cars.
func blocker(a: Vector2, b: Vector2, stop_short := 1.0) -> Obstacle:
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.01)
	var s := 2.0
	while s < length - stop_short:
		var p := a + dir * s
		for o: Obstacle in near(p):
			if not o.dead and o.kind != "car" and o.holds(p):
				return o
		s += 1.6
	return null


## Direction to walk. Buildings cost more the tougher they are, so machines weigh walking round against shooting through.
func route(from: Vector2, to: Vector2) -> Vector2:
	var path := nav.get_id_path(cell_of(from), cell_of(to))
	if path.size() < 2:
		return (to - from).normalized()
	var next := path[mini(2, path.size() - 1)]
	if nav.get_point_weight_scale(path[1]) >= 4.0 or nav.get_point_weight_scale(next) >= 4.0:
		next = path[1]
	return ((Vector2(next) + Vector2(0.5, 0.5)) * CELL - HALF - from).normalized()


func on_rubble(p: Vector2) -> bool:
	return rubble.has(Vector2i((p / 2.0).floor()))


func clear_of(p: Vector2, pad := 0.0) -> bool:
	return absf(p.y) < HALF.y - 23.0 - pad


func _weigh(i: int) -> void:
	var c := Vector2i(i % GRID.x, i / GRID.x)
	var p := (Vector2(c) + Vector2(0.5, 0.5)) * CELL - HALF
	var w := 1.6 if on_rubble(p) else 1.0
	for o: Obstacle in buckets[i]:
		if not o.dead and o.holds(p, 1.7):
			match o.kind:
				"building": w += 4.0 + o.armour / 22.0
				"tree": w += 5.0
				"fuel": w += 9.0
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


# ----- damage -----

func show_damage(o: Obstacle) -> void:
	if o.is_building():
		var mi := o.node.get_child(0) as MeshInstance3D
		mi.set_instance_shader_parameter("damage", clampf(1.0 - o.armour / o.full, 0.0, 1.0))


func collapse(o: Obstacle) -> void:
	o.dead = true
	if o.body:
		o.body.queue_free()
		o.body = null
	falling.append({"o": o, "t": 0.0, "lean": Vector2(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12))})
	for x in range(floori((o.pos.x - o.half.x) / 2.0), ceili((o.pos.x + o.half.x) / 2.0)):
		for y in range(floori((o.pos.y - o.half.y) / 2.0), ceili((o.pos.y + o.half.y) / 2.0)):
			rubble[Vector2i(x, y)] = true
	var pile := MeshInstance3D.new()
	pile.mesh = _rubble_mesh()
	pile.position = Vector3(o.pos.x, 0, o.pos.y)
	pile.rotation.y = randi() % 4 * PI / 2 if absf(o.half.x - o.half.y) < 1.0 else randi() % 2 * PI
	pile.scale = Vector3(o.half.x * 1.1, 0.01, o.half.y * 1.1)
	add_child(pile)
	create_tween().tween_property(pile, "scale:y", 1.5 + o.height * 0.17, 1.1).set_delay(0.25)
	reweigh(o)
	building_fell.emit(o)


func _process(delta: float) -> void:
	for i in range(falling.size() - 1, -1, -1):
		var f := falling[i]
		f.t += delta * 0.75
		var o: Obstacle = f.o
		var k: float = f.t
		var drop := k * k
		o.node.position = Vector3(o.pos.x + randf_range(-0.09, 0.09), -drop * (o.height + 1.5), o.pos.y + randf_range(-0.09, 0.09))
		o.node.rotation = Vector3(f.lean.x * k, 0, f.lean.y * k)
		if k >= 1.0:
			o.node.queue_free()
			falling.remove_at(i)


# ----- building the place -----

func _mesh_node(mesh: Mesh, at: Vector3, turn := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.rotation.y = turn
	add_child(m)
	return m


func _ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(520, 560)
	plane.material = Mats.named("ground")
	_mesh_node(plane, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	add_child(body)


func _block(at: Vector2) -> void:
	var q := rng.randf()
	if q < 0.27:
		_building(at, Vector2(rng.randf_range(6.0, 7.5), rng.randf_range(6.0, 7.5)), rng.randf_range(8.0, 15.0))
	elif q < 0.58:
		for u: float in [-4.1, 4.1]:
			for v: float in [-4.1, 4.1]:
				if rng.randf() < 0.9:
					_building(at + Vector2(u, v), Vector2(rng.randf_range(3.0, 3.6), rng.randf_range(3.0, 3.6)), rng.randf_range(4.0, 11.0))
	elif q < 0.78:
		for v: float in [-4.2, 4.2]:
			_building(at + Vector2(0, v), Vector2(7.5, 3.3), rng.randf_range(4.0, 8.5))
	elif q < 0.9:
		for k in 9:
			_tree(at + Vector2((k % 3 - 1) * 5.0, (k / 3 - 1) * 5.0) + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.8, 0.8)))
	else:
		for u: float in [-3.5, 3.5]:
			_fuel(at + Vector2(u, 0))
			_building(at + Vector2(u, 5.5), Vector2(2.8, 1.8), 2.8)
	# something built across the street, to block the obvious way through
	if rng.randf() < 0.28 and at.x < 70:
		_building(at + Vector2(13, rng.randf_range(-5, 5)), Vector2(4.5, 1.8), rng.randf_range(2.6, 3.6))
	if rng.randf() < 0.28 and at.y < 70:
		_building(at + Vector2(rng.randf_range(-5, 5), 13), Vector2(1.8, 4.5), rng.randf_range(2.6, 3.6))


const WALLS := ["#8d867c", "#7c5647", "#6f757d", "#94826a", "#5e666e", "#83685a", "#a39c90", "#565b52"]


func _building(at: Vector2, half: Vector2, h: float) -> void:
	if not clear_of(at, maxf(half.x, half.y)):
		return
	var o := Obstacle.new()
	o.kind = "building"
	o.pos = at
	o.half = half
	o.height = h
	o.armour = 45.0 + h * 14.0
	o.node = Node3D.new()
	o.node.position = Vector3(at.x, 0, at.y)
	add_child(o.node)
	var m := MeshInstance3D.new()
	m.mesh = building_mesh(half, h, rng)
	m.set_instance_shader_parameter("seed", rng.randf() * 10.0)
	o.node.add_child(m)
	o.body = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(half.x * 2, h, half.y * 2)
	shape.shape = bs
	shape.position.y = h * 0.5
	o.body.add_child(shape)
	o.node.add_child(o.body)
	add(o)


static func building_mesh(half: Vector2, h: float, r: RandomNumberGenerator) -> ArrayMesh:
	var wall := Color(String(WALLS[r.randi() % WALLS.size()]))
	var dark := wall.darkened(0.35)
	var grey := Color("#5c6066")
	var walls := Geo.new()
	var trim := Geo.new()
	var glow := Geo.new()
	var w := half.x * 2
	var d := half.y * 2
	var tall := h > 8.5 and minf(w, d) > 6.5
	var base := h * 0.6 if tall else h
	walls.b(w, base, d, 0, base * 0.5, 0, wall, Vector3.ZERO, 0.05)
	var roofs := [[half, base]]
	if tall:
		var up := half * 0.7
		walls.b(up.x * 2, h - base, up.y * 2, 0, (base + h) * 0.5, 0, wall.lightened(0.06), Vector3.ZERO, 0.05)
		roofs.append([up, h])
	# ledges and corner piers
	trim.b(w + 0.3, 0.22, d + 0.3, 0, 1.78, 0, dark)
	var y := 1.75 + 1.25 * 3
	while y < base - 1.0:
		trim.b(w + 0.14, 0.12, d + 0.14, 0, y, 0, dark)
		y += 1.25 * 3
	if r.randf() < 0.6:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				trim.b(0.45, base, 0.45, sx * (half.x - 0.1), base * 0.5, sz * (half.y - 0.1), dark)
	for roof: Array in roofs:
		var e: Vector2 = roof[0]
		var t: float = roof[1]
		for s: float in [-1.0, 1.0]:
			trim.b(0.25, 0.5, e.y * 2 + 0.25, s * e.x, t + 0.15, 0, dark)
			trim.b(e.x * 2 + 0.25, 0.5, 0.25, 0, t + 0.15, s * e.y, dark)
	# roof machinery
	var top: Vector2 = roofs.back()[0]
	var ty: float = roofs.back()[1]
	for i in r.randi_range(2, 5):
		var x := r.randf_range(-top.x + 1.0, top.x - 1.0)
		var z := r.randf_range(-top.y + 1.0, top.y - 1.0)
		match r.randi() % 4:
			0, 1:
				var s := r.randf_range(0.8, 1.4)
				trim.b(s, 0.7, s, x, ty + 0.42, z, grey)
				trim.c(s * 0.7, s * 0.7, 0.08, x, ty + 0.8, z, Color("#17191c"))
				trim.b(s * 0.72, 0.03, 0.07, x, ty + 0.86, z, Color("#7c8188"))
				trim.b(0.07, 0.03, s * 0.72, x, ty + 0.86, z, Color("#7c8188"))
			2:
				trim.c(0.35, 0.35, 0.9, x, ty + 0.45, z, grey.lightened(0.15), 12)
				trim.c(0.6, 0.5, 0.18, x, ty + 0.95, z, grey, 12)
			3:
				trim.b(r.randf_range(1.5, minf(3.5, top.x * 1.2)), 0.35, 0.4, x * 0.4, ty + 0.3, z, Color("#777c83"))
	if h > 6.0 and r.randf() < 0.55:
		var x := top.x * 0.45
		var z := -top.y * 0.4
		for lx: float in [-0.5, 0.5]:
			for lz: float in [-0.5, 0.5]:
				trim.b(0.1, 1.3, 0.1, x + lx, ty + 0.65, z + lz, Color("#3a3d42"))
		trim.c(1.7, 1.7, 1.5, x, ty + 2.0, z, Color("#6a5240"))
		trim.c(0.1, 1.8, 0.6, x, ty + 3.05, z, Color("#4a4d52"))
	if h > 7.0:
		var x := -top.x * 0.55
		var z := top.y * 0.45
		trim.b(1.6, 1.5, 1.4, x, ty + 0.75, z, wall.darkened(0.15))
		trim.c(0.05, 0.12, 3.6, x, ty + 3.2, z, Color("#3a3d42"), 8)
		trim.b(0.9, 0.05, 0.05, x, ty + 4.0, z, Color("#3a3d42"))
		glow.b(0.16, 0.16, 0.16, x, ty + 5.0, z, Color(1, 0.08, 0.04))
	# fire escape
	if base > 5.5 and r.randf() < 0.6:
		var side := 1.0 if r.randf() < 0.5 else -1.0
		var fx := r.randf_range(-half.x + 1.4, half.x - 1.4)
		var iron := Color("#24272b")
		var fy := 3.0
		while fy < base - 0.6:
			trim.b(2.0, 0.07, 0.7, fx, fy, side * (half.y + 0.35), iron)
			trim.b(2.0, 0.05, 0.05, fx, fy + 0.7, side * (half.y + 0.68), iron)
			trim.b(0.05, 0.7, 0.05, fx - 0.97, fy + 0.35, side * (half.y + 0.68), iron)
			trim.b(0.05, 0.7, 0.05, fx + 0.97, fy + 0.35, side * (half.y + 0.68), iron)
			trim.b(2.2, 0.06, 0.3, fx, fy + 0.62, side * (half.y + 0.3), iron, Vector3(0, 0, 0.6))
			fy += 1.25
	# awnings and a lit sign
	if h > 3.8:
		for s: float in [-1.0, 1.0]:
			if r.randf() < 0.5:
				trim.b(r.randf_range(1.8, 2.6), 0.08, 0.9, r.randf_range(-half.x + 1.5, half.x - 1.5), 1.62, s * (half.y + 0.4), Color(["#6a2a22", "#2a4a3c", "#33414f"][r.randi() % 3]), Vector3(0.3 * s, 0, 0))
		if r.randf() < 0.4 and base > 5.0:
			var sx := half.x if r.randf() < 0.5 else -half.x
			var c := Color([Color(1, 0.22, 0.12), Color(0.15, 0.75, 1), Color(1, 0.62, 0.15), Color(0.3, 1, 0.6)][r.randi() % 4])
			var sh := r.randf_range(2.2, 3.4)
			trim.b(0.24, sh + 0.2, 0.9, sx, base * 0.62, half.y + 0.5, Color("#17191c"))
			for i in 4:
				glow.b(0.3, sh / 4 - 0.18, 0.6, sx, base * 0.62 + (i - 1.5) * sh / 4, half.y + 0.5, c)
	var mesh := ArrayMesh.new()
	walls.commit(mesh, Mats.named("facade"))
	trim.commit(mesh, Mats.named("concrete"))
	glow.commit(mesh, Mats.named("glow"))
	return mesh


static var _shared := {}


static func shared(id: String) -> ArrayMesh:
	if _shared.has(id):
		return _shared[id]
	var g := Geo.new()
	var l := Geo.new()
	var mesh := ArrayMesh.new()
	if id.begins_with("car"):
		var paint := Color(["#7a7f86", "#23262b", "#7a2018", "#22384e", "#8a8a84", "#4c4a30"][int(id.right(1))])
		g.b(1.6, 0.5, 3.5, 0, 0.56, 0, paint, Vector3.ZERO, 0.13, Vector2(0.94, 0.97))
		g.b(1.4, 0.46, 1.8, 0, 1.0, -0.15, Color("#0c1014"), Vector3.ZERO, 0.06, Vector2(0.78, 0.66))
		g.b(1.1, 0.07, 1.15, 0, 1.25, -0.15, paint)
		for s: float in [-1.0, 1.0]:
			g.b(1.62, 0.14, 0.14, 0, 0.44, s * 1.74, Color("#24272b"))
			for z: float in [-1.1, 1.1]:
				g.tube(0.66, 0.66, 0.26, Transform3D(Basis.from_euler(Vector3(0, PI / 2, 0)), Vector3(s * 0.74, 0.33, z)), Color("#0b0b0c"))
				g.tube(0.36, 0.36, 0.28, Transform3D(Basis.from_euler(Vector3(0, PI / 2, 0)), Vector3(s * 0.74, 0.33, z)), Color("#8a8f96"), 10)
			g.b(0.32, 0.13, 0.06, s * 0.55, 0.63, 1.75, Color("#d8d4c0"))
			g.b(0.32, 0.1, 0.06, s * 0.55, 0.63, -1.75, Color("#7a1008"))
		g.commit(mesh, Mats.named("metal"))
	elif id == "fuel":
		g.c(2.9, 2.9, 0.16, 0, 0.08, 0, Color("#55585c"), 26)
		g.c(2.5, 2.5, 2.5, 0, 1.35, 0, Color("#8a2a1c"), 26)
		g.c(1.5, 2.5, 0.3, 0, 2.75, 0, Color("#7a2418"), 26)
		for y: float in [0.7, 2.05]:
			g.c(2.56, 2.56, 0.1, 0, y, 0, Color("#3a3d42"), 26)
		g.c(2.53, 2.53, 0.34, 0, 1.4, 0, Color("#a8862a"), 26)
		g.c(0.5, 0.5, 0.22, 0.3, 3.0, 0.1, Color("#4a4f56"))
		for z: float in [-0.2, 0.2]:
			g.c(0.07, 0.07, 2.7, 1.32, 1.4, z, Color("#8a8e94"), 6)
		for i in 7:
			g.b(0.05, 0.05, 0.42, 1.32, 0.4 + i * 0.35, 0, Color("#8a8e94"))
		l.b(0.18, 0.18, 0.18, 0, 3.0, 0, Color(1, 0.12, 0.04))
		g.commit(mesh, Mats.named("metal"))
		l.commit(mesh, Mats.named("glow"))
	elif id == "lamp":
		g.c(0.13, 0.22, 5.2, 0, 2.6, 0, Color("#2c2f34"), 10)
		g.c(0.4, 0.5, 0.4, 0, 0.2, 0, Color("#2c2f34"), 10)
		g.b(1.9, 0.09, 0.11, 0.9, 5.2, 0, Color("#2c2f34"))
		g.b(0.8, 0.12, 0.32, 1.65, 5.15, 0, Color("#4a4e54"))
		l.b(0.62, 0.04, 0.22, 1.65, 5.08, 0, Color(1, 0.72, 0.4))
		g.commit(mesh, Mats.named("metal"))
		l.commit(mesh, Mats.named("glow"))
	elif id == "fir":
		mesh = _fir()
	_shared[id] = mesh
	return mesh


static func _fir() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for t in 10:
		var f := t / 9.0
		var y := 1.0 + f * 4.6
		var reach := 2.0 * pow(1.0 - f, 0.75) + 0.28
		for j in 7:
			var a := (j + t * 0.47 + sin(j * 7.0 + t * 3.0) * 0.18) / 7.0 * TAU
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var r := reach * (0.86 + 0.28 * absf(sin(j * 3.1 + t)))
			for s in 2:
				for k: Vector2 in [Vector2(0, -1), Vector2(1, 1), Vector2(1, -1), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]:
					var u := (s + k.x) * 0.5
					v.append(out * u * r + side * k.y * reach * 0.62 * (0.35 + u * 0.75) + Vector3(0, y + 0.18 * u - 0.62 * u * u * r * 0.55 - absf(k.y) * 0.1 * u, 0))
					n.append((out * 0.75 + Vector3.UP).normalized())
					var g := (0.3 + 0.75 * u) * (0.6 + 0.5 * f)
					c.append(Color(g, g, g))
					uv.append(Vector2(0.07 + u * 0.92, 0.5 + k.y * 0.48))
	for j in 6:
		var d0 := Vector3(cos(j / 6.0 * TAU), 0, sin(j / 6.0 * TAU))
		var d1 := Vector3(cos((j + 1) / 6.0 * TAU), 0, sin((j + 1) / 6.0 * TAU))
		for p: Array in [[d0, 0.24, 0.0], [d1, 0.05, 5.0], [d1, 0.24, 0.0], [d0, 0.24, 0.0], [d0, 0.05, 5.0], [d1, 0.05, 5.0]]:
			v.append(p[0] * p[1] + Vector3(0, p[2], 0))
			n.append(p[0])
			c.append(Color(0.8, 0.8, 0.8))
			uv.append(Vector2(0.02, 0.5))
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, Mats.named("fir"))
	return mesh


func _rubble_mesh() -> ArrayMesh:
	if rubble_meshes.size() >= 4:
		return rubble_meshes.pick_random()
	var g := Geo.new()
	var steel := Geo.new()
	var tones := ["#77726a", "#5f5a53", "#8a847a", "#6b4c40", "#4c4f54"]
	g.b(1.8, 0.3, 1.8, 0, 0.03, 0, Color(String(tones[1])), Vector3.ZERO, 0.02, Vector2(0.62, 0.62))
	for i in 95:
		var a := randf() * TAU
		var r := sqrt(randf()) * 0.98
		var s := pow(randf(), 2.0) * 0.26 + 0.05
		g.b(s * randf_range(0.7, 1.7), s * randf_range(0.3, 0.9), s, cos(a) * r, (1.0 - r) * 0.42 + randf_range(0.0, 0.1), sin(a) * r, Color(String(tones.pick_random())), Vector3(randf() * 3, randf() * 3, randf() * 3), 0.006)
	for i in 16:
		var a := randf() * TAU
		var r := randf() * 0.75
		var xf := Transform3D(Basis.from_euler(Vector3(randf_range(-1.6, -0.6), randf() * TAU, 0)), Vector3(cos(a) * r, 0.42, sin(a) * r))
		steel.tube(0.014, 0.014, randf_range(0.35, 0.8), xf, Color("#5a3a28"), 5)
	var mesh := ArrayMesh.new()
	g.commit(mesh, Mats.named("rubble"))
	steel.commit(mesh, Mats.named("rubble"))
	rubble_meshes.append(mesh)
	return mesh


func _simple(kind: String, at: Vector2, r: float, armour: float, mesh: Mesh, turn: float, s := 1.0) -> Obstacle:
	var o := Obstacle.new()
	o.kind = kind
	o.pos = at
	o.radius = r
	o.armour = armour
	o.height = 2.0
	o.node = _mesh_node(mesh, Vector3(at.x, 0, at.y), turn)
	o.node.scale = Vector3.ONE * s
	add(o)
	return o


func _tree(at: Vector2) -> void:
	if clear_of(at):
		var s := rng.randf_range(0.85, 1.25)
		_simple("tree", at, 1.15 * s, 26, shared("fir"), rng.randf() * TAU, s)


func _fuel(at: Vector2) -> void:
	if clear_of(at, 3.0):
		_simple("fuel", at, 1.6, 30, shared("fuel"), rng.randf() * TAU)


func _car(at: Vector2, along_x: bool) -> void:
	if absf(at.x) > HALF.x - 3 or not clear_of(at, 2.0):
		return
	for o: Obstacle in near(at):
		if o.holds(at, 2.0):
			return
	var turn := (PI / 2 if along_x else 0.0) + (PI if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.12, 0.12)
	_simple("car", at, 1.2, 14, shared("car%d" % rng.randi_range(0, 5)), turn)


func _lamps() -> void:
	for i in range(-4, 4):
		for j in range(-4, 4):
			for side: float in [-1.0, 1.0]:
				var at := Vector2(i * BLOCK + 13 + side * 5.7, j * BLOCK + 13 + side * 9)
				if absf(at.x) > HALF.x or not clear_of(at):
					continue
				var blocked := false
				for o: Obstacle in near(at):
					blocked = blocked or o.holds(at, 0.3)
				if blocked:
					continue
				var node := _mesh_node(shared("lamp"), Vector3(at.x, 0, at.y), 0.0 if side < 0 else PI)
				var light := OmniLight3D.new()
				light.position = Vector3(1.65, 4.7, 0)
				light.light_color = Color(1.0, 0.66, 0.34)
				light.light_energy = 8.0 if rng.randf() < 0.86 else 0.0
				light.omni_range = 15.0
				light.omni_attenuation = 1.3
				light.distance_fade_enabled = true
				light.distance_fade_begin = 95.0
				light.distance_fade_length = 25.0
				node.add_child(light)
				lamps.append({"pos": at, "node": node, "light": light, "up": true})


## Knocks over any lamp a machine walks into. Returns where it broke, or infinity.
func topple(p: Vector2, r: float, dir: Vector2) -> Vector2:
	for l in lamps:
		if l.up and p.distance_squared_to(l.pos) < (r + 0.2) * (r + 0.2):
			l.up = false
			var axis := Vector3(dir.y, 0, -dir.x).normalized() if dir.length() > 0.1 else Vector3.RIGHT
			var node: Node3D = l.node
			var from := node.quaternion
			var tw := create_tween()
			tw.tween_method(func(k: float) -> void: node.quaternion = Quaternion(axis, k * 1.5) * from, 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.parallel().tween_property(l.light, "light_energy", 0.0, 0.3)
			return l.pos
	return Vector2.INF


## Dark towers beyond the edge, so the city seems to carry on.
func _skyline() -> void:
	for i in 58:
		var a := i / 58.0 * TAU
		var dir := Vector2(cos(a), sin(a))
		var edge := minf((HALF.x + 14) / maxf(absf(dir.x), 0.01), (HALF.y + 14) / maxf(absf(dir.y), 0.01))
		var at := dir * (edge + rng.randf_range(0, 22))
		var half := Vector2(rng.randf_range(4.5, 8), rng.randf_range(4.5, 8))
		if absf(at.x) < HALF.x + half.x + 2 and absf(at.y) < HALF.y + half.y + 2:
			continue
		var m := _mesh_node(building_mesh(half, rng.randf_range(9, 24), rng), Vector3(at.x, 0, at.y))
		m.set_instance_shader_parameter("seed", rng.randf() * 10.0)
