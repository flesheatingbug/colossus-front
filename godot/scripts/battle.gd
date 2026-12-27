class_name Battle
extends Node3D
## One battle: movement, weapons, heat, enemy decisions and the camera.

signal finished(won: bool, mine_left: int, foes_left: int)
signal message(text: String, seconds: float)

const TIME_LIMIT := 360.0

class Shot:
	var kind := ""
	var weapon: Dictionary
	var owner: Mech
	var team := 0
	var at := Vector3.ZERO
	var vel := Vector3.ZERO
	var life := 1.0
	var angle := 0.0
	var speed := 0.0
	var target: Mech

var field: Field
var environment: Environment
var fx := Fx.new()
var camera := Camera3D.new()
var mechs: Array[Mech] = []
var shots: Array[Shot] = []
var beams: Array[Dictionary] = []
var burning: Array[Obstacle] = []
var me: Mech
var order := "charge"
var autopilot := false
var time_left := TIME_LIMIT
var over := 0.0
var won := false
var difficulty := 1
var shake := 0.0
var pain := 0.0
var slow := 0.0
var zoom := 1.0
var look := Vector2.ZERO
var aim_point := Vector2.ZERO
var pad_aim := false
var tracers: MultiMeshInstance3D
var rockets: MultiMeshInstance3D
var rain: GPUParticles3D
var rain_height := 36.0
var base: Base
var siege: Array[Obstacle] = [] ## What attackers go for besides machines.
var defending := false ## The player's side holds the ground.
var militia := false
var unfinished := false ## The player left it to be worked out.
var title := ""



func setup(options: Dictionary) -> void:
	difficulty = options.get("difficulty", 1)
	var terrain: int = options.get("terrain", 4)
	field = GameData.make_field(terrain)
	add_child(field)
	defending = options.get("defending", false)
	militia = options.get("foes_empire", 1) < 0
	var plan: Dictionary = options.get("base", {})
	field.has_base = int(plan.get("fort", 0)) > 0 or plan.get("capitol", false) or plan.get("factory", false)
	field.base_y = 56.0 if defending else -56.0
	field.generate(options.get("seed", randi()))
	field.building_fell.connect(_on_building_fell)
	fx.rubble_tones = field.rubble_tones
	add_child(fx)
	var env := WorldEnvironment.new()
	environment = Settings.make_environment(terrain)
	env.environment = environment
	add_child(env)
	add_child(Settings.make_moon(terrain))
	_make_shots()
	_make_weather(terrain)
	var mine: Array = options.get("mine", [3])
	var foes: Array = options.get("foes", [3])
	var colors := [GameData.empire(options.get("mine_empire", 0)).color, GameData.empire(options.get("foes_empire", 1)).color]
	if field.has_base:
		var holder := 0 if defending else 1
		base = Base.raise(field, plan, holder, colors[holder], -1.0 if defending else 1.0)
		siege.append_array(base.turrets)
		if base.capitol:
			siege.append(base.capitol)
	_line_up(mine, 0, colors[0])
	_line_up(foes, 1, colors[1])
	camera.fov = 42
	camera.far = 420
	add_child(camera)
	camera.make_current()
	_lead(mechs[0])
	look = me.pos + Vector2(0, -8)
	aim_point = me.pos + Vector2(0, -20)
	_move_camera(1.0)
	title = options.get("title", field.goal)
	if defending and not base_empty():
		order = "hold"
	_say(title, 2.8)


func base_empty() -> bool:
	return base == null or base.turrets.is_empty()


func holders() -> int:
	return 0 if defending else 1


## A list entry is a machine number, or one of the campaign's units.
func _line_up(list: Array, team: int, color: Color) -> void:
	var s := 1.0 if team == 0 else -1.0
	for i in list.size():
		var m := Mech.new()
		var unit: Dictionary = list[i] if list[i] is Dictionary else {"kind": list[i], "hp": 1.0, "kills": 0}
		m.setup(unit.kind, team, color, field.home)
		m.unit = unit
		m.armour = m.armour_full * float(unit.hp)
		m.kills = unit.kills
		m.cooling *= field.cooling
		var row := i / 5
		var in_row := mini(5, list.size() - row * 5)
		m.pos = Vector2((i % 5 - (in_row - 1) * 0.5) * 15.0, s * (City.HALF.y - 15.0 + row * 9.0))
		m.hold = m.pos
		if team == holders() and not base_empty():
			m.hold = Vector2(m.pos.x * 0.75, field.base_y + s * (28.0 + row * 7.0))
		m.facing = PI if team == 0 else 0.0
		m.aim = m.facing
		if team == 1:
			m.damage_scale = [0.7, 1.0, 1.15][difficulty]
		m.damage_scale *= 1.0 + mini(m.kills, 5) * 0.04
		m.add_battle_parts(color)
		m.set_led(false)
		add_child(m)
		mechs.append(m)


func _make_shots() -> void:
	var make := func(mesh: Mesh, count: int) -> MultiMeshInstance3D:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = count
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-150, -5, -150), Vector3(300, 100, 300))
		add_child(node)
		return node
	var streak := CapsuleMesh.new()
	streak.radius = 0.5
	streak.height = 4.0
	streak.radial_segments = 8
	streak.rings = 2
	streak.material = Mats.named("hot")
	tracers = make.call(streak, 420)
	var g := Geo.new()
	g.tube(0.12, 0.26, 0.3, Transform3D(Basis(), Vector3(0, 0, 0.6)), Color("#8a2a1c"), 10)
	g.tube(0.26, 0.26, 0.9, Transform3D(), Color("#c8ccd2"), 10)
	g.b(0.7, 0.03, 0.25, 0, 0, -0.4, Color("#50555c"))
	g.b(0.03, 0.7, 0.25, 0, 0, -0.4, Color("#50555c"))
	rockets = make.call(g.commit(ArrayMesh.new(), Mats.named("metal")), 120)


