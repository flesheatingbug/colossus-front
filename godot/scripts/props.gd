class_name Props
extends RefCounted
## Meshes placed around the battlefields, each made once.

static var _shared := {}


static func named(id: String) -> ArrayMesh:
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
	elif id.begins_with("fir"):
		mesh = _fir(int(id.right(1)))
	else:
		mesh = _rock(id)
	_shared[id] = mesh
	return mesh


static func _fir(kind: int) -> ArrayMesh:
	var tiers: int = [10, 13, 8][kind]
	var tall: float = [4.6, 6.4, 3.4][kind]
	var broad: float = [2.0, 1.75, 2.15][kind]
	if Settings.quality == 0:
		tiers -= 3
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for t in tiers:
		var f := t / float(tiers - 1)
		var y := 1.0 + f * tall
		var reach := broad * pow(1.0 - f, 0.75) + 0.28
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
		for p: Array in [[d0, 0.24, 0.0], [d1, 0.05, tall + 0.4], [d1, 0.24, 0.0], [d0, 0.24, 0.0], [d0, 0.05, tall + 0.4], [d1, 0.05, tall + 0.4]]:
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


static func strata(y: float) -> Color:
	var q := sin(y * 4.2) + sin(y * 9.7) * 0.5
	return Color("#ab8a62") if q > 0.6 else (Color("#8c6a48") if q > -0.2 else Color("#6a4c34"))


## Rocks, ice, cactus and the volcano. A number on the end picks a variant.
static func _rock(id: String) -> ArrayMesh:
	var g := Geo.new()
	var mesh := ArrayMesh.new()
	var n := int(id.right(1))
	var fine := Settings.quality > 0
	if id.begins_with("mesa"):
		g.lathe(PackedVector2Array([Vector2(2.95, -0.8), Vector2(2.55, 0.3), Vector2(2.1, 0.7), Vector2(2.06, 1.3), Vector2(1.8, 1.5), Vector2(1.74, 2.3), Vector2(1.56, 2.5), Vector2(1.45, 2.95), Vector2(0.9, 3.08), Vector2(0.01, 3.02)]), 40 if fine else 20, 0.2, strata, n * 3.7)
		return g.commit(mesh, Mats.named("rock"))
	if id.begins_with("ice"):
		for c: Array in [[1.25, 3.6, 0.0, 0.0, 0.1], [0.85, 2.3, 1.0, 0.4, -0.2], [0.75, 1.9, -0.8, -0.5, 0.25], [0.5, 1.3, 0.3, -1.0, 0.1], [0.4, 1.0, -0.4, 1.0, -0.1]]:
			var h: float = c[1] * (0.8 + 0.15 * n)
			g.lathe(PackedVector2Array([Vector2(c[0], -0.4), Vector2(c[0] * 0.94, h * 0.35), Vector2(c[0] * 0.62, h * 0.78), Vector2(0.01, h)]), 7, 0.2, func(y: float) -> Color: return Color("#8fb2c8") if y < h * 0.6 else Color("#c4dae6"), n * 5.1 + c[2] * 3.0, Vector3(c[2], 0, c[3]), c[4], true)
		return g.commit(mesh, Mats.named("ice"))
	if id.begins_with("basalt"):
		for i in 12:
			var a := i * 2.4 + n
			var r := 0.42 * sqrt(i)
			var h := 2.9 - r * 1.1 + sin(i * 5.0 + n * 2.0) * 0.6
			g.lathe(PackedVector2Array([Vector2(0.45, -0.6), Vector2(0.43, h - 0.08), Vector2(0.36, h), Vector2(0.01, h + 0.02)]), 6, 0.0, func(y: float) -> Color: return Color("#75706f") if y > h - 0.2 else Color("#474244"), 0.0, Vector3(cos(a) * r, 0, sin(a) * r), 0.03, true)
		return g.commit(mesh, Mats.named("rock"))
	if id.begins_with("cactus"):
		var green := func(_y: float) -> Color: return Color("#66803f")
		g.lathe(PackedVector2Array([Vector2(0.34, -0.2), Vector2(0.42, 0.8), Vector2(0.42, 2.6), Vector2(0.3, 3.2), Vector2(0.01, 3.4)]), 14, 0.06, green, n)
		g.lathe(PackedVector2Array([Vector2(0.01, 1.5), Vector2(0.22, 1.7), Vector2(0.25, 2.6), Vector2(0.17, 3.0), Vector2(0.01, 3.1)]), 10, 0.05, green, n, Vector3(0.85, 0, 0))
		g.lathe(PackedVector2Array([Vector2(0.01, 1.9), Vector2(0.2, 2.1), Vector2(0.22, 3.0), Vector2(0.01, 3.4)]), 10, 0.05, green, n, Vector3(-0.8, 0, 0))
		g.b(0.9, 0.36, 0.36, 0.45, 1.75, 0, Color("#66803f"))
		g.b(0.9, 0.34, 0.34, -0.42, 2.1, 0, Color("#66803f"))
		return g.commit(mesh, Mats.named("rock"))
	if id == "cone":
		g.lathe(PackedVector2Array([Vector2(11.4, -1.2), Vector2(9.6, 0.6), Vector2(7.9, 2.6), Vector2(6.5, 4.8), Vector2(5.3, 7.0), Vector2(4.4, 9.0), Vector2(3.7, 10.7), Vector2(3.35, 11.4), Vector2(2.9, 10.9), Vector2(2.5, 9.8), Vector2(0.01, 9.6)]), 96 if fine else 44, 0.15, func(y: float) -> Color: return Color("#5a3a34") if y > 9.5 else Color("#45403f"), 2.0)
		return g.commit(mesh, Mats.named("cone"))
	# loose stones: tint comes with the id, such as "stone#7f8d9a1"
	var tint := Color(id.substr(5, 7))
	g.lathe(PackedVector2Array([Vector2(0.75, -0.35), Vector2(1.0, 0.0), Vector2(0.95, 0.35), Vector2(0.68, 0.66), Vector2(0.35, 0.8), Vector2(0.01, 0.84)]), 18 if fine else 10, 0.42, func(y: float) -> Color: return tint.lerp(tint.darkened(0.35), clampf(0.6 - y, 0.0, 1.0)), n * 4.3 + 1.0)
	return g.commit(mesh, Mats.named("rock"))
