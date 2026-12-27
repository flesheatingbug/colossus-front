// Armour, concrete and props: vertex colour plus a texture projected from three sides,
// so generated meshes need no UVs.
shader_type spatial;

uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable; // rgb = tint (0.5 is neutral), a = height
uniform sampler2D detail_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scale = 0.42;
uniform float bump = 1.0;
uniform float base_roughness = 0.44;
uniform float base_metallic = 0.4;
uniform float wet = 0.35;
uniform bool burnt = false;
uniform vec3 inner : source_color = vec3(0.0); // faint light from within, for ice
instance uniform float hit : hint_range(0.0, 1.0) = 0.0;

varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

void fragment() {
	vec3 w = pow(abs(normalize(on + vec3(0.0, 0.0001, 0.0))), vec3(6.0)) + 0.0001;
	w /= w.x + w.y + w.z;
	vec3 p = op * scale;
	vec4 d = texture(detail, p.zy) * w.x + texture(detail, p.xz) * w.y + texture(detail, p.xy) * w.z;
	vec3 nx = texture(detail_normal, p.zy).xyz * 2.0 - 1.0;
	vec3 ny = texture(detail_normal, p.xz).xyz * 2.0 - 1.0;
	vec3 nz = texture(detail_normal, p.xy).xyz * 2.0 - 1.0;
	vec3 offs = vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
	vec3 n = normalize(normalize(on) + offs * bump);
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * n, 0.0)).xyz);
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * d.rgb * 2.0;
	float up = clamp(normalize(mat3(MODEL_MATRIX) * n).y, 0.0, 1.0) * wet;
	ALBEDO = col * (1.0 - up * 0.35);
	ROUGHNESS = clamp(base_roughness + (0.5 - d.a) * 0.35 - up * 0.35, 0.08, 1.0);
	METALLIC = base_metallic;
	EMISSION = vec3(1.0, 0.55, 0.3) * hit + inner * d.g;
	if (burnt) {
		float ember = smoothstep(0.74, 0.92, texture(detail, op.xz * 0.23 + 0.3).a * 0.55 + texture(detail, op.xy * 0.31).r * 0.6);
		ALBEDO *= 0.10;
		ROUGHNESS = 0.95;
		METALLIC = 0.1;
		EMISSION += vec3(1.0, 0.16, 0.02) * ember * (0.8 + 0.4 * sin(TIME * 5.0 + op.x * 3.0));
	}
}