func _make_weather(terrain: int) -> void:
	# [count, lifetime, size, colour, slowest, fastest, spread, direction]
	var kinds := {
		4: [2600, 0.8, Vector2(0.025, 1.5), Color(0.7, 0.8, 1.0, 0.16), 44, 54, 1.5, Vector3(0.12, -1, 0.05)],
		0: [2200, 7.0, Vector2(0.13, 0.13), Color(0.85, 0.92, 1.0, 0.75), 4, 8, 22, Vector3(0.5, -1, 0.2)],
		3: [700, 6.0, Vector2(0.10, 0.10), Color(5.0, 1.0, 0.16, 1.0), 1.5, 4, 40, Vector3(0.3, 1, 0.1)],
		1: [90, 7.0, Vector2(0.12, 0.12), Color(2.2, 3.0, 0.7, 1.0), 0.3, 1.0, 180, Vector3(0, 1, 0)],
	}
	if not kinds.has(terrain):
		return
	var k: Array = kinds[terrain]
	rain = GPUParticles3D.new()
	rain.amount = maxi(20, int(k[0] * [0.2, 0.55, 1.0][Settings.quality]))
	rain.lifetime = k[1]
	rain.preprocess = k[1]
	rain.visibility_aabb = AABB(Vector3(-70, -60, -70), Vector3(140, 120, 140))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var low := terrain == 3 or terrain == 1
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(50, 3 if low else 2, 42)
	p.direction = k[7]
	p.spread = k[6]
	p.initial_velocity_min = k[4]
	p.initial_velocity_max = k[5]
	p.gravity = Vector3.ZERO
	if terrain != 4:
		p.turbulence_enabled = true
		p.turbulence_noise_strength = 1.2
		p.turbulence_noise_scale = 3.0
		p.scale_min = 0.4
		p.scale_max = 1.2
	rain.process_material = p
	var q := QuadMesh.new()
	q.size = k[2]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = k[3]
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if terrain == 4:
		rain.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	else:
		m.albedo_texture = load("res://assets/textures/glow.png")
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	rain.draw_pass_1 = q
	rain_height = 1.5 if low else 36.0
	add_child(rain)


func _say(text: String, seconds := 1.4) -> void:
	message.emit(text, seconds)


# ----- squad -----

func living(team: int) -> Array[Mech]:
	return mechs.filter(func(m: Mech) -> bool: return m.alive and m.team == team)


func enemies_of(team: int) -> Array[Mech]:
	return mechs.filter(func(m: Mech) -> bool: return m.alive and m.team != team)


func _lead(m: Mech) -> void:
	if me and me.alive:
		me.set_led(false)
	me = m
	me.set_led(true)


func switch_machine() -> void:
	var l := living(0)
	if l.is_empty():
		return
	_lead(l[(l.find(me) + 1) % l.size()])
	aim_point = me.pos + me.forward() * 15.0
	Sfx.play("ui")


func give_order(o: String) -> void:
	order = o
	for m in living(0):
		m.hold = m.pos
	Sfx.play("order")


func flush_coolant() -> void:
	if me.alive and me.coolant:
		me.coolant = false
		me.heat = 0.0
		me.shut_down = false
		fx.puff(Vector3(me.pos.x, 3, me.pos.y), 26, 1.0, 0.8, 6.0)
		_say("Coolant flushed", 1.0)


# ----- damage -----

func hurt(m: Mech, amount: float, by: Mech) -> void:
	if not m.alive or over > 0.0:
		return
	m.armour -= amount * (by.damage_scale if by else 1.0)
	m.hit_glow = minf(0.12, m.hit_glow + amount * 0.008)
	var at := field.on_ground(m.pos, 2.0)
	if m == me and amount > 2.0:
		Sfx.play("hurt", clampf(amount / 22.0, 0.25, 1.0))
		pain = minf(1.0, pain + amount / 45.0)
		shake = minf(2.0, shake + amount * 0.022)
	elif by == me and amount > 2.0:
		Sfx.at("clang", at, clampf(amount / 18.0, 0.35, 1.0))
	if m.armour > 0.0:
		return
	m.armour = 0.0
	Sfx.at("kill", at)
	if by == me or m == me:
		slow = 0.12
	explode(m.pos, 4.0 + float(m.kind.scale) * 4.0)
	fx.debris(at, Vector3(1, 1, 1), 6, 9.0)
	m.become_wreck()
	if by and by.team != m.team:
		by.kills += 1
	if m == me:
		_say("Machine destroyed")
		switch_machine()


func explode(p: Vector2, size: float) -> void:
	fx.boom(field.on_ground(p, 1.0), size)
	shake = minf(2.4, shake + size * 0.15 * clampf(1.4 - me.pos.distance_to(p) / 45.0, 0.0, 1.0))
	Sfx.at("bigboom" if size > 6.0 else "boom", Vector3(p.x, 1, p.y), minf(1.0, 0.35 + size / 9.0))


func splash(p: Vector2, weapon: Dictionary, team: int, by: Mech) -> void:
	var r: float = weapon.splash
	explode(p, r)
	if r > 5.0 and field is Arctic and field.hazard(p) == Field.ICE:
		(field as Arctic).break_ice(p)
		Sfx.at("crack", field.on_ground(p))
	for m in enemies_of(team):
		var d := m.pos.distance_to(p) - m.radius
		if d < r:
			hurt(m, float(weapon.damage) * (1.0 - 0.6 * maxf(0.0, d) / r), by)
	var seen := {}
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for o: Obstacle in field.near(p + Vector2(x, y) * r * 0.7):
				if not seen.has(o):
					seen[o] = true
					if not o.dead and (team < 0 or o.team != team) and o.holds(p, r * 0.8):
						hit_obstacle(o, float(weapon.damage) * 1.1, true)


