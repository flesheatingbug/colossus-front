class_name Wild
extends Field
## Open country: rolling ground, a hazard layer, scattered stones and a rocky edge.

var look := {} ## Textures and colours; each terrain fills this in.
var relief := 0.5
var sink := {} ## How far each hazard lies below the ground.
var stone := "#7f8d9a"
var ground_material: ShaderMaterial


func noise(offset: int, scale: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = int(rng.seed) + offset
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 1.0 / scale
	n.fractal_octaves = 2
	return n


## Marks hazards wherever test returns a code.
func _mark(test: Callable) -> void:
	for y in FGRID.y:
		for x in FGRID.x:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) * FINE - HALF
			if clear_of(p, 2.0):
				var code: int = test.call(p)
				if code != SAFE:
					hazards[y * FGRID.x + x] = code


## Calls place on a loose grid of points outside the starting areas.
func _each(step: float, place: Callable) -> void:
	var y := -HALF.y + 4.0
	while y < HALF.y:
		var x := -HALF.x + 3.0
		while x < HALF.x:
			var p := Vector2(x + rng.randf_range(-0.28, 0.28) * step, y + rng.randf_range(-0.28, 0.28) * step)
			if clear_of(p):
				place.call(p)
			x += step
		y += step


func _shape_land() -> void:
	var a := noise(91, 34.0)
	var b := noise(92, 13.0)
	heights.resize(FGRID.x * FGRID.y)
	for y in FGRID.y:
		for x in FGRID.x:
			var i := y * FGRID.x + x
			var p := Vector2(x, y) * FINE - HALF
			var h := (a.get_noise_2dv(p) * 1.2 + b.get_noise_2dv(p) * 0.5) * relief + _extra_height(p)
			var drop: float = sink.get(int(hazards[i]), 0.0)
			if drop > 0.0:
				h = -drop + h * 0.1
			if has_base:
				var out := (p - Vector2(0, base_y)).abs() - Base.HALF
				h *= clampf(maxf(out.x, out.y) / 7.0 - 0.3, 0.0, 1.0)
			heights[i] = h * clampf((HALF.y - 22.0 - absf(p.y)) / 9.0, 0.0, 1.0)
	for pass_ in 2:
		var s := heights.duplicate()
		for y in range(1, FGRID.y - 1):
			for x in range(1, FGRID.x - 1):
				var i := y * FGRID.x + x
				heights[i] = (s[i] * 2.0 + s[i - 1] + s[i + 1] + s[i - FGRID.x] + s[i + FGRID.x]) / 6.0


func _extra_height(_p: Vector2) -> float:
	return 0.0


