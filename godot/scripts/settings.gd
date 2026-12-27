extends Node
## Graphics and sound choices, saved to user://settings.cfg.

const PATH := "user://settings.cfg"
const QUALITY_NAMES := ["Low", "Medium", "High"]

var quality := 2
var music := true
var sound := true


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		quality = clampi(cfg.get_value("video", "quality", 2), 0, 2)
		music = cfg.get_value("audio", "music", true)
		sound = cfg.get_value("audio", "sound", true)
	apply()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "quality", quality)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sound", sound)
	cfg.save(PATH)
	apply()


func apply() -> void:
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	vp.scaling_3d_scale = [0.75, 1.0, 1.0][quality]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][quality], true)
	Sfx.set_enabled(sound, music)


## Light and air for each terrain, in the order of GameData.TERRAINS.
const MOODS: Array[Dictionary] = [
	{"top": Color(0.010, 0.022, 0.045), "horizon": Color(0.05, 0.09, 0.13), "ambient": Color(0.50, 0.56, 0.66), "ambient_energy": 0.27, "fog": Color(0.07, 0.10, 0.14), "density": 0.003, "sun": Color(0.84, 0.90, 1.0), "energy": 0.55, "angle": Vector3(-44, -38, 0)},
	{"top": Color(0.008, 0.016, 0.022), "horizon": Color(0.04, 0.06, 0.06), "ambient": Color(0.46, 0.52, 0.50), "ambient_energy": 0.34, "fog": Color(0.05, 0.07, 0.07), "density": 0.004, "sun": Color(0.86, 0.92, 1.0), "energy": 1.15, "angle": Vector3(-50, -46, 0)},
	{"top": Color(0.03, 0.025, 0.05), "horizon": Color(0.30, 0.13, 0.06), "ambient": Color(0.50, 0.48, 0.56), "ambient_energy": 0.32, "fog": Color(0.16, 0.10, 0.07), "density": 0.003, "sun": Color(1.0, 0.80, 0.60), "energy": 0.95, "angle": Vector3(-28, -58, 0)},
	{"top": Color(0.020, 0.008, 0.010), "horizon": Color(0.20, 0.05, 0.02), "ambient": Color(0.52, 0.48, 0.52), "ambient_energy": 0.42, "fog": Color(0.10, 0.04, 0.03), "density": 0.004, "sun": Color(0.92, 0.88, 0.96), "energy": 0.75, "angle": Vector3(-50, -40, 0)},
	{"top": Color(0.012, 0.018, 0.035), "horizon": Color(0.10, 0.075, 0.07), "ambient": Color(0.44, 0.47, 0.54), "ambient_energy": 0.23, "fog": Color(0.05, 0.055, 0.07), "density": 0.0022, "sun": Color(0.74, 0.82, 1.0), "energy": 0.55, "angle": Vector3(-52, -42, 0)},
]


## Night sky, fog and post effects. Used by the battle and the title screen.
func make_environment(terrain := 4) -> Environment:
	var mood := MOODS[terrain]
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = mood.top
	sky_mat.sky_horizon_color = mood.horizon
	sky_mat.ground_horizon_color = mood.horizon
	sky_mat.ground_bottom_color = Color(0.01, 0.01, 0.012)
	sky_mat.sky_curve = 0.12
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = mood.ambient
	env.ambient_light_energy = mood.ambient_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_light_color = mood.fog
	env.fog_light_energy = 0.6
	env.fog_density = mood.density
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.05
	env.ssao_enabled = quality >= 1
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.4
	env.ssr_enabled = quality >= 2
	env.ssr_max_steps = 48
	env.volumetric_fog_enabled = quality >= 2
	env.volumetric_fog_density = 0.0055
	env.volumetric_fog_albedo = Color(0.75, 0.82, 0.95)
	env.volumetric_fog_length = 120.0
	env.volumetric_fog_ambient_inject = 0.0
	return env


func make_moon(terrain := 4) -> DirectionalLight3D:
	var mood := MOODS[terrain]
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = mood.angle
	moon.light_color = mood.sun
	moon.light_energy = mood.energy
	moon.light_volumetric_fog_energy = 0.25
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 150.0
	moon.shadow_blur = 1.4
	return moon
