// City ground: cracked asphalt with worn markings, paving, puddles with rain ripples, and starting pads.
shader_type spatial;

uniform sampler2D asphalt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 half_size = vec2(90.0, 112.0);
uniform float rain = 1.0;

varying vec3 wp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec2 ripple(vec2 p, float t) {
	vec2 c = floor(p);
	vec2 sum = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = c + vec2(float(i), float(j));
			float k = hash(g);
			float ph = fract(t * (0.8 + k * 0.5) + k * 7.0);
			vec2 o = g + vec2(hash(g + floor(t * (0.8 + k * 0.5) + k * 7.0)), hash(g.yx + 3.7)) - p;
			float l = length(o) + 0.0001;
			float r = ph * 1.1;
			sum += o / l * sin(clamp((l - r) * 22.0, -3.1416, 3.1416)) * (1.0 - ph) * smoothstep(0.0, 0.1, ph);
		}
	}
	return sum;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	vec2 d = mod(p, 26.0) - 13.0;
	vec2 ad = abs(d);
	float rd = max(smoothstep(5.03, 4.97, ad.x), smoothstep(5.03, 4.97, ad.y));
	bool out_side = abs(p.x) > half_size.x || abs(p.y) > half_size.y;
	vec4 a = mix(texture(asphalt, p * 0.13), texture(asphalt, p.yx * 0.047 + 0.3), 0.35);
	vec4 s = texture(slab, p * 0.115);
	vec3 col = mix(vec3(0.16, 0.155, 0.15) * s.rgb * 2.0, vec3(0.05, 0.053, 0.058) * a.rgb * 2.0, rd);
	vec3 n = mix(texture(slab_normal, p * 0.115).xyz, texture(asphalt_normal, p * 0.13).xyz, rd) * 2.0 - 1.0;
	float height = mix(s.a, a.a, rd);
	bool X = ad.x < 5.0;
	bool Z = ad.y < 5.0;
	float paint = 0.0;
	if (X != Z) {
		float across = X ? d.x : d.y;
		float along = X ? p.y : p.x;
		float dist = X ? ad.y : ad.x;
		float w = abs(across);
		if (dist > 7.8) paint = smoothstep(0.13, 0.08, abs(w - 0.2));
		if (dist > 5.5 && dist < 7.4) paint = max(paint, step(0.5, fract(across * 0.9)) * step(w, 4.4));
		if (dist > 7.6 && dist < 7.95 && across * (X ? d.y : -d.x) < 0.0) paint = max(paint, step(w, 4.6));
	}
	float n1 = texture(noise, p * 0.021).r;
	float n2 = texture(noise, p * 0.13).r;
	col = mix(col, vec3(0.42, 0.39, 0.28), paint * smoothstep(0.38, 0.6, n1 * 0.45 + n2 * 0.55 + (a.a - 0.5) * 0.4) * rd * 0.8);
	vec2 kerb = vec2(Z ? 0.0 : smoothstep(0.32, 0.0, abs(ad.x - 5.16)), X ? 0.0 : smoothstep(0.32, 0.0, abs(ad.y - 5.16)));
	col = mix(col, vec3(0.13, 0.13, 0.128) * s.rgb * 2.0, max(kerb.x, kerb.y) * (1.0 - rd));
	col *= 1.0 - max(smoothstep(0.5, 0.0, abs(ad.x - 4.8)) * (Z ? 0.0 : 1.0), smoothstep(0.5, 0.0, abs(ad.y - 4.8)) * (X ? 0.0 : 1.0)) * 0.45 * rd;
	// manhole covers
	vec2 mh = abs(mod(p + vec2(10.6, 4.0), 26.0)) - vec2(13.0);
	float mr = length(mh);
	if (mr < 0.62) { col = vec3(0.045) * (0.7 + 0.6 * step(0.5, fract(mh.x * 4.0)) * step(0.5, fract(mh.y * 4.0))) * smoothstep(0.62, 0.55, mr); }
	// starting pads
	bool pad = abs(p.x) < 45.0 && abs(p.y) > half_size.y - 21.0 && abs(p.y) < half_size.y - 1.0;
	if (pad) {
		vec2 t = fract(p / 5.0);
		float e = min(min(t.x, 1.0 - t.x), min(t.y, 1.0 - t.y));
		float st = step(0.5, fract((p.x + p.y) / 2.4));
		vec3 base = vec3(0.075, 0.078, 0.083) * s.rgb * 2.0;
		col = mix(base, mix(vec3(0.015), vec3(0.42, 0.26, 0.03), st), smoothstep(0.4, 0.62, n1 * 0.4 + n2 * 0.6) * 0.8 * step(e, 0.2));
		col *= smoothstep(0.0, 0.025, e) * 0.6 + 0.4;
		rd = 0.6;
	}
	float pool = smoothstep(0.55, 0.64, texture(noise, p * 0.0125 + 0.31).r * 0.72 + n2 * 0.2 + (0.6 - height) * 0.28) * mix(0.45, 1.0, rd);
	float damp = mix(0.55, 0.32, rd) + (0.5 - height) * 0.25;
	vec2 rp = ripple(p * 1.7, TIME) * rain;
	vec3 wn = normalize(vec3(n.x * (1.0 - pool) * 0.9 + rp.x * 0.05 * pool, 1.0, -n.y * (1.0 - pool) * 0.9 + rp.y * 0.05 * pool));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col * (1.0 - pool * 0.55) * (out_side ? 0.5 : 1.0);
	ROUGHNESS = clamp(mix(damp, 0.02, pool), 0.02, 1.0);
	SPECULAR = 0.5;
}
