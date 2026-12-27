// The cone: rough rock with lava running down channels.
shader_type spatial;

uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

void fragment() {
	vec3 w = pow(abs(normalize(on)), vec3(6.0)) + 0.0001;
	w /= w.x + w.y + w.z;
	vec3 p = op * 0.22;
	vec4 d = texture(detail, p.zy) * w.x + texture(detail, p.xz) * w.y + texture(detail, p.xy) * w.z;
	vec3 nx = texture(detail_normal, p.zy).xyz * 2.0 - 1.0;
	vec3 ny = texture(detail_normal, p.xz).xyz * 2.0 - 1.0;
	vec3 nz = texture(detail_normal, p.xy).xyz * 2.0 - 1.0;
	vec3 n = normalize(normalize(on) + (vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z) * 1.5);
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * n, 0.0)).xyz);
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * d.rgb * 1.6;
	ROUGHNESS = 0.92;
	float a = atan(op.z, op.x) / 6.2832;
	float wander = texture(noise, vec2(a * 2.0, op.y * 0.045)).r + texture(noise, op.xz * 0.07).r * 0.35;
	float line = abs(fract(a * 6.0 + wander * 0.9) - 0.5);
	float gate = step(0.42, texture(noise, vec2(floor(a * 6.0 + wander * 0.9) * 0.37, 0.2)).r);
	float flow = texture(noise, vec2(a * 9.0, op.y * 0.12 + TIME * 0.05)).r;
	float r = length(op.xz);
	float lava = smoothstep(0.055, 0.015, line * mix(1.0, 2.2, smoothstep(4.0, 10.0, r))) * gate;
	float crater = smoothstep(3.1, 2.2, r) * step(8.8, op.y);
	lava = max(lava, crater);
	vec3 hot = mix(vec3(1.0, 0.05, 0.003), vec3(1.0, 0.34, 0.04), smoothstep(0.35, 0.7, flow));
	EMISSION = hot * lava * (1.2 + 4.0 * smoothstep(0.4, 0.75, flow) + crater * 3.0);
	ALBEDO *= 1.0 - lava * 0.9;
}
