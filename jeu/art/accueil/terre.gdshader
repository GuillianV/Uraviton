// The ground of the home island, in one piece: brighter than the island of the level, as on the drawing of the menu.
// UV.x: metres under the lip. UV.y: 0 lawn, 1 earth, 2 sand, 3 and 4 the two greens of the way, 5 the ring, 6 and 7 slabs of the bridge, 8 white stones, 9 turned soil.
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D picture : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform float picture_m = 4.5;
uniform vec3 lawn : source_color = vec3(0.33, 0.63, 0.20);
uniform vec3 lawn_light : source_color = vec3(0.42, 0.70, 0.25);
uniform vec3 way_light : source_color = vec3(0.54, 0.77, 0.33);
uniform vec3 way_dark : source_color = vec3(0.38, 0.67, 0.22);
uniform vec3 earth_light : source_color = vec3(0.66, 0.40, 0.26);
uniform vec3 earth_dark : source_color = vec3(0.50, 0.28, 0.17);
uniform vec3 sand : source_color = vec3(0.92, 0.82, 0.67);
uniform vec3 sand_dark : source_color = vec3(0.89, 0.77, 0.59);
uniform vec3 ring : source_color = vec3(0.80, 0.58, 0.39);
uniform vec3 slab_light : source_color = vec3(0.75, 0.67, 0.58);
uniform vec3 slab_dark : source_color = vec3(0.65, 0.58, 0.49);
uniform vec3 stone : source_color = vec3(0.90, 0.81, 0.75);
uniform vec3 soil : source_color = vec3(0.40, 0.22, 0.14);
uniform float layer_m = 0.36;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

/// Where the spots of the picture are, darker or lighter than its plain green: 0 or 1, with a soft edge.
/// Read in a small copy of the picture: its blades of grass are too thin to stay.
float get_spot(vec2 at) {
	return smoothstep(0.012, 0.02, abs(textureLod(picture, at, 3.0).g - 0.643));
}

/// Twice the picture, the second one turned: spots of several sizes, no pattern seen.
float spot(vec2 at) {
	return max(get_spot(at / picture_m), get_spot(vec2(at.y, -at.x) / picture_m * 1.6 + 0.3));
}

void fragment() {
	int kind = int(UV.y + 0.5);
	vec3 colour = stone;
	if (kind == 0) {
		colour = mix(lawn, lawn_light, spot(place.xz));
	} else if (kind == 1) {
		float along = place.x - place.z;
		float height = UV.x + 0.05 * sin(along * 1.7) + 0.03 * sin(along * 3.9 + 1.0);
		float soft = fwidth(height) * PI / layer_m + 0.02;
		colour = mix(earth_dark, earth_light, smoothstep(-soft, soft, sin(height * PI / layer_m + 0.4)));
	} else if (kind == 2) {
		colour = mix(sand, sand_dark, spot(place.zx * 0.8 + 1.7));
	} else if (kind == 3) {
		colour = way_light;
	} else if (kind == 4) {
		colour = way_dark;
	} else if (kind == 5) {
		colour = ring;
	} else if (kind == 6) {
		colour = slab_light;
	} else if (kind == 7) {
		colour = slab_dark;
	} else if (kind == 9) {
		colour = soil;
	}
	ALBEDO = colour;
	ROUGHNESS = 1.0;
}
