// The campaign map: a relief of the continent at night, with borders, owners and fog of war.
shader_type canvas_item;

uniform vec2 offset;
uniform float zoom = 1.0;
uniform vec2 view_size = vec2(1600.0, 900.0);
uniform sampler2D ids : filter_nearest, repeat_disable;
uniform sampler2D land : filter_linear, repeat_disable; // r height above sea, g cells to the border, b hills, a volcano
uniform sampler2D info : filter_nearest, repeat_disable; // row 0: owner colour, alpha 1 if owned. Row 1: terrain, seen, mark
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D snow : filter_linear_mipmap, repeat_enable;
uniform sampler2D grass : filter_linear_mipmap, repeat_enable;
uniform sampler2D sand : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock : filter_linear_mipmap, repeat_enable;

const vec2 SIZE = vec2(1200.0, 800.0);
const float STEP = 2.5;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

int cell(ivec2 c) {
	if (c.x < 0 || c.y < 0 || c.x >= 480 || c.y >= 320) {
		return 255;
	}
	return int(texelFetch(ids, c, 0).r * 255.0 + 0.5);
}

// The country at a point, with borders rounded off by letting nearby cells vote. lead is 0 on a border.
int country(vec2 p, out float lead) {
	vec2 g = p / STEP - 0.5;
	vec2 b = floor(g + 0.5);
	vec2 f = g - b;
	vec3 wx = vec3(0.5 * (0.5 - f.x) * (0.5 - f.x), 0.75 - f.x * f.x, 0.5 * (0.5 + f.x) * (0.5 + f.x));
	vec3 wy = vec3(0.5 * (0.5 - f.y) * (0.5 - f.y), 0.75 - f.y * f.y, 0.5 * (0.5 + f.y) * (0.5 + f.y));
	int id[9];
	float w[9];
	for (int i = 0; i < 9; i++) {
		id[i] = cell(ivec2(b) + ivec2(i % 3 - 1, i / 3 - 1));
		w[i] = wx[i % 3] * wy[i / 3];
	}
	int best = 255;
	float most = 0.0;
	for (int i = 0; i < 9; i++) {
		float sum = 0.0;
		for (int j = 0; j < 9; j++) {
			sum += id[j] == id[i] ? w[j] : 0.0;
		}
		if (sum > most) {
			most = sum;
			best = id[i];
		}
	}
	lead = most * 2.0 - 1.0;
	return best;
}

vec3 city(vec2 p, out vec3 glow) {
	glow = vec3(0.0);
	vec2 q = mat2(vec2(0.94, -0.34), vec2(0.34, 0.94)) * p / 5.6;
	vec2 i = floor(q);
	vec2 f = q - i;
	float h = hash(i);
	float street = step(f.x, 0.17) + step(f.y, 0.17);
	if (street > 0.0 || h < 0.08) {
		float traffic = step(0.86, hash(floor(q * 6.0) + 3.0));
		glow = vec3(1.0, 0.62, 0.28) * traffic * 0.45;
		return vec3(0.075, 0.08, 0.09);
	}
	vec3 c = mix(vec3(0.13, 0.14, 0.155), vec3(0.32, 0.31, 0.30), h);
	c *= 1.0 + 0.45 * step(f.x, 0.27) + 0.35 * step(f.y, 0.27) - 0.45 * step(0.88, f.x) - 0.35 * step(0.88, f.y);
	float lit = step(0.80, hash(floor(q * 5.0)));
	glow = mix(vec3(1.0, 0.70, 0.34), vec3(0.55, 0.78, 1.0), step(0.8, hash(i + 5.0))) * lit * step(0.35, hash(i + 2.0)) * 0.75;
	return c;
}

