class_name Mats
## Shared materials, made once.

static var _made := {}
const T := "res://assets/textures/"


static func picture(id: String) -> Texture2D:
	return load(T + id + (".png" if ResourceLoader.exists(T + id + ".png") else ".webp"))


static func _surface(tex: String, scale: float, bump: float, rough: float, metal: float, wet: float, burnt := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/surface.gdshader")
	m.set_shader_parameter("detail", picture(tex + "_albedo"))
	m.set_shader_parameter("detail_normal", picture(tex + "_normal"))
	m.set_shader_parameter("scale", scale)
	m.set_shader_parameter("bump", bump)
	m.set_shader_parameter("base_roughness", rough)
	m.set_shader_parameter("base_metallic", metal)
	m.set_shader_parameter("wet", wet)
	m.set_shader_parameter("burnt", burnt)
	return m


static func named(id: String) -> Material:
	if _made.has(id):
		return _made[id]
	var m: Material
	match id:
		"metal": m = _surface("metal", 0.42, 1.0, 0.42, 0.45, 0.35)
		"burnt": m = _surface("metal", 0.42, 1.4, 0.9, 0.1, 0.0, true)
		"concrete": m = _surface("slab", 0.17, 1.0, 0.85, 0.0, 0.5)
		"rubble": m = _surface("rock", 0.5, 1.2, 0.92, 0.0, 0.4)
		"rock": m = _surface("rock", 0.17, 1.5, 0.9, 0.0, 0.15)
		"ice":
			m = _surface("ice", 0.15, 0.9, 0.16, 0.0, 0.0)
			(m as ShaderMaterial).set_shader_parameter("inner", Color(0.004, 0.02, 0.035))
		"cone":
			var v := ShaderMaterial.new()
			v.shader = load("res://shaders/volcano.gdshader")
			v.set_shader_parameter("detail", picture("rock_albedo"))
			v.set_shader_parameter("detail_normal", picture("rock_normal"))
			v.set_shader_parameter("noise", picture("noise"))
			m = v
		"blades":
			var k := ShaderMaterial.new()
			k.shader = load("res://shaders/foliage.gdshader")
			k.set_shader_parameter("leaf", picture("grass_blades"))
			k.set_shader_parameter("sway", 2.0)
			m = k
		"facade":
			var f := ShaderMaterial.new()
			f.shader = load("res://shaders/facade.gdshader")
			f.set_shader_parameter("detail", load(T + "slab_albedo.png"))
			f.set_shader_parameter("detail_normal", load(T + "slab_normal.png"))
			f.set_shader_parameter("noise", load(T + "noise.png"))
			m = f
		"ground":
			var g := ShaderMaterial.new()
			g.shader = load("res://shaders/ground.gdshader")
			g.set_shader_parameter("asphalt", load(T + "asphalt_albedo.png"))
			g.set_shader_parameter("asphalt_normal", load(T + "asphalt_normal.png"))
			g.set_shader_parameter("slab", load(T + "slab_albedo.png"))
			g.set_shader_parameter("slab_normal", load(T + "slab_normal.png"))
			g.set_shader_parameter("noise", load(T + "noise.png"))
			m = g
		"fir":
			var l := ShaderMaterial.new()
			l.shader = load("res://shaders/foliage.gdshader")
			l.set_shader_parameter("leaf", load(T + "fir.png"))
			m = l
		"glow", "hot":
			var e := ShaderMaterial.new()
			e.shader = load("res://shaders/glow.gdshader")
			e.set_shader_parameter("energy", 5.0 if id == "glow" else 9.0)
			m = e
	_made[id] = m
	return m
