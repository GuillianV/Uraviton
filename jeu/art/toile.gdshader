// The cloth of the flag: held along the pole (x 0), its tip moves the most in the wind. The rest is the picture made in Blender.
shader_type spatial;
render_mode shadows_disabled;  // its own shadow cut the cloth in two

uniform sampler2D picture : source_color, filter_linear;
uniform vec3 warmth = vec3(0.42, 0.31, 0.2);  // in the shade, yellow turns olive without it
uniform float held_m = 0.35;
uniform float long_m = 3.0;
uniform float swing_m = 0.32;

void vertex() {
	float loose = clamp((VERTEX.x - held_m) / (long_m - held_m), 0.0, 1.0);
	float phase = VERTEX.x * 2.4 - TIME * 5.0;
	VERTEX.z += sin(phase) * swing_m * loose;
	NORMAL = normalize(NORMAL + vec3(-cos(phase) * swing_m * 2.4 * loose * sign(NORMAL.z), 0.0, 0.0));
}

void fragment() {
	ALBEDO = texture(picture, UV).rgb;
	EMISSION = ALBEDO * warmth;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
