class_name Base
extends RefCounted
## A defended position: walls with gates, turrets, a capitol and a factory, on a concrete pad.

const HALF := Vector2(27, 25)
const GUN := {"name": "Turret gun", "kind": "bullet", "damage": 16.0, "cooldown": 0.9, "speed": 80.0, "range": 46.0, "heat": 0.0, "spread": 0.05, "big": true}
const POSTS := [Vector2(-15, 12), Vector2(15, -12), Vector2(15, 12), Vector2(-15, -12), Vector2(0, 12), Vector2(0, -12)]

var turrets: Array[Obstacle] = []
var capitol: Obstacle
var factory: Obstacle


## front is +1 when attackers come from the +y side, -1 otherwise.
static func raise(field: Field, plan: Dictionary, team: int, color: Color, front: float) -> Base:
	var base := Base.new()
	var y := field.base_y
	var fort: int = plan.get("fort", 0)
	var pad := Geo.new()
	pad.b(HALF.x * 2, 0.3, HALF.y * 2, 0, -0.08, 0, Color("#5c5e60"), Vector3.ZERO, 0.05)
	for x in range(-2, 3):
		pad.b(0.25, 0.02, HALF.y * 2 - 1, x * 10.0, 0.075, 0, Color("#35373a"))
	for z in range(-2, 3):
		pad.b(HALF.x * 2 - 1, 0.02, 0.25, 0, 0.075, z * 9.0, Color("#35373a"))
	field._mesh_node(pad.commit(ArrayMesh.new(), Mats.named("concrete")), Vector3(0, 0, y))
	var put := func(kind: String, at: Vector2, half: Vector2, armour: float, height: float, mesh: Mesh, turn := 0.0) -> Obstacle:
		var o := Obstacle.new()
		o.kind = kind
		o.pos = Vector2(at.x, y + at.y)
		o.half = half
		o.armour = armour
		o.height = height
		o.team = team
		o.node = field._mesh_node(mesh, Vector3(o.pos.x, 0.07, o.pos.y), turn)
		field.add(o)
		field.reweigh(o)
		return o
	if fort > 0:
		var wall := _wall(color)
		var tough := 150.0 * (0.7 + fort * 0.3)
		for s: float in [-1.0, 1.0]:
			for i in range(-3, 4):
				if i != 0:
					put.call("wall", Vector2(i * 6.2, s * 17), Vector2(3, 1), tough, 3.2, wall)
				if i != 0 and absi(i) < 3:
					put.call("wall", Vector2(s * 21.5, i * 6.2), Vector2(1, 3), tough, 3.2, wall, PI / 2)
			if fort > 2:
				put.call("wall", Vector2(0, s * 22.5), Vector2(3, 1), 300.0, 3.2, wall)
		for i in fort * 2:
			var at: Vector2 = POSTS[i]
			var o: Obstacle = put.call("turret", Vector2(at.x, at.y * front), Vector2(1.7, 1.7), (150.0 + fort * 50.0) * 1.25, 3.0, _mount())
			o.head = MeshInstance3D.new()
			o.head.mesh = _gun(color)
			o.head.position.y = 2.5
			o.aim = 0.0 if front > 0 else PI
			o.head.rotation.y = o.aim
			o.node.add_child(o.head)
			base.turrets.append(o)
	if plan.get("capitol", false):
		base.capitol = put.call("capitol", Vector2(-8 if plan.get("factory", false) else 0, 0), Vector2(4.6, 4.6), 775.0, 9.0, _capitol(color))
	if plan.get("factory", false):
		base.factory = put.call("factory", Vector2(8 if plan.get("capitol", false) else 0, 0), Vector2(5.2, 4.2), 600.0, 5.0, _factory(color))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x * 18.5, 6.0, y + z * 14.0)
			lamp.light_color = Color(1.0, 0.80, 0.55)
			lamp.light_energy = 5.0
			lamp.omni_range = 19.0
			field.add_child(lamp)
			var mast := Geo.new()
			mast.c(0.14, 0.22, 6.0, 0, 3.0, 0, Color("#2c2f34"), 8)
			mast.b(1.1, 0.3, 0.5, 0, 6.0, 0, Color("#3a3e44"))
			field._mesh_node(mast.commit(ArrayMesh.new(), Mats.named("metal")), lamp.position - Vector3(0, 6.0, 0))
	return base


func standing() -> Array[Obstacle]:
	return turrets.filter(func(o: Obstacle) -> bool: return not o.dead)


static func _wall(color: Color) -> ArrayMesh:
	var g := Geo.new()
	var grey := Color("#7d8084")
	g.b(6.0, 0.6, 2.0, 0, 0.3, 0, grey.darkened(0.3))
	g.b(6.0, 2.7, 1.3, 0, 1.75, 0, grey, Vector3.ZERO, 0.08, Vector2(1.0, 0.72))
	for x: float in [-2.6, 0.0, 2.6]:
		g.b(0.5, 2.9, 1.7, x, 1.6, 0, grey.darkened(0.2), Vector3.ZERO, 0.06, Vector2(1.0, 0.7))
	g.b(6.0, 0.22, 1.2, 0, 3.16, 0, color.darkened(0.45))
	return g.commit(ArrayMesh.new(), Mats.named("concrete"))


