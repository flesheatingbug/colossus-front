class_name Geo
extends RefCounted
## Builds meshes from bevelled blocks and cylinders. Colours go in the vertices; shaders add the detail.

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()


static func shade(c: Color, n: Vector3) -> Color:
	var a := pow(0.62 + 0.38 * clampf(n.y * 0.6 + 0.75, 0.0, 1.0), 0.6)
	return Color(c.r * a, c.g * a, c.b * a)


func _tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color) -> void:
	verts.append(a); verts.append(c); verts.append(b)
	norms.append(na); norms.append(nc); norms.append(nb)
	cols.append(shade(col, na)); cols.append(shade(col, nc)); cols.append(shade(col, nb))


## Bevelled box. taper narrows the top along x and z.
func box(size: Vector3, xf: Transform3D, col: Color, bevel := -1.0, taper := Vector2.ONE) -> void:
	var c := bevel if bevel >= 0.0 else minf(0.11, minf(size.x, minf(size.y, size.z)) * 0.2)
	c = minf(c, minf(size.x, minf(size.y, size.z)) * 0.3)
	var h := size * 0.5
	var p := func(s: Vector3, axis: int) -> Vector3:
		var v := Vector3(s.x * (h.x - (0.0 if axis == 0 else c)), s.y * (h.y - (0.0 if axis == 1 else c)), s.z * (h.z - (0.0 if axis == 2 else c)))
		if s.y > 0.0:
			v.x *= taper.x
			v.z *= taper.y
		return v
	var faces: Array[PackedVector3Array] = []
	for i: float in [-1.0, 1.0]:
		faces.append(PackedVector3Array([p.call(Vector3(i, -1, -1), 0), p.call(Vector3(i, 1, -1), 0), p.call(Vector3(i, 1, 1), 0), p.call(Vector3(i, -1, 1), 0)]))
		faces.append(PackedVector3Array([p.call(Vector3(-1, i, -1), 1), p.call(Vector3(1, i, -1), 1), p.call(Vector3(1, i, 1), 1), p.call(Vector3(-1, i, 1), 1)]))
		faces.append(PackedVector3Array([p.call(Vector3(-1, -1, i), 2), p.call(Vector3(1, -1, i), 2), p.call(Vector3(1, 1, i), 2), p.call(Vector3(-1, 1, i), 2)]))
		if c < 0.004:
			continue
		for j: float in [-1.0, 1.0]:
			faces.append(PackedVector3Array([p.call(Vector3(i, j, -1), 0), p.call(Vector3(i, j, 1), 0), p.call(Vector3(i, j, 1), 1), p.call(Vector3(i, j, -1), 1)]))
			faces.append(PackedVector3Array([p.call(Vector3(i, -1, j), 0), p.call(Vector3(i, 1, j), 0), p.call(Vector3(i, 1, j), 2), p.call(Vector3(i, -1, j), 2)]))
			faces.append(PackedVector3Array([p.call(Vector3(-1, i, j), 1), p.call(Vector3(1, i, j), 1), p.call(Vector3(1, i, j), 2), p.call(Vector3(-1, i, j), 2)]))
			for k: float in [-1.0, 1.0]:
				var s := Vector3(i, j, k)
				faces.append(PackedVector3Array([p.call(s, 0), p.call(s, 1), p.call(s, 2)]))
	for f in faces:
		var n := (f[1] - f[0]).cross(f[2] - f[0]).normalized()
		var flip := n.dot(f[0] + f[1] + f[2]) < 0.0
		if flip:
			n = -n
		var wn := (xf.basis * n).normalized()
		var q := PackedVector3Array()
		for v in f:
			q.append(xf * v)
		for t in range(1, f.size() - 1):
			if flip:
				_tri(q[0], q[t + 1], q[t], wn, wn, wn, col)
			else:
				_tri(q[0], q[t], q[t + 1], wn, wn, wn, col)


## Cylinder along local z. front and back are diameters.
func tube(front: float, back: float, length: float, xf: Transform3D, col: Color, sides := 18) -> void:
	var f := front * 0.5
	var b := back * 0.5
	var slope := (b - f) / maxf(length, 0.001)
	var cf := xf * Vector3(0, 0, length * 0.5)
	var cb := xf * Vector3(0, 0, -length * 0.5)
	var nf := (xf.basis * Vector3(0, 0, 1)).normalized()
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), sin(a0), 0)
		var d1 := Vector3(cos(a1), sin(a1), 0)
		var n0 := (xf.basis * Vector3(d0.x, d0.y, slope)).normalized()
		var n1 := (xf.basis * Vector3(d1.x, d1.y, slope)).normalized()
		var p0 := xf * (d0 * f + Vector3(0, 0, length * 0.5))
		var p1 := xf * (d1 * f + Vector3(0, 0, length * 0.5))
		var q0 := xf * (d0 * b - Vector3(0, 0, length * 0.5))
		var q1 := xf * (d1 * b - Vector3(0, 0, length * 0.5))
		_tri(q0, q1, p1, n0, n1, n1, col)
		_tri(q0, p1, p0, n0, n1, n0, col)
		_tri(cf, p0, p1, nf, nf, nf, col)
		_tri(cb, q1, q0, -nf, -nf, -nf, col)


