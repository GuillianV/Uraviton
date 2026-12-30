// The sun of the game without its shadow map: the shadow of the ball and of the finish are worked out here, point by point.
// Everything is in metres in the world. ile_vivante.gd gives the values, once for each picture for what moves.
#include "res://art/ile_vivante/vent.gdshaderinc"

uniform vec3 sun_way;  // towards the sun
uniform vec3 sun;
uniform vec3 sky;
uniform vec4 ball;  // its middle and its radius; 0: no shadow
uniform vec4 mast;  // its foot, and 1 if there is one
uniform vec2 mast_turn = vec2(1.0, 0.0);  // cosine and sine of its heading
uniform float flag_m = 6.3;  // height of the flag
const float SOFT_M = 0.03;  // half of the soft edge

// How far a point is outside the shadow of an upright post, seen along the sun. aside: from its axis. high: where the ray crosses it.
float get_post(float aside, float high, float steep, float radius, float from_m, float to_m) {
	float lean = sqrt(max(radius * radius - aside * aside, 0.0)) * steep;  // a wide post shades higher and lower than its ends
	return max(aside - radius, 0.57 * max(from_m - lean - high, high - to_m - lean));
}

// The sizes are those of docs/artiste/modeles/arrivee.py, the wave is that of toile.gdshader.
float get_mast(vec3 point) {
	vec3 from = point - mast.xyz;
	if (mast.w < 0.5 || dot(from.xz, from.xz) > 110.0) {
		return 1.0;
	}
	mat2 turn = mat2(vec2(mast_turn.x, mast_turn.y), vec2(-mast_turn.y, mast_turn.x));
	from.xz = turn * from.xz;
	vec2 way = turn * sun_way.xz;
	float flat_ = length(way);
	way /= flat_;
	float steep = sun_way.y / flat_;
	float before = -dot(from.xz, way);  // metres on the ground up to the pole
	float aside = from.x * way.y - from.z * way.x;
	float high = from.y + before * steep;
#ifdef ON_MAST  // the pole itself: only what is higher shades it, and 9 cm less than it should, as the shadow map did
	float out_m = from.y < 7.49 ? get_post(abs(aside), high, steep, 0.36, 7.58, 7.71) : 1.0;
	out_m = min(out_m, from.y < flag_m - 0.98 ? get_post(abs(aside), high, steep, 0.33, flag_m - 0.86, flag_m - 0.78) : 1.0);
	out_m = min(out_m, from.y < flag_m + 0.78 ? get_post(abs(aside), high, steep, 0.33, flag_m + 0.90, flag_m + 0.98) : 1.0);
#else
	float out_m = get_post(abs(aside), high, steep, 0.25, 0.0, 7.6);
	out_m = min(out_m, get_post(abs(aside), high, steep, 0.36, 7.5, 7.7));
	out_m = min(out_m, get_post(abs(aside), high, steep, 0.33, flag_m - 0.94, flag_m - 0.82));
	out_m = min(out_m, get_post(abs(aside), high, steep, 0.33, flag_m + 0.82, flag_m + 0.94));
	out_m = min(out_m, length(vec2(aside, (high - 8.05) * flat_)) - 0.45);
#endif
	if (before < -3.2) {
		return smoothstep(-SOFT_M, SOFT_M, out_m);
	}
	vec3 last = vec3(0.0);  // aside, high, half the height of the cloth
	for (int i = 0; i <= 12; i++) {
		float x = float(i) * 0.25;
		float z = sin(x * 2.4 - TIME * 5.0) * 0.32 * clamp((x - 0.35) / 2.65, 0.0, 1.0);
		vec3 now = vec3(x * way.y - z * way.x, flag_m - (x * way.x + z * way.y) * steep, 1.05 - 0.301 * x);
		if (i > 0) {
			float share = clamp((aside - last.x) / (abs(now.x - last.x) > 1e-4 ? now.x - last.x : 1e-4), 0.0, 1.0);
			vec3 here = mix(last, now, share);
			float out_of_cloth = max(abs(aside - here.x) - 0.045 * abs(way.x) - SOFT_M, (abs(high - here.y) - here.z) * flat_);
#ifdef ON_MAST
			out_of_cloth = (flag_m - here.y) / steep + before > 0.0 ? out_of_cloth : 1.0;  // the cloth is towards the sun, or not
#endif
			out_m = min(out_m, out_of_cloth);
		}
		last = now;
	}
	return smoothstep(-SOFT_M, SOFT_M, out_m);
}

// 1 in the sun, 0 in the shade. away: metres from the camera.
float get_sun(vec3 point, float away) {
	vec3 from = point - ball.xyz;
	float along = dot(from, sun_way);
	float lit = along < 0.0 && ball.w > 0.0 ? smoothstep(-SOFT_M, SOFT_M, length(from - along * sun_way) - ball.w) : 1.0;
	return min(lit, mix(get_mast(point), 1.0, smoothstep(32.0, 40.0, away)));
}

// The game adds a sun with shadows on the screen, brighter than a sum of lights. The same sum here.
vec3 add_sun(vec3 calm, vec3 sunny) {
	return min(to_screen(calm) + to_screen(sunny), 1.0);
}
