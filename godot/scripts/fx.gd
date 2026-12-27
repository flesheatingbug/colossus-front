class_name Fx
extends Node3D
## Smoke, fire, sparks, flashes, scorch marks and falling debris.

var systems := {}
var lights: Array[Dictionary] = []
var decals: Array[Decal] = []
var chunks: Array[RigidBody3D] = []
var rings: Array[Dictionary] = []
var prints: Array[Decal] = []
var next := {"light": 0, "decal": 0, "chunk": 0, "ring": 0, "print": 0}
var amount := 1.0
var rubble_tones := ["#8a847a", "#77726a", "#6b4c40", "#5f6268"]


func _ready() -> void:
	amount = [0.45, 0.75, 1.0][Settings.quality]
	_system("smoke", 1100, 3.4, "smoke", {"growth": 3.2, "opacity": 0.55})
	_system("dust", 700, 1.7, "smoke", {"growth": 2.6, "opacity": 0.5})
	_system("fire", 900, 0.75, "fire", {"growth": 1.5})
	_system("spark", 900, 0.7, "fire", {"growth": -0.6, "stretch": true})
	for i in 10:
		var l := OmniLight3D.new()
		l.visible = false
		l.omni_attenuation = 1.2
		add_child(l)
		lights.append({"node": l, "t": 0.0, "life": 1.0, "energy": 0.0})
	for i in 60:
		var d := Decal.new()
		d.texture_albedo = load("res://assets/textures/scorch.png")
		d.visible = false
		d.cull_mask = 1
		add_child(d)
		decals.append(d)
	for i in [0, 60, 130][Settings.quality]:
		var d := Decal.new()
		d.texture_albedo = load("res://assets/textures/footprint.png")
		d.visible = false
		d.cull_mask = 1
		add_child(d)
		prints.append(d)
	_make_chunks()
	for i in 8:
		var m := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.93
		torus.outer_radius = 1.0
		torus.rings = 48
		torus.ring_segments = 6
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		torus.material = mat
		m.mesh = torus
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		rings.append({"node": m, "mat": mat, "t": 1.0, "size": 1.0})


func _system(id: String, count: int, life: float, shader: String, params: Dictionary) -> void:
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = life
	p.emitting = false
	p.local_coords = false
	p.fixed_fps = 0
	p.interpolate = false
	p.visibility_aabb = AABB(Vector3(-200, -5, -200), Vector3(400, 120, 400))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var move := ShaderMaterial.new()
	move.shader = load("res://shaders/particle_move.gdshader")
	move.set_shader_parameter("life", life)
	p.process_material = move
	var quad := QuadMesh.new()
	var draw := ShaderMaterial.new()
	draw.shader = load("res://shaders/%s.gdshader" % shader)
	draw.set_shader_parameter("sheet", load("res://assets/textures/%s.png" % shader))
	for k: String in params:
		draw.set_shader_parameter(k, params[k])
	draw.render_priority = 1 if shader == "fire" else 0
	quad.material = draw
	p.draw_pass_1 = quad
	add_child(p)
	systems[id] = p


func emit(id: String, at: Vector3, vel: Vector3, size: float, color := Color.WHITE, drag := 1.0, gravity := 0.0) -> void:
	var p: GPUParticles3D = systems[id]
	p.emit_particle(Transform3D(Basis(), at), vel, color, Color(size, drag, gravity, 0.0),
			GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_ROTATION_SCALE | GPUParticles3D.EMIT_FLAG_VELOCITY | GPUParticles3D.EMIT_FLAG_COLOR | GPUParticles3D.EMIT_FLAG_CUSTOM)


func _spray(speed: float, up := 1.0) -> Vector3:
	var a := randf() * TAU
	var s := randf() * speed
	return Vector3(cos(a) * s, randf() * speed * up, sin(a) * s)


func _count(n: float) -> int:
	var x := n * amount
	return int(x) + (1 if randf() < x - int(x) else 0)


func sparks(at: Vector3, n: int, speed := 12.0, color := Color(1.0, 0.55, 0.2)) -> void:
	for i in _count(n):
		emit("spark", at, _spray(speed, 0.9), randf_range(0.10, 0.26), color, 1.2, 18.0)


func puff(at: Vector3, n: float, size := 1.0, tone := 0.3, speed := 2.0, tint := Color.TRANSPARENT) -> void:
	for i in _count(n):
		emit("dust", at, _spray(speed, 0.6), size * randf_range(0.6, 1.3), tint if tint.a > 0.0 else Color(tone, tone * 0.97, tone * 0.93), 1.8, -0.5)


func flame(at: Vector3, vel: Vector3, size := 1.0) -> void:
	emit("fire", at, vel, size, Color.WHITE, 1.5, -3.0)


func smoke(at: Vector3, size := 1.0, tone := 0.10, rise := 2.0) -> void:
	if randf() < amount:
		emit("smoke", at, Vector3(randf_range(-0.6, 0.6), rise, randf_range(-0.6, 0.6)), size, Color(tone, tone, tone), 0.5, -0.4)


func flash(at: Vector3, energy: float, reach: float, life := 0.1, color := Color(1.0, 0.62, 0.28)) -> void:
	var l := lights[next.light]
	next.light = (next.light + 1) % lights.size()
	var node: OmniLight3D = l.node
	node.position = at
	node.light_color = color
	node.omni_range = reach
	node.visible = true
	l.t = life
	l.life = life
	l.energy = energy


