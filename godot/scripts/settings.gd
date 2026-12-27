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


## Night sky, fog and post effects. Used by the battle and the title screen.
func make_environment() -> Environment:
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.012, 0.018, 0.035)
	sky_mat.sky_horizon_color = Color(0.10, 0.075, 0.07)
	sky_mat.ground_horizon_color = Color(0.08, 0.06, 0.055)
	sky_mat.ground_bottom_color = Color(0.01, 0.01, 0.012)
	sky_mat.sky_curve = 0.12
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.44, 0.47, 0.54)
	env.ambient_light_energy = 0.23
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
	env.fog_light_color = Color(0.05, 0.055, 0.07)
	env.fog_light_energy = 0.6
	env.fog_density = 0.0022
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


func make_moon() -> DirectionalLight3D:
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, -42, 0)
	moon.light_color = Color(0.74, 0.82, 1.0)
	moon.light_energy = 0.55
	moon.light_volumetric_fog_energy = 0.25
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 150.0
	moon.shadow_blur = 1.4
	return moon
