// Building walls: rows of windows, some lit, that go dark and burn as the building takes damage.
shader_type spatial;

uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform float seed = 0.0;
instance uniform float damage : hint_range(0.0, 1.0) = 0.0;

varying vec3 op;
varying vec3 on;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

void fragment() {
	vec3 a = abs(on);
	bool side_x = a.x > a.z;
	vec2 uv = side_x ? op.zy : op.xy;
	vec4 d = a.y > 0.6 ? texture(detail, op.xz * 0.13 + seed) : texture(detail, uv * 0.13 + seed);
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * d.rgb * 2.0;
	float rough = 0.85;
	float bump = 1.0;
	vec3 glow = vec3(0.0);
	vec2 hp = a.y > 0.6 ? op.xz : uv + on.xz * 3.7;
	float burn = texture(noise, hp * 0.052 + seed).r * 0.75 + texture(noise, hp * 0.19 + seed).r * 0.25;
	float edge = 0.86 - damage * 0.36;
	float hurt = smoothstep(edge, edge + 0.07, burn) * step(0.02, damage);
	if (a.y < 0.6) {
		float sd = side_x ? sign(on.x) * 3.0 : sign(on.z);
		bool shop = op.y < 1.75;
		vec2 c = shop ? vec2(uv.x / 2.3 + 0.5, op.y / 1.75) : vec2(uv.x / 1.05 + 0.5, (op.y - 1.75) / 1.25);
		vec2 id = floor(c) + (shop ? 40.0 : 0.0);
		vec2 f = fract(c);
		vec2 aa = fwidth(c) + 0.012;
		vec2 lo = shop ? vec2(0.06, 0.16) : vec2(0.15, 0.24);
		vec2 hi = shop ? vec2(0.94, 0.80) : vec2(0.85, 0.88);
		vec2 m = smoothstep(lo, lo + aa, f) * smoothstep(hi, hi - aa, f);
		float win = m.x * m.y;
		win -= win * (1.0 - smoothstep(0.02, 0.02 + aa.x, abs(f.x - 0.5)));
		win *= 1.0 - (1.0 - smoothstep(0.015, 0.015 + aa.y, abs(f.y - 0.62))) * 0.8;
		float r = hash(id + vec2(seed * 97.0, sd * 13.0));
		float q = hash(id * 1.7 + seed * 31.0);
		col *= mix(1.0, 0.6, smoothstep(0.1, 0.0, f.y) + smoothstep(0.95, 1.0, f.y));
		col *= mix(1.0, 0.55, smoothstep(3.0, 0.0, op.y) * d.a); // grime near the street
		col *= mix(1.0, 0.75, smoothstep(0.55, 0.9, texture(detail, vec2(uv.x * 0.4, uv.y * 0.03) + seed).r)); // rain streaks
		col = mix(col, vec3(0.015, 0.022, 0.03), win);
		rough = mix(rough, 0.05, win);
		bump = 1.0 - win;
		if (r > (shop ? 0.55 : 0.74)) {
			vec3 lamp = q > 0.82 ? vec3(0.5, 0.78, 1.0) : mix(vec3(1.0, 0.52, 0.18), vec3(1.0, 0.78, 0.45), q);
			float blind = 0.5 + 0.5 * step(0.3, fract(f.y * 1.2 + q));
			float room = 0.65 + 0.35 * hash(floor(vec2(uv.x * 5.0, op.y * 4.0)) + id);
			glow = lamp * win * blind * room * (0.7 + q) * (shop ? 2.2 : 1.7);
			glow *= step(damage * 1.35, hash(id.yx + seed * 7.0)); // lights go out as it is shot up
		}
	}
	col = mix(col, vec3(0.008), hurt);
	rough = mix(rough, 0.95, hurt);
	glow *= 1.0 - hurt;
	glow += vec3(1.0, 0.2, 0.03) * smoothstep(edge - 0.015, edge + 0.02, burn) * smoothstep(edge + 0.085, edge + 0.03, burn) * smoothstep(0.1, 0.5, damage) * (0.9 + 0.5 * sin(TIME * 6.0 + op.x * 2.0)) * smoothstep(0.42, 0.75, texture(noise, hp * 0.31 + 0.4).r) * 1.7;
	vec3 tn = texture(detail_normal, (a.y > 0.6 ? op.xz : uv) * 0.13 + seed).xyz * 2.0 - 1.0;
	vec3 n = a.y > 0.6 ? vec3(tn.x, 1.0, tn.y) : (side_x ? on + vec3(0.0, tn.y, tn.x) * bump : on + vec3(tn.x, tn.y, 0.0) * bump);
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * normalize(n), 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = rough;
	EMISSION = glow;
}