static func _mount() -> ArrayMesh:
	var g := Geo.new()
	g.c(3.2, 3.9, 0.7, 0, 0.35, 0, Color("#53575d"), 8)
	g.c(2.4, 2.9, 1.3, 0, 1.3, 0, Color("#6c727b"), 20)
	g.c(2.7, 2.7, 0.22, 0, 2.0, 0, Color("#a8862a"), 20)
	for i in 4:
		var a := i * PI / 2 + PI / 4
		g.b(0.5, 1.2, 0.5, cos(a) * 1.5, 0.8, sin(a) * 1.5, Color("#3a3e44"))
	return g.commit(ArrayMesh.new(), Mats.named("metal"))


static func _gun(color: Color) -> ArrayMesh:
	var g := Geo.new()
	var steel := Color("#50555c")
	g.b(2.1, 1.1, 2.3, 0, 0.1, -0.1, steel, Vector3.ZERO, 0.16, Vector2(0.78, 0.8))
	g.b(1.5, 0.3, 1.5, 0, 0.72, -0.2, color.lerp(Color("#2a2a2c"), 0.25))
	for x: float in [-0.5, 0.5]:
		g.tube(0.3, 0.42, 2.6, Transform3D(Basis(), Vector3(x, 0.1, 2.0)), Color("#23262b"), 12)
		g.tube(0.46, 0.46, 0.45, Transform3D(Basis(), Vector3(x, 0.1, 3.2)), Color("#3a3e44"), 12)
	var mesh := g.commit(ArrayMesh.new(), Mats.named("metal"))
	var l := Geo.new()
	l.b(0.5, 0.12, 0.06, 0, 0.35, 1.02, Color(1, 0.15, 0.05))
	return l.commit(mesh, Mats.named("glow"))


static func _capitol(color: Color) -> ArrayMesh:
	var g := Geo.new()
	var l := Geo.new()
	var stone := Color("#93969a")
	g.b(9.2, 0.7, 9.2, 0, 0.35, 0, stone.darkened(0.35))
	g.b(8.0, 2.6, 8.0, 0, 1.9, 0, stone, Vector3.ZERO, 0.1, Vector2(0.94, 0.94))
	for i in 4:
		var turn := i * PI / 2
		var out := Vector3(sin(turn), 0, cos(turn))
		var along := Vector3(cos(turn), 0, -sin(turn))
		for k in range(-2, 3):
			var p := out * 4.05 + along * k * 1.5
			g.b(0.42, 2.7, 0.42, p.x, 1.9, p.z, stone.lightened(0.12))
			var w := out * 3.98 + along * (k + 0.5) * 1.5
			if k < 2:
				l.b(0.55, 1.1, 0.55, w.x * 0.965, 1.9, w.z * 0.965, Color(1.0, 0.68, 0.34) * 0.5)
	g.b(8.4, 0.35, 8.4, 0, 3.35, 0, stone.darkened(0.2))
	g.b(5.2, 1.7, 5.2, 0, 4.3, 0, stone, Vector3.ZERO, 0.1, Vector2(0.92, 0.92))
	g.c(4.0, 4.3, 0.9, 0, 5.5, 0, stone.darkened(0.15), 24)
	g.lathe(PackedVector2Array([Vector2(1.9, 5.9), Vector2(1.8, 6.6), Vector2(1.35, 7.3), Vector2(0.7, 7.75), Vector2(0.01, 7.9)]), 28, 0.0, func(_y: float) -> Color: return color.lerp(Color("#3a3a3c"), 0.35))
	g.c(0.08, 0.14, 3.2, 0, 9.3, 0, Color("#c8ccd2"), 8)
	g.b(1.9, 1.0, 0.06, 1.0, 10.3, 0, color)
	l.b(0.16, 0.16, 0.16, 0, 11.0, 0, Color(1, 0.12, 0.05))
	return l.commit(g.commit(ArrayMesh.new(), Mats.named("concrete")), Mats.named("glow"))


static func _factory(color: Color) -> ArrayMesh:
	var g := Geo.new()
	var l := Geo.new()
	var steel := Color("#666b72")
	g.b(10.4, 0.5, 8.4, 0, 0.25, 0, steel.darkened(0.4))
	g.b(9.8, 3.2, 7.8, 0, 2.0, 0, steel)
	for i in 3:
		var x := -3.2 + i * 3.2
		g.b(3.0, 1.5, 7.6, x, 4.1, 0, steel.darkened(0.15), Vector3.ZERO, 0.04, Vector2(0.45, 1.0))
		l.b(0.05, 0.6, 6.4, x + 1.15, 4.05, 0, Color(1.0, 0.70, 0.35) * 0.6, Vector3(0, 0, 0.5))
	g.b(9.9, 0.4, 7.9, 0, 3.35, 0, color.lerp(Color("#2a2a2c"), 0.3))
	for s: float in [-1.0, 1.0]:
		g.b(4.2, 2.7, 0.2, 0, 1.75, s * 3.95, Color("#1b1d21"))
		for i in 5:
			g.b(4.0, 0.08, 0.1, 0, 0.8 + i * 0.5, s * 4.05, Color("#3f444b"))
		l.b(3.4, 0.14, 0.1, 0, 3.0, s * 4.1, Color(1.0, 0.74, 0.40))
	for z: float in [-2.2, 0.2]:
		g.c(0.9, 1.2, 4.4, -4.0, 5.6, z, Color("#4a4035"), 16)
		g.c(1.1, 1.1, 0.3, -4.0, 7.4, z, Color("#8a2a1c"), 16)
	return l.commit(g.commit(ArrayMesh.new(), Mats.named("metal")), Mats.named("glow"))