func hit_obstacle(o: Obstacle, amount: float, hot := false) -> void:
	if o.dead or o.kind == "cone":
		return
	o.armour -= amount
	if hot and o.kind == "tree" and o.burning <= 0.0 and randf() < 0.35:
		o.burning = randf_range(3, 5)
		burning.append(o)
	if o.armour > 0.0:
		field.show_damage(o)
		return
	var at := field.on_ground(o.pos, 0.6)
	match o.kind:
		"building":
			field.collapse(o)
			return
		"fuel":
			o.dead = true
			o.node.queue_free()
			fx.debris(at, Vector3.ONE, 5, 11.0)
			splash(o.pos, {"splash": 10.0, "damage": 95.0}, -1, null)
		"car":
			o.dead = true
			var tw := create_tween()
			tw.tween_property(o.node, "scale", Vector3(1.12, 0.36, 1.06), 0.12)
			for m in (o.node as MeshInstance3D).mesh.get_surface_count():
				(o.node as MeshInstance3D).set_surface_override_material(m, Mats.named("burnt") if hot else null)
			fx.sparks(at, 14, 8.0)
			Sfx.at("clang", at)
			if hot:
				explode(o.pos, 3.2)
		"wall":
			o.dead = true
			o.node.queue_free()
			fx.puff(at + Vector3.UP, 9, 1.5, 0.35, 5.0)
			fx.debris(at + Vector3.UP, Vector3(o.half.x, 2.0, o.half.y), 14, 6.0)
			Sfx.at("crumble", at, 0.8)
		"turret", "capitol", "factory":
			_ruin(o)
		"ice", "basalt", "mesa", "cactus":
			o.dead = true
			o.node.queue_free()
			var tone := field.dust if o.kind != "cactus" else Color(0.2, 0.26, 0.12)
			fx.puff(at + Vector3.UP, 10 if o.kind != "cactus" else 3, 1.5, 0.3, 5.0, tone)
			if o.kind != "cactus":
				fx.debris(at + Vector3.UP, Vector3(1.2, 2.5, 1.2), 16 if o.kind == "mesa" else 8, 6.0)
				Sfx.at("crack" if o.kind == "ice" else "crumble", at, 0.8)
		"tree":
			o.dead = true
			var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
			var from := o.node.quaternion
			var node := o.node
			var tw := create_tween()
			tw.tween_method(func(k: float) -> void: node.quaternion = Quaternion(dir, k * 1.45) * from, 0.0, 1.0, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			fx.puff(at, 5, 0.8, 0.2)
	field.reweigh(o)


## A fort building burns out but leaves its shell behind.
func _ruin(o: Obstacle) -> void:
	o.dead = true
	var big := o.kind != "turret"
	explode(o.pos, 11.0 if big else 6.0)
	fx.debris(field.on_ground(o.pos, 2.0), Vector3(o.half.x, 2.5, o.half.y), 34 if big else 10, 10.0)
	(o.node as MeshInstance3D).material_override = Mats.named("burnt")
	if o.head:
		o.head.queue_free()
		o.head = null
	create_tween().tween_property(o.node, "scale", Vector3(1.06, 0.3, 1.06), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if big:
		_say("Capitol destroyed" if o.kind == "capitol" else "Factory destroyed", 2.0)


func _step_turrets(delta: float) -> void:
	for o in base.turrets:
		if o.dead:
			continue
		o.ready_in -= delta
		o.look_in -= delta
		if o.look_in <= 0.0 or (o.target and not o.target.alive):
			o.look_in = randf_range(0.2, 0.35)
			o.target = null
			var near: float = Base.GUN.range if field.storm <= 0.0 else 30.0
			for m in enemies_of(o.team):
				var d := m.pos.distance_to(o.pos)
				if d < near and field.blocker(o.pos, m.pos, m.radius, o.team) == null:
					near = d
					o.target = m
		if o.target == null:
			continue
		var want := _angle(o.target.pos - o.pos)
		o.aim += clampf(angle_difference(o.aim, want), -2.4 * delta, 2.4 * delta)
		o.head.rotation.y = o.aim
		if o.ready_in > 0.0 or absf(angle_difference(o.aim, want)) > 0.12:
			continue
		o.ready_in = Base.GUN.cooldown
		var dir := Vector3(sin(o.aim), 0, cos(o.aim))
		var from := Vector3(o.pos.x, 2.7, o.pos.y) + dir * 3.4
		var a := o.aim + randf_range(-1, 1) * float(Base.GUN.spread)
		var s := _shot(null, Base.GUN, from, float(Base.GUN.range) / float(Base.GUN.speed) * 1.05)
		s.team = o.team
		s.vel = Vector3(sin(a), 0, cos(a)) * float(Base.GUN.speed)
		fx.muzzle(from, dir, true)
		Sfx.at("ac", from, 0.8)


func _on_building_fell(o: Obstacle) -> void:
	var at := Vector3(o.pos.x, 0.5, o.pos.y)
	Sfx.at("crumble", at)
	shake = minf(2.2, shake + (0.5 + o.height * 0.08) * clampf(1.5 - me.pos.distance_to(o.pos) / 50.0, 0.0, 1.0))
	fx.debris(at + Vector3.UP * 1.5, Vector3(o.half.x, o.height * 0.8, o.half.y), int(8 + o.height * 1.6), 5.0)
	var area := o.half.x * o.half.y
	for i in int(16 + area * 0.9):
		var e := Vector3(randf_range(-1, 1) * o.half.x, randf() * o.height * 0.5, randf_range(-1, 1) * o.half.y)
		var out := Vector3(e.x, 0, e.z).normalized() * randf_range(2, 9) + Vector3.UP * randf_range(0, 3)
		fx.emit("smoke", at + e, out, randf_range(1.6, 3.2), Color(0.34, 0.32, 0.30), 1.5, -0.15)
	fx.sparks(at + Vector3.UP * o.height * 0.4, 20, 12.0)


# ----- weapons -----

func fire(m: Mech, slot: int, at: Vector2) -> void:
	var w := m.weapon(slot)
	if m.cooldown[slot] > 0.0 or m.shut_down or (slot == 1 and m.ammo <= 0):
		return
	m.cooldown[slot] = w.cooldown
	if slot == 1:
		m.ammo -= 1
	m.heat += w.heat
	var from := m.muzzle()
	var f := m.forward()
	var dir := Vector3(f.x, 0, f.y)
	var big: bool = float(w.damage) > 12.0 or w.kind == "missile" or int(w.get("count", 1)) > 3
	Sfx.at(m.kind.weapons[slot], from, 1.0 if m == me else 0.8)
	if w.kind != "flame":
		fx.muzzle(from, dir, big, w.get("color", Color(1.0, 0.62, 0.28)))
		m.kick = minf(0.9, m.kick + float(w.heat) * 0.07)
		if m == me:
			shake = minf(1.5, shake + float(w.heat) * 0.03)
	match w.kind:
		"rail":
			_rail(m, w, from, f)
		"lob":
			var d := clampf(m.pos.distance_to(at), 8.0, w.range)
			var land := m.pos + f * d + (Vector2.ZERO if m == me else Vector2.from_angle(randf() * TAU) * randf() * 4.0)
			var t := d / float(w.speed) + 0.3
			lob(from + Vector3.UP, land, t, w, m.team, m)
		_:
			var best: Mech = null
			if w.kind == "missile":
				var score := 1.1
				for e in enemies_of(m.team):
					var d := e.pos.distance_to(m.pos)
					if d < float(w.range) + 8.0:
						var a := absf(angle_difference(m.aim, _angle(e.pos - m.pos))) + d * 0.004
						if a < score:
							score = a
							best = e
			for i in int(w.get("count", 1)):
				var a := m.aim + randf_range(-1, 1) * float(w.spread)
				var v: float = float(w.speed) * (randf_range(0.85, 1.1) if w.has("count") else 1.0)
				var s := _shot(m, w, from, float(w.range) / v)
				s.angle = a
				s.speed = v
				s.vel = Vector3(sin(a), 0, cos(a)) * v
				s.target = best


func lob(from: Vector3, land: Vector2, time: float, w: Dictionary, team: int, by: Mech) -> void:
	var s := _shot(by, w, from, time)
	s.team = team
	s.vel = Vector3((land.x - from.x) / time, (field.height(land) - from.y + 15.0 * time * time) / time, (land.y - from.z) / time)


func _shot(m: Mech, w: Dictionary, from: Vector3, life: float) -> Shot:
	var s := Shot.new()
	s.kind = w.kind
	s.weapon = w
	s.owner = m
	s.team = m.team if m else -1
	s.at = from
	s.life = life
	if shots.size() < 400:
		shots.append(s)
	return s


func _rail(m: Mech, w: Dictionary, from: Vector3, f: Vector2) -> void:
	var length: float = w.range
	var hits: Array = []
	for e in enemies_of(m.team):
		var rel := e.pos - m.pos
		if absf(rel.cross(f)) < e.radius + 0.3 and rel.dot(f) > 0.0 and rel.dot(f) < length:
			hits.append([rel.dot(f), e])
	var s := 1.0
	var seen := {}
	while s < length:
		var o := field.hit(m.pos + f * s, m.team)
		if o and not seen.has(o):
			seen[o] = true
			hits.append([s, o])
		s += 0.8
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for h: Array in hits:
		if h[1] is Mech:
			hurt(h[1], w.damage, m)
			length = h[0]
			break
		hit_obstacle(h[1], 90.0)
		if not (h[1] as Obstacle).dead:
			length = h[0]
			break
	var end := Vector3(m.pos.x + f.x * length, from.y * 0.8, m.pos.y + f.y * length)
	var beam := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.09
	c.bottom_radius = 0.09
	c.height = maxf(0.1, from.distance_to(end))
	c.radial_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.5, 0.9, 1.0) * 14.0
	c.material = mat
	beam.mesh = c
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	beam.position = (from + end) * 0.5
	beam.look_at(end + Vector3(0, 0.001, 0), Vector3.UP)
	beam.rotate_object_local(Vector3.RIGHT, PI / 2)
	beams.append({"node": beam, "t": 0.28})
	for i in 7:
		fx.flash(from.lerp(end, i / 6.0), 5.0, 9.0, 0.2, Color(0.45, 0.85, 1.0))
	fx.sparks(end, 26, 16.0, Color(0.5, 0.85, 1.0))
	fx.puff(end, 5, 1.0, 0.3, 4.0)


static func _angle(v: Vector2) -> float:
	return atan2(v.x, v.y)


# ----- the player -----

func _read_player(delta: float) -> Vector2:
	var move := Input.get_vector("left", "right", "up", "down")
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.25)
	if stick.length() > 0.0:
		pad_aim = true
	if pad_aim:
		var a := _angle(stick) if stick.length() > 0.0 else me.aim
		var spot := me.pos + Vector2(sin(a), cos(a)) * 25.0
		var best := 0.3
		for e in enemies_of(0):
			var off := absf(angle_difference(a, _angle(e.pos - me.pos)))
			if off < best and e.pos.distance_to(me.pos) < 60.0:
				best = off
				spot = e.pos
		aim_point = spot
	else:
		var mouse := get_viewport().get_mouse_position()
		var ray := camera.project_ray_normal(mouse)
		var origin := camera.project_ray_origin(mouse)
		if ray.y < -0.05:
			var hit := origin + ray * ((1.5 - origin.y) / ray.y)
			aim_point = Vector2(hit.x, hit.z)
	me.turn_to(_angle(aim_point - me.pos), delta * 1.6)
	if Input.is_action_pressed("fire"):
		fire(me, 0, aim_point)
	if Input.is_action_pressed("heavy"):
		fire(me, 1, aim_point)
	return move


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		pad_aim = false
	elif event.is_action_pressed("switch"):
		switch_machine()
	elif event.is_action_pressed("coolant"):
		flush_coolant()
	elif event.is_action_pressed("order_charge"):
		give_order("charge")
	elif event.is_action_pressed("order_hold"):
		give_order("hold")
	elif event.is_action_pressed("order_escort"):
		give_order("escort")
	elif event.is_action_pressed("autopilot"):
		autopilot = not autopilot
		_say("Autopilot on" if autopilot else "You have control", 1.2)
	elif event.is_action_pressed("zoom_in"):
		zoom = maxf(0.6, zoom - 0.08)
	elif event.is_action_pressed("zoom_out"):
		zoom = minf(1.35, zoom + 0.08)


