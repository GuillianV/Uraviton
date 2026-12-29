// The things of the island, in the same light as the game but without a pass for the sun. Leaves and flowers move a little, wood and stone do not.
shader_type spatial;
render_mode unshaded, world_vertex_coords;

#include "vent.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform sampler2D feet : filter_linear, repeat_disable;
uniform vec4 zone;
uniform vec3 sun_way;
uniform vec3 sun;
uniform vec3 sky;
uniform vec3 back;
uniform vec3 warmth;
uniform bool is_low = false;  // stands in the shade of the others
uniform float sway_m = 0.0;  // how far the top goes in a gust
uniform float from_m = 0.0;  // what is lower does not move: the trunk
uniform float top_m = 1.0;

varying vec3 sun_here;
varying vec3 calm_here;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 baked = vec3(1.0, 1.0, 0.3);
	vec2 spot = (root.xz - zone.xy) / zone.zw;
	if (is_low && spot == clamp(spot, 0.0, 1.0)) {
		baked = textureLod(feet, spot, 0.0).rgb;
		baked *= baked;
		baked.g = mix(0.4, 1.0, baked.g);
	}
	baked.r *= max(dot(normalize(NORMAL), sun_way), 0.0);
	sun_here = sun * baked.r;
	calm_here = sky * baked.g * (0.78 + 0.22 * NORMAL.y) + back * baked.b + warmth * mix(0.5, 1.0, baked.g);
	if (sway_m > 0.0) {
		float up = clamp((VERTEX.y - root.y - from_m) / (top_m - from_m), 0.0, 1.0);
		float gust = get_gust(root.xz, TIME);
		float shiver = sin(TIME * 2.7 + dot(VERTEX, vec3(1.7, 1.1, 1.3))) * 0.22 * (0.4 + gust);
		VERTEX.xz += (WIND * (gust - 0.2) + vec2(shiver, -shiver)) * sway_m * up;
		VERTEX.y += shiver * sway_m * 0.5 * up;
	}
}

void fragment() {
	vec3 colour = to_light(texture(picture, UV).rgb);
	// A sun with shadows is drawn in a second pass, added on the screen: brighter than a sum of lights. Same sum here.
	ALBEDO = min(to_screen(colour * calm_here) + to_screen(colour * sun_here), 1.0);
}
