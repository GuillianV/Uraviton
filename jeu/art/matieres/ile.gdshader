// The land of the island: dark lawn, wavy layers of earth on the cliffs and in the gashes, pale sand at the sea.
// UV.x: metres under the lip of a gash, which gets darker and stays brown: never the blue of the water. UV.y: 0 lawn, 1 earth, 2 sand.
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
uniform vec3 tint : source_color = vec3(0.62, 0.84, 0.86);
uniform float picture_m = 6.0;
uniform vec3 earth_light : source_color = vec3(0.70, 0.47, 0.30);
uniform vec3 earth_dark : source_color = vec3(0.58, 0.36, 0.23);
uniform vec3 earth_deep : source_color = vec3(0.34, 0.21, 0.15);
uniform vec3 sand : source_color = vec3(0.90, 0.82, 0.66);
uniform float layer_m = 0.44;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 colour;
	if (UV.y < 0.5) {
		colour = texture(picture, place.xz / picture_m).rgb * tint;
	} else if (UV.y < 1.5) {
		float along = place.x + place.z;
		float height = place.y + 0.07 * sin(along * 1.9) + 0.04 * sin(along * 4.3 + 1.0);
		float soft = fwidth(height) * PI / layer_m + 0.02;
		colour = mix(earth_dark, earth_light, smoothstep(-soft, soft, sin(height * PI / layer_m)));
		colour = mix(colour, earth_deep, smoothstep(0.0, 3.2, UV.x));
	} else {
		colour = sand;
	}
	ALBEDO = colour;
	ROUGHNESS = 1.0;
}