# ----- everyone else -----

func _walk_towards(m: Mech, to: Vector2, delta: float) -> Vector2:
	m.path_time -= delta
	if m.path_time <= 0.0:
		m.path_time = randf_range(0.22, 0.4)
		m.path_dir = field.route(m.pos, to)
	return m.path_dir


func _tramples(m: Mech, o: Obstacle) -> bool:
	return o.kind == "car" or o.kind == "cactus" or (o.kind == "tree" and float(m.kind.scale) > 1.1)


func _in_front(m: Mech, dir: Vector2) -> Obstacle:
	for reach: float in [2.2, 4.4]:
		var p := m.pos + dir * (m.radius * 0.6 + reach)
		for o: Obstacle in field.near(p):
			if not o.dead and o.team != m.team and not _tramples(m, o) and o.holds(p, 1.0):
				return o
	return null


func _think(m: Mech, delta: float) -> Vector2:
	m.think -= delta
	if m.think <= 0.0 or m.target == null or not m.target.alive or (m.siege and m.siege.dead):
		m.think = randf_range(0.35, 0.7)
		var best := INF
		m.target = null
		for e in enemies_of(m.team):
			var d := e.pos.distance_to(m.pos) + randf() * 6.0
			if d < best:
				best = d
				m.target = e
		m.siege = null
		if m.team != holders():
			for o in siege:
				var d := o.pos.distance_to(m.pos) + (6.0 if o.kind == "turret" else 35.0) + randf() * 6.0
				if not o.dead and d < best:
					best = d
					m.siege = o
		if randf() < 0.18:
			m.strafe *= -1.0
		if m.siege:
			m.blocked_by = field.blocker(m.pos, m.siege.pos, m.siege.half.x * 1.5 + 1.0, m.team)
		elif m.target:
			m.blocked_by = field.blocker(m.pos, m.target.pos, m.target.radius, m.team)
		m.aim_error = randf_range(-1, 1) * (0.06 if m.team == 0 else [0.13, 0.07, 0.035][difficulty])
	if m.target == null:
		return Vector2.ZERO
	var foe_pos := m.siege.pos if m.siege else m.target.pos
	var foe_vel := Vector2.ZERO if m.siege else m.target.vel
	var foe_radius := m.siege.half.x if m.siege else m.target.radius
	var to := foe_pos - m.pos
	var dist := maxf(to.length(), 0.1)
	var u := to / dist
	var best_range: float = m.kind.preferred
	var sees := m.blocked_by == null and (field.storm <= 0.0 or dist < 30.0)
	if field.storm > 0.0:
		best_range = minf(best_range, 26.0)
	var w0 := m.weapon(0)
	var w1 := m.weapon(1)
	var heat_max: float = m.kind.heat
	var cool := m.heat < heat_max * 0.78
	var lead := foe_pos + foe_vel * (dist / float(w0.speed) if w0.has("speed") else 0.0)
	var angle := _angle(lead - m.pos)
	var orders := order if m.team == 0 else "charge"
	if m.team == 1 and (militia or (not defending and not base_empty() and time_left > 270.0)):
		orders = "hold"
	var move := Vector2.ZERO
	var wall: Obstacle = null
	if orders == "hold" and not (sees and dist < best_range * 1.2):
		if m.pos.distance_to(m.hold) > 4.0:
			move = _walk_towards(m, m.hold, delta)
			wall = _in_front(m, move)
	elif orders == "escort" and m != me and m.pos.distance_to(me.pos) > 17.0:
		move = _walk_towards(m, me.pos, delta)
		wall = _in_front(m, move)
	elif sees and dist < best_range * 1.15 + foe_radius:
		var go := 1.0 if dist > best_range else (-1.0 if dist < best_range * 0.55 else 0.0)
		move = u * go + Vector2(u.y, -u.x) * m.strafe * 0.55
		if move.length() > 0.1 and field.is_bad(m.pos + move.normalized() * 5.0, float(m.kind.scale) > 1.1):
			m.strafe *= -1.0
			move = Vector2.ZERO
	else:
		move = _walk_towards(m, foe_pos, delta)
		wall = _in_front(m, move)
	if m.sidestep > 0.0:
		m.sidestep -= delta
		move = Vector2(move.y, -move.x) * m.strafe + move * 0.2
	elif move != Vector2.ZERO and wall == null and m.vel.length() < m.speed * 0.12 and not m.shut_down:
		m.jam += delta
		if m.jam > 0.6:
			m.sidestep = 0.7
			m.jam = 0.0
			m.strafe *= -1.0
	else:
		m.jam = 0.0
	if sees and dist < maxf(w0.range, w1.range) + 4.0:
		m.turn_to(angle + m.aim_error, delta)
		if absf(angle_difference(m.aim, angle)) < 0.16 and cool:
			if dist < float(w0.range) + foe_radius:
				fire(m, 0, lead)
			if dist < float(w1.range) and m.heat + float(w1.heat) < heat_max * 0.85:
				fire(m, 1, lead)
	elif wall and wall.kind != "cone":
		var a := _angle(wall.pos - m.pos)
		m.turn_to(a, delta)
		if wall.kind == "fuel" and wall.pos.distance_to(m.pos) < 13.0:
			move = -move
		else:
			move *= 0.3
		if absf(angle_difference(m.aim, a)) < 0.35 and cool:
			fire(m, 0, wall.pos)
	else:
		m.turn_to(angle if dist < 45.0 else (_angle(move) if move != Vector2.ZERO else m.aim), delta)
		if w1.kind == "lob" and field.storm <= 0.0 and dist < float(w1.range) * 0.9 and cool and absf(angle_difference(m.aim, angle)) < 0.2:
			fire(m, 1, lead)
	return move