vec3 forest(vec2 p, vec3 ground) {
	vec3 c = ground;
	for (int layer = 0; layer < 2; layer++) {
		float s = layer == 0 ? 3.4 : 2.5;
		vec2 q = p / s + float(layer) * 7.3;
		vec2 i = floor(q);
		for (int k = 0; k < 9; k++) {
			vec2 n = i + vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
			float h = hash(n + float(layer) * 19.0);
			float grove = texture(noise, n * s * 0.0065).r;
			if (h > 0.25 + grove * 1.15) {
				continue;
			}
			vec2 d = q - (n + 0.5 + (vec2(hash(n + 1.7), hash(n + 9.2)) - 0.5) * 0.8);
			float r = 0.42 + 0.22 * hash(n + 4.4);
			c *= 1.0 - 0.45 * smoothstep(r * 1.25, r * 0.6, length(d - vec2(0.24, 0.24)));
			vec3 leaf = mix(vec3(0.075, 0.135, 0.055), vec3(0.17, 0.235, 0.085), h * 1.4) * (1.05 - dot(d, vec2(0.75)));
			c = mix(c, leaf, smoothstep(r, r * 0.82, length(d)));
		}
	}
	return c;
}

void fragment() {
	vec2 p = (UV * view_size - offset) / zoom;
	vec2 wiggle = vec2(texture(noise, p * 0.011).r, texture(noise, p.yx * 0.011 + 0.5).r) - 0.5;
	vec2 fine = vec2(texture(noise, p * 0.05).r, texture(noise, p.yx * 0.05 + 0.3).r) - 0.5;
	vec2 q = p + wiggle * 9.0 + fine * 3.0;
	float lead;
	int id = country(q, lead);
	vec2 uv = q / SIZE;
	vec4 l = texture(land, uv);
	vec3 c;
	vec3 glow = vec3(0.0);
	if (id == 255) {
		float off = p.x < 0.0 || p.y < 0.0 || p.x > SIZE.x || p.y > SIZE.y ? -1.0 : l.r;
		float deep = clamp(-off * 1.25, 0.0, 1.0);
		float w1 = texture(noise, p * 0.012 + TIME * vec2(0.004, 0.002)).r;
		float w2 = texture(noise, p * 0.031 - TIME * vec2(0.003, 0.005)).r;
		c = mix(vec3(0.050, 0.125, 0.165), vec3(0.010, 0.026, 0.050), pow(deep, 0.55));
		c *= 0.8 + 0.45 * w1 * w2 * 2.0;
		c += vec3(0.16, 0.24, 0.30) * smoothstep(0.60, 0.95, w1 * 0.5 + w2 * 0.6) * 0.16;
		// surf where the land begins
		float surf = 0.0;
		for (int k = 0; k < 8; k++) {
			float a = float(k) * 0.785;
			surf += cell(ivec2((q + vec2(cos(a), sin(a)) * 5.5) / STEP)) != 255 ? 0.125 : 0.0;
		}
		c += vec3(0.20, 0.30, 0.34) * smoothstep(0.1, 0.6, surf + (w2 - 0.5) * 0.5) * 0.7;
	} else {
		vec4 owner = texelFetch(info, ivec2(id, 0), 0);
		vec4 state = texelFetch(info, ivec2(id, 1), 0);
		// terrain spills a little over borders
		float spare;
		int near_id = country(p + wiggle * 34.0 + fine * 12.0, spare);
		int ground = int(texelFetch(info, ivec2(near_id == 255 ? id : near_id, 1), 0).r * 255.0 + 0.5);
		vec2 e = vec2(1.6, 0.0);
		float hx = texture(land, (q + e.xy) / SIZE).b - texture(land, (q - e.xy) / SIZE).b;
		float hy = texture(land, (q + e.yx) / SIZE).b - texture(land, (q - e.yx) / SIZE).b;
		float slope = 0.62;
		vec4 a;
		if (ground == 0) {
			a = texture(snow, p * 0.017);
			c = a.rgb * vec3(0.60, 0.68, 0.78) + smoothstep(9.0, 13.0, l.b) * 0.10;
			slope = 0.75;
		} else if (ground == 1) {
			a = texture(grass, p * 0.02);
			c = forest(p, a.rgb * vec3(0.42, 0.46, 0.24));
			slope = 0.35;
		} else if (ground == 2) {
			a = texture(sand, p * 0.016);
			float dune = sin(p.y * 0.42 + p.x * 0.12 + texture(noise, p * 0.006).r * 26.0);
			c = a.rgb * vec3(0.66, 0.50, 0.30) * (0.92 + 0.16 * dune);
		} else if (ground == 3) {
			a = texture(rock, p * 0.015);
			c = a.rgb * vec3(0.27, 0.245, 0.25);
			slope = 0.95;
			float vein = abs(texture(noise, p * 0.013 + 0.2).r + (a.a - 0.5) * 0.10 - 0.5);
			float pulse = 0.75 + 0.25 * sin(TIME * 0.9 + p.x * 0.05);
			glow = vec3(1.0, 0.20, 0.03) * (smoothstep(0.017, 0.004, vein) + 0.18 * smoothstep(0.06, 0.0, vein)) * pulse;
		} else {
			c = city(p, glow);
			slope = 0.2;
		}
		vec3 n = normalize(vec3(-hx * slope, -hy * slope, 1.0));
		float light = max(0.0, dot(n, normalize(vec3(-0.55, -0.65, 0.62))));
		c *= 0.30 + 1.25 * light;
		float crater = smoothstep(0.80, 0.90, l.a);
		c *= 1.0 - crater;
		glow = mix(glow, vec3(1.0, 0.36 + 0.2 * texture(noise, p * 0.06 + TIME * 0.03).r, 0.06), crater);
		// smoke drifting off the volcano
		float haze = smoothstep(0.45, 0.9, l.a) * texture(noise, p * 0.02 - TIME * vec2(0.02, 0.008)).r;
		c = mix(c, vec3(0.10, 0.09, 0.095), haze * 0.55);
		// coast and empire colours
		c *= 0.62 + 0.38 * smoothstep(0.0, 0.10, l.r);
		if (owner.a > 0.5) {
			float front = 0.0;
			for (int k = 0; k < 16; k++) {
				float ang = float(k) * 0.3927;
				float reach = k % 2 == 0 ? 7.5 : 4.0;
				int o = cell(ivec2((q + vec2(cos(ang), sin(ang)) * reach) / STEP));
				vec4 other = o == 255 ? vec4(0.0) : texelFetch(info, ivec2(o, 0), 0);
				front += distance(other, owner) > 0.05 ? 0.0625 : 0.0;
			}
			float grey = dot(c, vec3(0.3, 0.5, 0.2));
			c = mix(c, owner.rgb * (0.30 + grey * 1.1), 0.24);
			c = mix(c, owner.rgb * 0.88, smoothstep(0.03, 0.42, front) * 0.80);
		}
		if (state.g < 0.5) {
			c = mix(vec3(dot(c, vec3(0.33))), c, 0.5) * 0.62;
			glow *= 0.30;
		}
		c += glow * 0.85;
		int mark = int(state.b * 255.0 + 0.5);
		float inner = 1.0 - smoothstep(0.6, 3.4, l.g + (lead - 1.0) * 1.5);
		if (mark == 1) {
			c += vec3(0.10) + vec3(0.85) * inner * (0.75 + 0.25 * sin(TIME * 4.0));
		} else if (mark == 2) {
			c += vec3(0.16, 0.075, 0.0) * (1.0 + 0.6 * sin(TIME * 5.0)) + vec3(1.0, 0.62, 0.10) * inner * 0.7;
		} else if (mark == 3) {
			c += vec3(0.02, 0.09, 0.05) + vec3(0.35, 0.95, 0.55) * inner * 0.55;
		} else if (mark == 4) {
			c += vec3(0.045);
		}
	}
	// thin dark line along every border
	c *= mix(0.12, 1.0, smoothstep(0.05, 0.05 + 0.55 / max(zoom, 0.8), lead));
	vec2 v = UV - 0.5;
	c *= 1.0 - dot(v, v) * 0.55;
	COLOR = vec4(c, 1.0);
}
