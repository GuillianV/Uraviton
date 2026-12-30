// The land of the island: dark lawn, wavy layers of earth on the cliffs and in the gashes, pale sand at the sea.
// UV.x: metres under the lip. UV.y: 0 lawn, 1 earth of the coast, 2 sand, 3 gash, 4 rock.
// A gash has no layers, they looked like a step seen from the front: a pale edge, light earth, then darker and darker, brown to the bottom.
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec3 tint : source_color = vec3(0.62, 0.84, 0.86);
uniform float picture_m = 6.0;
uniform vec3 earth_light : source_color = vec3(0.70, 0.47, 0.30);
uniform vec3 earth_dark : source_color = vec3(0.58, 0.36, 0.23);
uniform vec3 earth_deep : source_color = vec3(0.34, 0.21, 0.15);
uniform vec3 gash_edge : source_color = vec3(0.93, 0.72, 0.48);
uniform vec3 gash_top : source_color = vec3(0.74, 0.47, 0.29);
uniform vec3 gash_deep : source_color = vec3(0.17, 0.10, 0.08);
uniform vec3 rock_light : source_color = vec3(0.66, 0.60, 0.51);
uniform vec3 rock_dark : source_color = vec3(0.55, 0.49, 0.42);
uniform vec3 sand : source_color = vec3(0.90, 0.82, 0.66);
uniform float layer_m = 0.44;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 way = normalize(facing);
	vec3 colour;
	if (UV.y < 0.5) {
		colour = texture(picture, place.xz / picture_m).rgb * tint;
	} else if (UV.y < 1.5) {
		float along = place.x + place.z;
		float height = place.y + 0.07 * sin(along * 1.9) + 0.04 * sin(along * 4.3 + 1.0);
		float soft = fwidth(height) * PI / layer_m + 0.02;
		colour = mix(earth_dark, earth_light, smoothstep(-soft, soft, sin(height * PI / layer_m)));
		colour = mix(colour, earth_deep, smoothstep(0.0, 3.2, UV.x));
	} else if (UV.y < 2.5) {
		colour = sand;
	} else if (UV.y < 3.5) {
		float along = place.x + place.z;
		float down = UV.x + 0.10 * sin(along * 1.9) + 0.06 * sin(along * 4.3 + 1.0);
		colour = mix(gash_top, gash_deep, smoothstep(0.2, 1.9, down));
		colour = mix(gash_edge, colour, smoothstep(0.26, 0.34, down));
		// The same light on every side: the wall in the shade was black.
		way = normalize(mix(way, vec3(0.0, 1.0, 0.0), 0.8));
	} else {
		colour = mix(rock_dark, rock_light, smoothstep(-0.1, 0.1, sin(place.y * 9.0 + 0.6 * sin((place.x + place.z) * 1.3))));
		way = normalize(mix(way, vec3(0.0, 1.0, 0.0), 0.45));  // was blue slate in the shade
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(way, 0.0)).xyz);
	ALBEDO = colour;
	ROUGHNESS = 1.0;
}
