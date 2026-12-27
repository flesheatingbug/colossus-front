// Moves particles that scripts emit one at a time.
// CUSTOM on emit: x = size, y = drag, z = gravity, w = starting age
shader_type particles;
render_mode keep_data;

uniform float life = 1.0;

void start() {
}

void process() {
	VELOCITY.y -= CUSTOM.z * DELTA;
	VELOCITY *= exp(-CUSTOM.y * DELTA);
	CUSTOM.w = min(CUSTOM.w + DELTA / life, 1.0);
	if (TRANSFORM[3].y < 0.15 && VELOCITY.y < 0.0) {
		VELOCITY.y *= -0.3;
		VELOCITY.xz *= 0.6;
	}
}