# ----- one step -----

func _physics_process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if me == null:
		return
	if over <= 0.0:
		time_left -= delta
	field.tick(delta, self)
	for m in mechs:
		if m.alive:
			_step_mech(m, delta)
		elif m.wreck_time > 0.0:
			m.wreck_time -= delta
			if randf() < delta * 15.0:
				var p := Vector3(m.pos.x + randf_range(-1, 1), m.ground + 1.4, m.pos.y + randf_range(-1, 1))
				fx.flame(p, Vector3(0, randf_range(1, 3), 0), randf_range(0.8, 1.4) * float(m.kind.scale))
				fx.smoke(p + Vector3.UP, 1.1 * float(m.kind.scale), 0.05, 3.5)
	_separate()
	if base and over <= 0.0:
		_step_turrets(delta)
	for i in range(shots.size() - 1, -1, -1):
		if _step_shot(shots[i], delta):
			shots.remove_at(i)
	for i in range(burning.size() - 1, -1, -1):
		_burn(i, delta)
	if over > 0.0:
		over -= delta
		if over <= 0.0:
			set_physics_process(false)
			finished.emit(won, living(0).size(), living(1).size())
		return
	var a := living(0).size()
	var b := living(1).size()
	var razed := base != null and base.capitol != null and base.capitol.dead
	if a == 0 or b == 0 or razed or time_left <= 0.0:
		if a > 0 and b > 0:
			# a lost capitol decides it for the attackers, running out of time for the defenders
			won = razed != defending
		else:
			won = a > 0
		over = 3.5
		if a > 0 and b > 0:
			_say("Capitol destroyed" if razed else ("They fall back" if defending else "Attack stalled"), 3.4)
		else:
			_say("Victory" if won else "Defeat", 3.4)


