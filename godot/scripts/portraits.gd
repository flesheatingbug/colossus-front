class_name Portraits
## Small pictures of each machine in an empire's colours, taken once and kept.

const SIZE := 192
static var _made := {}


static func of(kind: int, empire: int) -> Texture2D:
	return _made.get(empire, {}).get(kind)


## Takes all nine pictures for an empire. Needs a frame or two.
static func take(host: Node, empire: int) -> void:
	if _made.has(empire) or DisplayServer.get_name() == "headless":
		return
	_made[empire] = {}
	var views: Array[SubViewport] = []
	for kind in 9:
		var view := SubViewport.new()
		view.size = Vector2i(SIZE, SIZE)
		view.own_world_3d = true
		view.transparent_bg = true
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		host.add_child(view)
		var m := Mech.new()
		m.setup(kind, 0, GameData.empire(empire).color)
		view.add_child(m)
		m.scale = Vector3.ONE
		m.rotation.y = 0.55
		var env := Environment.new()
		env.background_mode = Environment.BG_CLEAR_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.62, 0.70, 0.85)
		env.ambient_light_energy = 0.55
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		var world := WorldEnvironment.new()
		world.environment = env
		view.add_child(world)
		var key := DirectionalLight3D.new()
		key.rotation_degrees = Vector3(-38, 32, 0)
		key.light_energy = 2.4
		key.light_color = Color(1.0, 0.94, 0.84)
		view.add_child(key)
		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = Vector3(-18, 205, 0)
		rim.light_energy = 1.4
		rim.light_color = Color(0.55, 0.72, 1.0)
		view.add_child(rim)
		var cam := Camera3D.new()
		cam.fov = 26
		view.add_child(cam)
		var box := m.torso.get_aabb()
		var top := m.hip + box.end.y
		var middle := Vector3(0, top * 0.52, 0.15)
		cam.position = middle + Vector3(0, 0.22, 1).normalized() * maxf(top, box.size.x) * 2.75
		cam.look_at_from_position(cam.position, middle)
		cam.current = true
		views.append(view)
	for n in 2:
		await RenderingServer.frame_post_draw
	for kind in 9:
		var img := views[kind].get_texture().get_image()
		img.generate_mipmaps()
		_made[empire][kind] = ImageTexture.create_from_image(img)
		views[kind].queue_free()
