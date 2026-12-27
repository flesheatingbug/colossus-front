class_name Mech
extends Node3D
## A war machine: its jointed body, and the state the battle works with.

static var _designs: Array = []
static var _meshes := {}

var kind: Dictionary
var index := 0
var team := 0
var color := Color.WHITE

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var facing := 0.0
var aim := 0.0
var radius := 2.0
var armour := 100.0
var armour_full := 100.0
var heat := 0.0
var shut_down := false
var coolant := true
var ammo := 0
var cooldown := [0.0, 0.0]
var speed := 10.0
var cooling := 15.0
var damage_scale := 1.0
var alive := true
var kills := 0
var side := 1.0
var hold := Vector2.ZERO
var ground := 0.0
var last_hazard := 0

var unit := {} ## The campaign's record of this machine.

# steering memory
var target: Mech
var siege: Obstacle ## A turret or capitol to go for instead, when it is nearer.
var think := 0.0
var strafe := 1.0
var blocked_by: Obstacle
var aim_error := 0.0
var sidestep := 0.0
var jam := 0.0
var path_dir := Vector2.ZERO
var path_time := 0.0

var stride := 0.0
var kick := 0.0
var hit_glow := 0.0
var wreck_time := 0.0
var size := 1.0
var hip := 1.5
var width := 1.5
var torso: MeshInstance3D
var legs: Array[MeshInstance3D] = []
var ring: MeshInstance3D
var headlight: SpotLight3D


static func design(i: int) -> Dictionary:
	if _designs.is_empty():
		_designs = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/machines.json"))
	return _designs[i]


static func meshes(i: int, trim: Color) -> Dictionary:
	var key := "%d%s" % [i, trim.to_html()]
	if not _meshes.has(key):
		var d := design(i)
		var paint := trim.lerp(Color("#2a2a2c"), 0.22)
		var made := {}
		for id: String in ["torso", "thigh", "shin"]:
			var g := Geo.new()
			for p: Dictionary in d[id]:
				g.part(p, paint)
			made[id] = g.commit(ArrayMesh.new(), Mats.named("metal"))
		var l := Geo.new()
		for p: Dictionary in d.lights:
			l.part(p, paint)
		l.commit(made.torso, Mats.named("glow"))
		_meshes[key] = made
	return _meshes[key]


func setup(i: int, team_id: int, trim: Color, terrain := 4) -> void:
	index = i
	kind = GameData.MACHINES[i]
	team = team_id
	color = trim
	var d := design(i)
	var m := meshes(i, trim)
	size = float(kind.scale) * 1.25
	hip = d.hip
	width = d.width
	scale = Vector3.ONE * size
	torso = MeshInstance3D.new()
	torso.mesh = m.torso
	torso.position.y = hip
	torso.layers = 2 # scorch marks and footprints only land on layer 1
	add_child(torso)
	var four: bool = int(d.legs) == 4
	for n in int(d.legs):
		var thigh := MeshInstance3D.new()
		thigh.mesh = m.thigh
		thigh.layers = 2
		thigh.position = Vector3((-1.0 if n % 2 else 1.0) * (float(d.hip_x) + (0.35 if four else 0.0)), hip, (0.8 if n < 2 else -0.8) if four else 0.0)
		thigh.rotation.x = 0.5
		var shin := MeshInstance3D.new()
		shin.mesh = m.shin
		shin.layers = 2
		shin.position.y = -float(d.leg)
		shin.rotation.x = -0.95
		thigh.add_child(shin)
		add_child(thigh)
		legs.append(thigh)
	armour_full = float(kind.armour) * 1.9
	armour = armour_full
	ammo = roundi(float(kind.ammo) * 1.4)
	radius = 1.5 * size
	var at_home := 1.15 if int(kind.home) == terrain else 1.0
	speed = float(kind.speed) * at_home * 1.08
	cooling = float(kind.cooling) * at_home
	cooldown = [randf() * 0.5, randf_range(1, 2)]
	stride = randf() * 6.0
	strafe = 1.0 if randf() < 0.5 else -1.0