func _make_mask() -> ImageTexture:
	var img := Image.create(200, 248, false, Image.FORMAT_RGB8)
	for y in 248:
		for x in 200:
			var p := Vector2(x - 99.5, y - 123.5)
			var h := hazard(p)
			var pad := absf(p.x) < 45.0 and absf(p.y) > HALF.y - 21.0 and absf(p.y) < HALF.y - 1.0
			img.set_pixel(x, y, Color(1.0 if h in [LAVA, QUICKSAND, ICE, WATER, BOG] else 0.0, 1.0 if h == TRAIL else 0.0, 1.0 if pad else 0.0))
	# soften, so edges can be broken up by the shader
	img.resize(58, 72, Image.INTERPOLATE_BILINEAR)
	img.resize(200, 248, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(img)


func _ground() -> void:
	_shape_land()
	ground_material = ShaderMaterial.new()
	ground_material.shader = load("res://shaders/wild.gdshader")
	for slot: String in ["base", "path", "haz"]:
		ground_material.set_shader_parameter(slot + "_tex", Mats.picture(look[slot] + "_albedo"))
		ground_material.set_shader_parameter(slot + "_nrm", Mats.picture(look[slot] + "_normal"))
	for k: String in ["base_a", "base_b", "path_col", "haz_col"]:
		ground_material.set_shader_parameter(k, Color(String(look[k])))
	ground_material.set_shader_parameter("kind", home)
	ground_material.set_shader_parameter("slab", Mats.picture("slab_albedo"))
	ground_material.set_shader_parameter("noise", Mats.picture("noise"))
	ground_material.set_shader_parameter("mask", _make_mask())
	var step := 1.0 if Settings.quality == 2 else 2.0
	var nx := int(200 / step)
	var ny := int(248 / step)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for y in ny + 1:
		for x in nx + 1:
			var p := Vector2(x * step - 100.0, y * step - 124.0)
			v.append(on_ground(p))
			n.append(Vector3(height(p - Vector2(1, 0)) - height(p + Vector2(1, 0)), 2.0, height(p - Vector2(0, 1)) - height(p + Vector2(0, 1))).normalized())
			if x < nx and y < ny:
				var i := y * (nx + 1) + x
				idx.append_array(PackedInt32Array([i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, ground_material)
	_mesh_node(mesh, Vector3.ZERO)
	var far := PlaneMesh.new()
	far.size = Vector2(560, 600)
	far.material = ground_material
	_mesh_node(far, Vector3(0, -0.7, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floor_body()


## Many copies of one mesh. Each entry is [position, turn, scale, tint].
func _scatter(mesh: Mesh, list: Array, shadows := true) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		var e: Array = list[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0, e[1], 0)) * Basis.from_scale(e[2]), e[0]))
		mm.set_instance_color(i, e[3])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _stones(count: int) -> void:
	var lists := [[], [], []]
	for i in int(count * [0.35, 0.7, 1.0][Settings.quality]):
		var p := Vector2(rng.randf_range(-HALF.x, HALF.x), rng.randf_range(-HALF.y + 22, HALF.y - 22))
		if hazard(p) in [LAVA, ICE] or in_base(p, 1.0):
			continue
		var s := pow(rng.randf(), 4.0) * 0.8 + 0.07
		lists[i % 3].append([on_ground(p, -s * 0.15), rng.randf() * TAU, Vector3(s, s * rng.randf_range(0.6, 1.0), s), Color.WHITE])
	for i in 3:
		_scatter(Props.named("stone%s%d" % [stone, i]), lists[i])


## Rings the field so its edge looks natural.
func _edge(ids: Array, low: float, high: float) -> void:
	var lists := {}
	for i in 170:
		var side := i % 4
		var t := rng.randf_range(-1.0, 1.0)
		var out := rng.randf_range(4.0, 26.0)
		var p := Vector2(t * (HALF.x + 26), (HALF.y + out) * (1 if side == 0 else -1)) if side < 2 else Vector2((HALF.x + out) * (1 if side == 2 else -1), t * (HALF.y + 26))
		var s := rng.randf_range(low, high) * (0.8 + out / 40.0)
		var id: String = ids[i % ids.size()]
		if not lists.has(id):
			lists[id] = []
		lists[id].append([Vector3(p.x, -0.6, p.y), rng.randf() * TAU, Vector3(s, s * rng.randf_range(0.8, 1.7), s), Color.WHITE])
	for id: String in lists:
		_scatter(Props.named(id), lists[id])


func _tufts(count: int, tones: Array, avoid: Array) -> void:
	var list := []
	for i in int(count * [0.2, 0.55, 1.0][Settings.quality]):
		var p := Vector2(rng.randf_range(-HALF.x, HALF.x), rng.randf_range(-HALF.y + 22, HALF.y - 22))
		if hazard(p) in avoid or in_base(p, 0.5):
			continue
		var s := rng.randf_range(0.5, 1.15)
		list.append([on_ground(p, -0.05), rng.randf() * TAU, Vector3(s, s * rng.randf_range(0.7, 1.2), s), Color(String(tones[rng.randi() % tones.size()])).srgb_to_linear()])
	_scatter(_tuft_mesh(), list, false)


static var _tuft: ArrayMesh


static func _tuft_mesh() -> ArrayMesh:
	if _tuft:
		return _tuft
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for k in 5:
		var a := k * 1.257
		var side := Vector3(cos(a), 0, sin(a)) * 0.62
		var out := Vector3(-sin(a), 0, cos(a)) * 0.75
		for q: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			v.append(side * q.x + out * q.y + Vector3(0, q.y * 0.85, 0))
			n.append(Vector3.UP)
			var g := 0.55 + q.y * 0.9
			c.append(Color(g, g, g))
			uv.append(Vector2(q.x * 0.5 + 0.5, 1.0 - q.y))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	_tuft = ArrayMesh.new()
	_tuft.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_tuft.surface_set_material(0, Mats.named("blades"))
	return _tuft
