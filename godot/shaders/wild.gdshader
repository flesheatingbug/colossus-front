// Open ground: two kinds of earth, a hazard layer (lava, quicksand, ice or bog) and the starting pads.
shader_type spatial;

uniform int kind = 1; // 0 arctic, 1 forest, 2 desert, 3 volcano
uniform sampler2D base_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D haz_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D haz_nrm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D mask : filter_linear, repeat_disable; // r = hazard, g = path, b = pad
uniform vec3 base_a : source_color;
uniform vec3 base_b : source_color;
uniform vec3 path_col : source_color;
uniform vec3 haz_col : source_color;
uniform vec2 half_size = vec2(90.0, 112.0);

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	vec2 p = wp.xz;
	float n1 = texture(noise, p * 0.017).r;
	float n2 = texture(noise, p * 0.11 + 0.4).r;
	vec4 m = texture(mask, (p + vec2(100.0, 124.0)) / vec2(200.0, 248.0));
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	vec4 a = mix(texture(base_tex, p * 0.115), texture(base_tex, q * 0.043 + 0.37), 0.4);
	vec4 b = mix(texture(path_tex, q * 0.13), texture(path_tex, p * 0.05 + 0.2), 0.4);
	vec2 hs = p * (kind == 0 ? 0.055 : 0.09);
	if (kind == 3) hs += vec2(TIME * 0.006, TIME * 0.004) + (n2 - 0.5) * 0.12;
	vec4 c = texture(haz_tex, hs);
	float wb = smoothstep(0.32, 0.66, m.g + (b.a - a.a) * 0.35 + (n2 - 0.5) * 0.35);
	float wc = smoothstep(0.42, 0.56, m.r + (n2 - 0.5) * 0.42 + (texture(noise, p * 0.37).r - 0.5) * 0.14);
	vec3 na = texture(base_nrm, p * 0.115).xyz * 2.0 - 1.0;
	vec3 nb = texture(path_nrm, q * 0.13).xyz * 2.0 - 1.0;
	vec3 nc = texture(haz_nrm, hs).xyz * 2.0 - 1.0;
	vec3 n = mix(mix(na, nb, wb), nc, wc);
	vec3 col = mix(base_a, base_b, clamp((n1 - 0.38) * 2.2, 0.0, 1.0)) * a.rgb * 2.0 * (0.72 + n2 * 0.56);
	col = mix(col, path_col * b.rgb * 2.0 * (0.75 + n2 * 0.5), wb);
	float rough = 0.95;
	float strength = 1.0;
	vec3 glow = vec3(0.0);
	if (kind == 0) {
		rough = mix(0.62, 0.95, n2);
		vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
		vec4 deep = texture(haz_tex, hs - v.xz / max(v.y, 0.3) * 0.05 + 0.13);
		vec3 ice = haz_col * (0.25 + deep.rgb * 1.1) + vec3(0.45, 0.55, 0.6) * smoothstep(0.56, 0.78, c.a) * 0.7;
		float snow_on = smoothstep(0.52, 0.86, n2 * 0.55 + n1 * 0.5);
		col = mix(col, mix(ice, col, snow_on * 0.45), wc);
		rough = mix(rough, mix(0.07, 0.8, snow_on), wc);
		strength = mix(1.0, 0.35, wc);
	} else if (kind == 1) {
		float pool = wc * smoothstep(0.52, 0.42, c.a * 0.5 + n2 * 0.5);
		col = mix(col, haz_col * c.rgb * 2.0 * (1.0 - pool * 0.6), wc);
		rough = mix(mix(0.9, 0.55, wc), 0.03, pool);
		strength = 1.0 - pool * 0.96;
	} else if (kind == 2) {
		float l = length(fract(p / 13.0) - 0.5);
		col = mix(col, haz_col * c.rgb * 2.0, wc);
		rough = mix(0.93, 0.42, wc);
		n = mix(n, vec3(sin(p.x * 1.3 + n1 * 30.0 + TIME * 0.7) * 0.12, sin(p.y * 1.1 + n1 * 24.0 - TIME * 0.5) * 0.12, 1.0) + nc * vec3(0.5, 0.5, 0.0), wc);
	} else {
		float crack = 1.0 - c.a;
		float swell = texture(noise, p * 0.03 + TIME * 0.004).r;
		float heat = smoothstep(0.50, 0.95, crack * 0.8 + swell * 0.55);
		float rim = smoothstep(0.12, 0.42, m.r + (n2 - 0.5) * 0.3) * (1.0 - wc);
		col = mix(col, haz_col * c.rgb, wc);
		glow = mix(vec3(1.0, 0.045, 0.002), vec3(1.0, 0.30, 0.035), heat) * wc * (heat * 7.0 + 0.10 * swell);
		glow += vec3(1.0, 0.07, 0.006) * rim * smoothstep(0.62, 0.30, a.a) * 1.1;
	}
	if (m.b > 0.5) {
		vec2 t = fract(p / 5.0);
		float e = min(min(t.x, 1.0 - t.x), min(t.y, 1.0 - t.y));
		float st = step(0.5, fract((p.x + p.y) / 2.4));
		vec4 s = texture(slab, p * 0.115);
		vec3 pad = mix(vec3(0.075, 0.078, 0.083) * s.rgb * 2.0, mix(vec3(0.015), vec3(0.42, 0.26, 0.03), st), smoothstep(0.4, 0.62, n1 * 0.4 + n2 * 0.6) * 0.8 * step(e, 0.2));
		float cover = smoothstep(0.52, 0.70, n2 * 0.7 + a.a * 0.45) * 0.85; // drifted over in places
		col = mix(pad * (smoothstep(0.0, 0.025, e) * 0.6 + 0.4), col, cover);
		n = mix(vec3(0.0, 0.0, 1.0), n, cover);
		rough = mix(0.7, rough, cover);
	}
	vec3 up = normalize(wn);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up + vec3(n.x, 0.0, -n.y) * strength), 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = rough;
	EMISSION = glow;
}