func add_battle_parts(tint: Color) -> void:
	ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.94
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(tint, 0.75)
	t.material = mat
	ring.mesh = t
	ring.scale = Vector3(1.75, 0.25, 1.75)
	ring.position.y = 0.3
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	headlight = SpotLight3D.new()
	headlight.position = Vector3(0, 1.3, 2.7)
	headlight.rotation = Vector3(-0.2, PI, 0)
	headlight.light_color = Color(1.0, 0.92, 0.78)
	headlight.light_energy = 5.0
	headlight.spot_range = 34.0
	headlight.spot_angle = 27.0
	headlight.spot_attenuation = 0.9
	torso.add_child(headlight)


func set_led(led: bool) -> void:
	if headlight:
		headlight.light_energy = 75.0 if led else 16.0
		headlight.spot_range = 46.0 if led else 26.0
		headlight.shadow_enabled = led and Settings.quality >= 1
	if ring:
		((ring.mesh as TorusMesh).material as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.85) if led else Color(color, 0.7)


func weapon(slot: int) -> Dictionary:
	return GameData.WEAPONS[kind.weapons[slot]]


func forward() -> Vector2:
	return Vector2(sin(aim), cos(aim))


func muzzle() -> Vector3:
	side = -side
	var f := forward()
	var off := Vector2(f.y, -f.x) * (width * 0.5 + 0.4) * size * side * 0.75
	var p := pos + off + f * 2.6 * size
	return Vector3(p.x, ground + (hip + 0.75) * size, p.y)


func turn_to(angle: float, delta: float) -> void:
	var most := (4.6 - float(kind.scale) * 1.4) * delta
	aim += clampf(angle_difference(aim, angle), -most, most)


func animate(delta: float) -> void:
	if not alive:
		return
	var moving := minf(1.0, vel.length() / 4.0)
	var s := sin(stride)
	position = Vector3(pos.x, ground + absf(cos(stride)) * 0.16 * moving * float(kind.scale), pos.y)
	rotation.y = facing
	kick *= exp(-delta * 11.0)
	hit_glow = maxf(0.0, hit_glow - delta * 1.2)
	torso.set_instance_shader_parameter("hit", hit_glow)
	var turn := angle_difference(facing, aim)
	torso.rotation = Vector3(0.28 if shut_down else sin(stride * 2.0) * 0.012 * moving, turn, sin(stride) * 0.03 * moving)
	torso.position = Vector3(-sin(turn) * kick * 0.55, hip - (0.25 if shut_down else 0.0), -cos(turn) * kick * 0.55)
	for i in legs.size():
		var e := -1.0 if (i % 2 == 1) != (i > 1) else 1.0
		legs[i].rotation.x = 0.5 + s * 0.5 * moving * e
		(legs[i].get_child(0) as Node3D).rotation.x = -0.95 - maxf(0.0, -cos(stride) * e) * 0.55 * moving - s * 0.12 * moving * e


func become_wreck() -> void:
	alive = false
	wreck_time = randf_range(10, 16)
	var burnt := Mats.named("burnt")
	for m: MeshInstance3D in [torso] + legs + legs.map(func(l: Node) -> Node: return l.get_child(0)):
		m.set_instance_shader_parameter("hit", 0.0)
		m.material_override = burnt
	if ring:
		ring.queue_free()
		headlight.queue_free()
	position.y = ground - 0.1
	var tw := create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(torso, "position", Vector3(0, hip * 0.5, 0), 0.4)
	tw.tween_property(torso, "rotation", Vector3(randf_range(0.15, 0.4), torso.rotation.y + randf_range(-0.6, 0.6), randf_range(-0.35, 0.35)), 0.4)
	for i in legs.size():
		tw.tween_property(legs[i], "position:y", hip * 0.5, 0.4)
		tw.tween_property(legs[i], "rotation", Vector3(randf_range(0.9, 1.35), 0, (-1.0 if i % 2 else 1.0) * randf_range(0.3, 0.6)), 0.4)
		tw.tween_property(legs[i].get_child(0), "rotation:x", -randf_range(1.6, 2.1), 0.4)
