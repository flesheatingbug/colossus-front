shader_type spatial;
render_mode unshaded;
uniform float energy = 4.0;
void fragment() {
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * energy;
}