## Ends the battle early: a retreat, or leaving the rest to be worked out.
func stop(work_out: bool) -> void:
	set_physics_process(false)
	unfinished = work_out
	won = false
	finished.emit(false, living(0).size(), living(1).size())


## What the campaign needs to know. Also writes each machine's damage back to its unit.
func outcome() -> Dictionary:
	for m in mechs:
		m.unit.hp = clampf(m.armour / m.armour_full, 0.0, 1.0) if m.alive else 0.0
		m.unit.kills = m.kills
	var left := 0
	if base:
		left = base.standing().size()
	return {"attacker_won": won != defending and not living(1 if defending else 0).is_empty(), "fort": ceili(left / 2.0), "capitol_lost": base != null and base.capitol != null and base.capitol.dead, "factory_lost": base != null and base.factory != null and base.factory.dead}


func _burn(i: int, delta: float) -> void:
	var o := burning[i]
	o.burning -= delta
	var at := Vector3(o.pos.x, randf_range(1.5, 5), o.pos.y)
	if randf() < delta * 40.0:
		fx.emit("fire", at + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2)), Vector3(0, randf_range(2, 5), 0), randf_range(1.2, 2.4), Color(2.4, 2.0, 1.6), 1.0, -4.0)
	if randf() < delta * 2.2:
		fx.smoke(at + Vector3.UP * 4, 1.3, 0.12, 5.0)
	if randf() < delta * 5.0:
		fx.flash(at, randf_range(2.5, 5.0), 13.0, 0.35, Color(1.0, 0.45, 0.14))
	if not o.dead:
		(o.node as MeshInstance3D).set_instance_shader_parameter("char_amount", clampf(1.0 - o.burning / 4.0, 0.0, 1.0))
		if randf() < delta * 0.6:
			for n: Obstacle in field.near(o.pos):
				if n.kind == "tree" and not n.dead and n.burning <= 0.0 and n.pos.distance_to(o.pos) < 7.0 and randf() < 0.35:
					n.burning = randf_range(3, 5)
					burning.append(n)
	if o.burning <= 0.0:
		burning.remove_at(i)
		hit_obstacle(o, 999.0)


