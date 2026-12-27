shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D sheet : filter_linear_mipmap;
uniform float growth = 1.4;
uniform bool stretch = false; // sparks stretch along their path

varying float age;
varying flat vec2 cell;

void vertex() {
	age = INSTANCE_CUSTOM.w;
	float k = fract(sin(float(INSTANCE_ID) * 91.7) * 4375.5);
	float s = INSTANCE_CUSTOM.x * (1.0 + age * growth);
	cell = vec2(floor(k * 2.0), floor(fract(k * 7.0) * 2.0));
	float r = k * 6.283 + age * (k - 0.5) * 3.0;
	vec2 v = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * VERTEX.xy * s;
	VERTEX = vec3(v, 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	if (age >= 0.999) discard;
	float f = 1.0 - age;
	if (stretch) {
		float g = pow(clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0), 1.5);
		ALBEDO = COLOR.rgb * g * f * 7.0;
	} else {
		vec4 t = texture(sheet, (UV + cell) * 0.5);
		float heat = clamp(t.r * f * 1.5, 0.0, 1.0);
		vec3 c = mix(vec3(0.9, 0.06, 0.005), vec3(1.0, 0.36, 0.05), smoothstep(0.15, 0.55, heat));
		c = mix(c, vec3(1.0, 0.78, 0.42), smoothstep(0.55, 1.0, heat));
		ALBEDO = c * COLOR.rgb * t.a * (0.12 + heat * heat * 1.5) * smoothstep(0.0, 0.5, f) * smoothstep(0.16, 0.48, heat); // no lingering red haze
	}
}
