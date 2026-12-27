class_name Obstacle
extends RefCounted
## Something that blocks the way: a building, car, tree or fuel tank.

var kind := ""
var pos := Vector2.ZERO
var half := Vector2.ZERO ## Box half size; zero means round.
var radius := 1.0
var height := 1.0
var armour := 1.0
var full := 1.0
var dead := false
var burning := 0.0
var node: Node3D
var body: StaticBody3D
var cells: Array[int] = []
var team := -1 ## Whose fort it belongs to. Their own shots pass over it.
var head: MeshInstance3D ## A turret's gun.
var aim := 0.0
var ready_in := 0.0
var look_in := 0.0
var target: Mech


func is_building() -> bool:
	return kind == "building"


func holds(p: Vector2, pad := 0.0) -> bool:
	if half.x > 0.0:
		return absf(p.x - pos.x) < half.x + pad and absf(p.y - pos.y) < half.y + pad
	return p.distance_squared_to(pos) < (radius + pad) * (radius + pad)