## One entry of assets/data/machines.json.
func part(d: Dictionary, trim: Color) -> void:
	var s: Array = d.size
	var p: Array = d.pos
	var r: Array = d.rot
	var xf := Transform3D(Basis.from_euler(Vector3(r[0], r[1], r[2])), Vector3(p[0], p[1], p[2]))
	var col: Color = trim if d.color == "trim" else Color(String(d.color))
	if d.has("round"):
		tube(s[0], s[1], s[2], xf, col, int(d.round))
	else:
		box(Vector3(s[0], s[1], s[2]), xf, col, d.get("bevel", -1.0), Vector2(d.get("tx", 1.0), d.get("tz", 1.0)))


## Shorthand for props: centre position and optional rotation.
func b(sx: float, sy: float, sz: float, x: float, y: float, z: float, col: Color, rot := Vector3.ZERO, bevel := -1.0, taper := Vector2.ONE) -> void:
	box(Vector3(sx, sy, sz), Transform3D(Basis.from_euler(rot), Vector3(x, y, z)), col, bevel, taper)


## Upright cylinder.
func c(top: float, bottom: float, h: float, x: float, y: float, z: float, col: Color, sides := 18) -> void:
	tube(top, bottom, h, Transform3D(Basis.from_euler(Vector3(-PI / 2, 0, 0)), Vector3(x, y, z)), col, sides)


static var _noise: FastNoiseLite


## Surface of revolution roughened by noise. profile holds (radius, height) from the bottom up.
func lathe(profile: PackedVector2Array, sides: int, rough: float, tone: Callable, seed_at := 0.0, offset := Vector3.ZERO, lean := 0.0, flat := false) -> void:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.frequency = 0.55
		_noise.fractal_octaves = 4
	var rows := profile.size()
	var pts := PackedVector3Array()
	for i in rows:
		var r := profile[i].x
		var y := profile[i].y
		for j in sides:
			var a := TAU * j / sides
			var d := Vector3(cos(a), 0, sin(a))
			var big := _noise.get_noise_3d(d.x * 1.8 + seed_at, y * 0.5, d.z * 1.8)
			var small := _noise.get_noise_3d(d.x * 6.0, y * 2.0 + seed_at, d.z * 6.0)
			var k := 1.0 + (big * 1.1 + small * 0.5) * rough
			pts.append(d * r * k + Vector3(y * lean, y + (big * rough * 0.7 if r > 0.02 else 0.0), 0) + offset)
	var smooth := PackedVector3Array()
	smooth.resize(pts.size())
	var quad := func(i: int, j: int) -> Array:
		var j2 := (j + 1) % sides
		return [i * sides + j, i * sides + j2, (i + 1) * sides + j2, (i + 1) * sides + j]
	var face := func(q: Array) -> Vector3:
		return (pts[q[2]] - pts[q[0]]).cross(pts[q[1]] - pts[q[0]]) + (pts[q[3]] - pts[q[0]]).cross(pts[q[2]] - pts[q[0]])
	if not flat:
		for i in rows - 1:
			for j in sides:
				var q: Array = quad.call(i, j)
				var n: Vector3 = face.call(q)
				for v: int in q:
					smooth[v] += n
	for i in rows - 1:
		for j in sides:
			var q: Array = quad.call(i, j)
			var fn: Vector3 = (face.call(q) as Vector3).normalized()
			var n: Array = q.map(func(v: int) -> Vector3: return fn if flat else smooth[v].normalized())
			var low: Color = tone.call(profile[i].y)
			var high: Color = tone.call(profile[i + 1].y)
			var col := low.lerp(high, 0.5)
			_tri(pts[q[0]], pts[q[2]], pts[q[1]], n[0], n[2], n[1], col)
			_tri(pts[q[0]], pts[q[3]], pts[q[2]], n[0], n[3], n[2], col)


func commit(mesh: ArrayMesh, mat: Material) -> ArrayMesh:
	if verts.is_empty():
		return mesh
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	return mesh
