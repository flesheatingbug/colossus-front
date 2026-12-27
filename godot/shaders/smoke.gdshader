shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;

uniform sampler2D sheet : filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float growth = 3.0;
uniform float opacity = 0.6;

varying float age;
varying flat vec2 cell;

void vertex() {
	age = INSTANCE_CUSTOM.w;
	float id = float(INSTANCE_ID);
	float k = fract(sin(id * 91.7) * 4375.5);
	float r = k * 6.283 + age * (k - 0.5) * 2.4;
	float s = INSTANCE_CUSTOM.x * (1.0 + (1.0 - pow(1.0 - age, 2.0)) * growth);
	cell = vec2(floor(k * 2.0), floor(fract(k * 7.0) * 2.0));
	vec2 v = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * VERTEX.xy * s;
	VERTEX = vec3(v, 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	NORMAL = normalize(vec3(v * 0.6 / max(s, 0.01), 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	if (age >= 0.999) discard;
	vec4 t = texture(sheet, (UV + cell) * 0.5);
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float soft = clamp((VERTEX.z - q.z / q.w) * 0.8, 0.0, 1.0);
	ALBEDO = COLOR.rgb * t.r;
	ALPHA = t.a * COLOR.a * opacity * min(age * 9.0 + 0.25, 1.0) * pow(1.0 - age, 1.1) * soft;
	BACKLIGHT = vec3(0.35);
}
