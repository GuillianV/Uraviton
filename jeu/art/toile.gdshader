// The cloth of the banners: held at the top, the bottom moves in the wind. The rest is the picture made in Blender.
shader_type spatial;

uniform sampler2D picture : source_color, filter_linear;
uniform float top_m = 5.5;
uniform float height_m = 3.6;
uniform float swing_m = 0.22;

void vertex() {
	float loose = clamp((top_m - VERTEX.y) / height_m, 0.0, 1.0);
	float phase = TIME * 2.6 + VERTEX.y * 1.5 + VERTEX.x * 0.9 + MODEL_MATRIX[3].x;
	VERTEX.z += sin(phase) * swing_m * loose;
	NORMAL = normalize(NORMAL + vec3(0.0, -cos(phase) * swing_m * 1.5 * loose * sign(NORMAL.z), 0.0));
}

void fragment() {
	ALBEDO = texture(picture, UV).rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