func muzzle(at: Vector3, dir: Vector3, big: bool, color := Color(1.0, 0.62, 0.28)) -> void:
	flash(at + dir * 0.6, 7.0 if big else 3.0, 14.0 if big else 8.0, 0.08, color)
	for i in _count(5 if big else 2):
		emit("fire", at + dir * randf_range(0, 0.6), dir * randf_range(4, 14), randf_range(0.4, 0.8) * (1.5 if big else 0.8), color.lightened(0.3), 6.0, 0.0)
	if big:
		sparks(at, 5, 9.0)
		for i in _count(3):
			emit("dust", at, dir * randf_range(3, 8) + _spray(1.5), randf_range(0.6, 1.0), Color(0.22, 0.21, 0.2), 3.0, -0.6)


func boom(at: Vector3, size: float) -> void:
	flash(at + Vector3.UP * 1.5, 6.0 + size * 2.6, 14.0 + size * 4.0, 0.28 + size * 0.02)
	for i in _count(5 + size * 2.2):
		emit("fire", at + _spray(size * 0.22), _spray(size * 2.4, 1.1), randf_range(0.5, 1.0) * size * 0.5, Color.WHITE, 3.2, -2.0)
	for i in _count(3 + size * 1.7):
		emit("smoke", at + _spray(size * 0.2), _spray(size * 0.9, 1.4), randf_range(0.7, 1.2) * size * 0.42, Color(0.09, 0.085, 0.08), 1.3, -0.5)
	sparks(at + Vector3.UP * 0.5, int(6 + size * 4), 9.0 + size * 2.4)
	if size > 3.4:
		var r := rings[next.ring]
		next.ring = (next.ring + 1) % rings.size()
		r.t = 0.0
		r.size = size * 2.3
		(r.node as MeshInstance3D).position = Vector3(at.x, at.y - 0.5, at.z)
	if at.y < 4.0:
		scorch(at, size * randf_range(1.5, 2.1))


func scorch(at: Vector3, size: float) -> void:
	var d := decals[next.decal]
	next.decal = (next.decal + 1) % decals.size()
	d.position = Vector3(at.x, at.y - 1.0, at.z)
	d.rotation.y = randf() * TAU
	d.size = Vector3(size, 2.6, size)
	d.visible = true


func footprint(at: Vector3, turn: float, size: float, strength: float) -> void:
	if prints.is_empty() or strength <= 0.0:
		return
	var d := prints[next.print]
	next.print = (next.print + 1) % prints.size()
	d.position = at
	d.rotation.y = turn + PI
	d.size = Vector3(size, 1.4, size)
	d.modulate = Color(1, 1, 1, strength)
	d.visible = true


## A red ring where something is about to land.
func warn(at: Vector3, radius: float, seconds: float) -> void:
	var m := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	torus.rings = 40
	torus.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.albedo_color = Color(3.0, 0.16, 0.04, 0.85)
	torus.material = mat
	m.mesh = torus
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at
	m.scale = Vector3(radius * 1.35, 0.4, radius * 1.35)
	add_child(m)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(radius, 0.4, radius), seconds)
	tw.tween_callback(m.queue_free)


# ----- debris with real physics -----

func _make_chunks() -> void:
	var meshes: Array[ArrayMesh] = []
	for i in 6:
		var g := Geo.new()
		var tone := Color(String(rubble_tones[i % rubble_tones.size()]))
		g.b(randf_range(0.8, 1.5), randf_range(0.35, 0.8), randf_range(0.6, 1.1), 0, 0, 0, tone, Vector3.ZERO, 0.05, Vector2(randf_range(0.6, 1), randf_range(0.6, 1)))
		g.b(0.5, 0.4, 0.5, randf_range(-0.5, 0.5), 0.2, randf_range(-0.3, 0.3), tone.darkened(0.15), Vector3(randf(), randf(), randf()), 0.03)
		meshes.append(g.commit(ArrayMesh.new(), Mats.named("rubble")))
	for i in [40, 90, 150][Settings.quality]:
		var b := RigidBody3D.new()
		var s := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.0, 0.5, 0.8)
		s.shape = box
		b.add_child(s)
		var m := MeshInstance3D.new()
		m.mesh = meshes.pick_random()
		b.add_child(m)
		b.collision_layer = 2
		b.collision_mask = 1 | 2
		b.mass = 40.0
		b.freeze = true
		b.visible = false
		add_child(b)
		chunks.append(b)


func debris(at: Vector3, spread: Vector3, n: int, force: float) -> void:
	for i in _count(n):
		var b := chunks[next.chunk]
		next.chunk = (next.chunk + 1) % chunks.size()
		b.freeze = false
		b.visible = true
		var place := at + Vector3(randf_range(-1, 1) * spread.x, randf() * spread.y, randf_range(-1, 1) * spread.z)
		PhysicsServer3D.body_set_state(b.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.from_euler(Vector3(randf() * 6, randf() * 6, randf() * 6)), place))
		b.global_transform.origin = place
		var away := (place - at) * Vector3(1, 0, 1)
		b.linear_velocity = away.normalized() * randf_range(0.3, 1.0) * force + Vector3.UP * randf_range(0.2, 0.9) * force
		b.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))


func _process(delta: float) -> void:
	for l in lights:
		if l.t > 0.0:
			l.t -= delta
			var k := maxf(l.t / l.life, 0.0)
			(l.node as OmniLight3D).light_energy = l.energy * k * k
			(l.node as OmniLight3D).visible = l.t > 0.0
	for r in rings:
		var node: MeshInstance3D = r.node
		r.t += delta / 0.45
		node.visible = r.t < 1.0
		if node.visible:
			var s: float = 1.0 + float(r.size) * sqrt(r.t)
			node.scale = Vector3(s, 0.5, s)
			(r.mat as StandardMaterial3D).albedo_color = Color(1.0, 0.7, 0.45) * (0.5 * (1.0 - float(r.t)))
