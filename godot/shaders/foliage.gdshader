shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic;
uniform float sway = 1.0;
instance uniform float char_amount : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float t = TIME * 1.7 + w.x * 0.35 + w.z * 0.21;
	VERTEX.x += sin(t) * 0.035 * sway * VERTEX.y;
	VERTEX.z += cos(t * 0.8) * 0.025 * sway * VERTEX.y;
}

void fragment() {
	vec4 c = texture(leaf, UV);
	ALBEDO = c.rgb * max(COLOR.rgb, vec3(0.0)) * mix(1.0, 0.08, char_amount);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 0.6;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
