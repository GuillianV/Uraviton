// The sky of a toy: a clear blue, flat round clouds sitting on the horizon, and below, the deep blue void. Still: drawn from the direction only.
shader_type sky;

uniform vec3 high : source_color = vec3(0.16, 0.50, 0.90);
uniform vec3 low : source_color = vec3(0.56, 0.84, 0.97);
uniform vec3 cloud : source_color = vec3(1.0, 0.98, 0.93);
uniform vec3 cloud_far : source_color = vec3(0.78, 0.92, 0.98);
uniform vec3 void_far : source_color = vec3(0.10, 0.38, 0.62);
uniform vec3 void_near : source_color = vec3(0.03, 0.12, 0.30);

float pick(float cell) {
	return fract(sin(cell * 91.7 + 4.1) * 4375.85);
}

/// How far inside a row of round puffs, in radians. Under 0: outside. count puffs go around the horizon.
float puff(vec2 at, float count, float size, float shift) {
	float width = TAU / count;
	float inside = -1.0;
	float cell = floor(at.x / width);
	for (float k = -1.0; k <= 1.0; k += 1.0) {
		float mine = mod(cell + k, count) + shift;
		// Puffs come in heaps: a slow wave makes them tall, then nothing.
		float heap = 0.5 + 0.5 * sin(mine * TAU * 7.0 / count + shift);
		float radius = width * size * (0.35 + 0.35 * pick(mine) + 0.8 * heap);
		vec2 middle = vec2((cell + k + 0.3 + 0.4 * pick(mine + 50.0)) * width, -width * 0.35);
		inside = max(inside, radius - length(at - middle));
	}
	return inside;
}

void sky() {
	float up = asin(clamp(EYEDIR.y, -1.0, 1.0));
	vec3 above = mix(low, high, smoothstep(0.0, 0.6, up));
	if (up > -0.01 && up < 0.3) {
		vec2 at = vec2(atan(EYEDIR.x, EYEDIR.z) + PI, up);
		above = mix(above, cloud_far, smoothstep(0.0, 0.002, puff(at, 70.0, 1.1, 13.0)));
		above = mix(above, cloud, smoothstep(0.0, 0.002, puff(at, 56.0, 0.8, 0.0)));
	}
	vec3 below = mix(void_far, void_near, smoothstep(0.0, 0.35, -up));
	COLOR = mix(below, above, smoothstep(-0.0008, 0.0008, up));
}