func _step_mech(m: Mech, delta: float) -> void:
	m.cooldown[0] -= delta
	m.cooldown[1] -= delta
	var move := Vector2.ZERO
	var limit: float = m.kind.heat
	if m.shut_down:
		m.heat -= m.cooling * 1.2 * delta
		if m.heat <= limit * 0.35:
			m.shut_down = false
		if randf() < delta * 16.0:
			fx.puff(Vector3(m.pos.x, 3.5, m.pos.y), 1, 0.7, 0.6, 1.5)
	else:
		if over <= 0.0 or (m.team == 0) == won:
			move = _read_player(delta) if m == me and not autopilot else _think(m, delta)
		m.heat = maxf(0.0, m.heat - m.cooling * 0.55 * delta)
	var pace := m.speed
	var hold_on := field.grip
	var under := field.hazard(m.pos)
	var heavy := float(m.kind.scale) > 1.1
	m.ground = lerpf(m.ground, field.height(m.pos), 1.0 - exp(-delta * 14.0))
	var here := Vector3(m.pos.x, m.ground + 0.4, m.pos.y)
	match under:
		Field.LAVA:
			m.heat += 30.0 * delta
			pace *= 0.65
			if m.shut_down or m.heat > limit * 0.9:
				hurt(m, 16.0 * delta, null)
			if randf() < delta * 18.0:
				fx.flame(here, Vector3(randf_range(-2, 2), randf_range(2, 5), randf_range(-2, 2)), 0.8)
			_warn_me(m, under, "Lava: heat rising")
		Field.RUBBLE:
			pace *= 0.72
		Field.QUICKSAND:
			pace *= 0.34
			if randf() < delta * 9.0:
				fx.puff(here, 1, 0.8, 0.3, 2.0, field.dust)
			_warn_me(m, under, "Quicksand")
		Field.BOG:
			pace *= 0.6
			m.heat = maxf(0.0, m.heat - 5.0 * delta)
		Field.ICE:
			hold_on = 1.1
			if heavy and (field as Arctic).load_ice(m.pos, delta * float(m.kind.scale)):
				Sfx.at("crack", here)
				for i in 16:
					fx.emit("spark", here, Vector3(randf_range(-6, 6), randf_range(3, 10), randf_range(-6, 6)), randf_range(0.15, 0.4), Color(0.25, 0.4, 0.5), 1.0, 16.0)
				_warn_me(m, under, "The ice gives way")
		Field.WATER:
			pace *= 0.42
			m.heat = maxf(0.0, m.heat - 30.0 * delta)
			hurt(m, 9.0 * delta, null)
			if randf() < delta * 14.0:
				fx.puff(here, 1, 0.8, 0.7, 3.0)
	m.last_hazard = under
	if not m.alive:
		return
	if m.heat >= limit and not m.shut_down:
		m.shut_down = true
		m.heat = limit
		if m == me:
			_say("Overheated")
			Sfx.play("hot")
	m.vel += (move.limit_length(1.0) * pace - m.vel) * (1.0 - exp(-delta * hold_on))
	m.pos = (m.pos + m.vel * delta).clamp(-City.HALF + Vector2(2, 2), City.HALF - Vector2(2, 2))
	var going := m.vel.length()
	if going > 0.6:
		m.facing += clampf(angle_difference(m.facing, _angle(m.vel)), -5.0 * delta, 5.0 * delta)
	var before := floori(m.stride / PI)
	m.stride += going * delta * 0.62 / float(m.kind.scale)
	if floori(m.stride / PI) != before:
		var foot := Vector3(m.pos.x, m.ground + 0.2, m.pos.y)
		fx.puff(foot, 1.5, 0.6, 0.25, 1.5, field.dust)
		if field.footprints > 0.0 and under in [Field.SAFE, Field.TRAIL, Field.BOG]:
			var out := Vector2(cos(m.facing), -sin(m.facing)) * m.radius * 0.45 * (1.0 if floori(m.stride / PI) % 2 == 0 else -1.0)
			fx.footprint(field.on_ground(m.pos + out), m.facing, 1.5 * m.size, field.footprints)
		Sfx.at("stomp", foot, float(m.kind.scale) * (0.65 if m == me else 0.4))
		if m == me and float(m.kind.scale) > 1.0:
			shake = minf(1.0, shake + 0.06 * float(m.kind.scale))
	var lamp := field.topple(m.pos, m.radius * 0.8, m.vel)
	if lamp != Vector2.INF:
		fx.sparks(Vector3(lamp.x, 3.5, lamp.y), 22, 9.0, Color(1.0, 0.75, 0.4))
		Sfx.at("clang", Vector3(lamp.x, 1, lamp.y))
	for o: Obstacle in field.near(m.pos):
		if o.dead:
			continue
		var r := minf(m.radius, 2.0)
		var n := Vector2.ZERO
		var depth := 0.0
		if o.half.x > 0.0:
			var p := o.half + Vector2(r, r) - (m.pos - o.pos).abs()
			if p.x <= 0.0 or p.y <= 0.0:
				continue
			if p.x < p.y:
				n = Vector2(-1.0 if m.pos.x < o.pos.x else 1.0, 0)
				depth = p.x
			else:
				n = Vector2(0, -1.0 if m.pos.y < o.pos.y else 1.0)
				depth = p.y
		else:
			var d := m.pos - o.pos
			depth = o.radius + r - d.length()
			if depth <= 0.0:
				continue
			n = d.normalized() if d.length() > 0.01 else Vector2.RIGHT
		if _tramples(m, o):
			hit_obstacle(o, 60.0 * float(m.kind.scale) * delta)
			m.vel *= 0.94
			continue
		m.pos += n * depth
		var into := m.vel.dot(n)
		if into < 0.0:
			m.vel -= n * into
		if m.kind.name == "Rhino" and o.team != m.team:
			hit_obstacle(o, 130.0 * delta)


func _warn_me(m: Mech, code: int, text: String) -> void:
	if m == me and m.last_hazard != code:
		_say(text, 1.6)


func _separate() -> void:
	for i in mechs.size():
		for j in range(i + 1, mechs.size()):
			var a := mechs[i]
			var b := mechs[j]
			if not a.alive or not b.alive:
				continue
			var d := a.pos - b.pos
			var gap := a.radius + b.radius - d.length()
			if gap > 0.0:
				var n := d.normalized() if d.length() > 0.01 else Vector2.RIGHT
				a.pos += n * gap * 0.5
				b.pos -= n * gap * 0.5


