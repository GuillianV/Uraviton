// The wind, the same for the grass, the trees and the lawn: one wave that crosses the island, so that it is seen passing.
const vec2 WIND = vec2(0.85, -0.53);  // from the path of the start towards the sea on the right
const float GUST_M = 17.0;  // from one gust to the next
const float GUST_MPS = 5.0;

// 0 in the calm, 1 in the middle of a gust.
float get_gust(vec2 point, float now) {
	float along = dot(point, WIND);
	float across = dot(point, vec2(-WIND.y, WIND.x));
	along += 2.6 * sin(across * 0.19 + now * 0.13) + 1.1 * sin(across * 0.47 - now * 0.21);  // its front is never straight
	float wave = 0.5 + 0.5 * sin((along - now * GUST_MPS) * TAU / GUST_M);
	return wave * wave * (0.72 + 0.28 * sin(along * 0.11 + across * 0.16 - now * 0.35));
}

// The two conversions of the Compatibility renderer. It hands textures and takes ALBEDO as they are on the screen.
vec3 to_screen(vec3 colour) {
	return max(1.055 * pow(colour, vec3(0.416666667)) - 0.055, vec3(0.0));
}

vec3 to_light(vec3 colour) {
	return colour * (colour * (colour * 0.305306011 + 0.682171111) + 0.012522878);
}

// The game adds a sun with shadows on the screen, brighter than a sum of lights. The same sum here.
vec3 add_sun(vec3 calm, vec3 sunny) {
	return min(to_screen(calm) + to_screen(sunny), 1.0);
}