## Returns true once the shot is spent.
func _step_shot(s: Shot, delta: float) -> bool:
	s.life -= delta
	var done := s.life <= 0.0
	if s.kind == "lob":
		s.vel.y -= 30.0 * delta
		s.at += s.vel * delta
		if s.weapon.has("rock"):
			fx.emit("fire", s.at, -s.vel * 0.1, 1.1, Color.WHITE, 1.0, 0.0)
		if randf() < delta * 40.0:
			fx.smoke(s.at, 0.8 if s.weapon.has("rock") else 0.5, 0.12 if s.weapon.has("rock") else 0.3, 0.2)
		if done:
			splash(Vector2(s.at.x, s.at.z), s.weapon, s.team, s.owner)
		return done
	if s.kind == "missile":
		if s.target and s.target.alive:
			s.angle += clampf(angle_difference(s.angle, _angle(s.target.pos - Vector2(s.at.x, s.at.z))), -2.6 * delta, 2.6 * delta)
		s.vel = Vector3(sin(s.angle), 0, cos(s.angle)) * s.speed
		s.at.y += (field.height(Vector2(s.at.x, s.at.z)) + 1.8 - s.at.y) * delta * 1.5
		var back := s.at - s.vel.normalized() * 0.8
		fx.emit("fire", back, -s.vel * 0.1, 0.34, Color(0.8, 0.8, 0.8), 2.0, 0.0)
		if randf() < delta * 45.0:
			fx.smoke(back, 0.45, 0.45, 0.3)
	elif s.kind == "flame":
		fx.emit("fire", s.at + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), s.vel * 0.55, 0.9, Color(0.8, 0.8, 0.8), 1.5, -3.0)
	s.at += s.vel * delta
	var p := Vector2(s.at.x, s.at.z)
	for m in mechs:
		if m.alive and m.team != s.team and m.pos.distance_squared_to(p) < (m.radius + 0.5) * (m.radius + 0.5):
			if s.weapon.has("splash"):
				splash(p, s.weapon, s.team, s.owner)
			else:
				hurt(m, s.weapon.damage, s.owner)
				if s.kind == "flame":
					m.heat += 0.8
				else:
					fx.sparks(s.at, 7 if s.weapon.has("big") else 3, 10.0)
			return true
	var o := field.hit(p, s.team)
	if o:
		if s.weapon.has("splash"):
			splash(p, s.weapon, s.team, s.owner)
		else:
			hit_obstacle(o, float(s.weapon.damage) * 1.25, s.kind == "flame")
			if s.kind != "flame":
				var back := s.at - s.vel * delta * 0.8
				fx.sparks(back, 3, 8.0)
				fx.puff(back, 1.6 if s.weapon.has("big") else 0.7, 0.55, 0.35, 3.0)
				if s.weapon.has("big") and o.is_building():
					fx.debris(back, Vector3.ONE * 0.2, 1, 4.0)
		return true
	if done and s.weapon.has("splash"):
		splash(p, s.weapon, s.team, s.owner)
	return done


# ----- drawing -----

func _process(delta: float) -> void:
	if me == null:
		return
	slow = maxf(0.0, slow - delta / maxf(Engine.time_scale, 0.01))
	Engine.time_scale = 0.18 if slow > 0.0 else 1.0
	for m in mechs:
		m.animate(delta)
	var t := 0
	var r := 0
	for s in shots:
		var dir := s.vel.normalized()
		var basis := Basis.looking_at(-dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
		if s.kind == "bullet":
			var big := s.weapon.has("big")
			var w := 0.17 if big else 0.09
			tracers.multimesh.set_instance_transform(t, Transform3D(basis * Basis.from_euler(Vector3(PI / 2, 0, 0)) * Basis.from_scale(Vector3(w, 0.62 if big else 0.55, w)), s.at))
			tracers.multimesh.set_instance_color(t, s.weapon.get("color", Color(1.0, 0.72, 0.3)))
			t += 1
		elif s.kind != "flame" and r < 120:
			rockets.multimesh.set_instance_transform(r, Transform3D(basis * Basis.from_scale(Vector3.ONE * (1.7 if s.kind == "lob" else 1.0)), s.at))
			rockets.multimesh.set_instance_color(r, Color.WHITE)
			r += 1
	tracers.multimesh.visible_instance_count = t
	rockets.multimesh.visible_instance_count = r
	for i in range(beams.size() - 1, -1, -1):
		beams[i].t -= delta
		var node: MeshInstance3D = beams[i].node
		var k: float = maxf(0.0, float(beams[i].t) / 0.28)
		node.scale = Vector3(0.2 + k * 1.3, 1, 0.2 + k * 1.3)
		if beams[i].t <= 0.0:
			node.queue_free()
			beams.remove_at(i)
	shake *= exp(-delta * 6.0)
	pain *= exp(-delta * 4.0)
	_move_camera(1.0 - exp(-delta * 5.0))


func _move_camera(k: float) -> void:
	var want := me.pos + ((aim_point - me.pos) * 0.28).limit_length(10.0)
	look = look.lerp(want, k)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * shake * 0.8
	camera.position = Vector3(look.x, 53.0 * zoom, look.y + 29.0 * zoom) + jolt
	camera.look_at(Vector3(look.x + jolt.x, 0, look.y - 1.0 + jolt.z))
	if rain:
		rain.position = Vector3(look.x, rain_height * (zoom if rain_height > 5.0 else 1.0), look.y + (14.0 * zoom if rain_height > 5.0 else 0.0))


func _exit_tree() -> void:
	Engine.time_scale = 1.0
