// What all the drawn balls share: the place on the ball, soft edges, a noise made of numbers, the darker rim.
varying vec3 at;

void vertex() {
	at = VERTEX;
}

float hash(vec3 cell) {
	cell = fract(cell * 0.3183099 + 0.1);
	cell *= 17.0;
	return fract(cell.x * cell.y * cell.z * (cell.x + cell.y + cell.z));
}

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(cell), hash(cell + vec3(1, 0, 0)), f.x), mix(hash(cell + vec3(0, 1, 0)), hash(cell + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(cell + vec3(0, 0, 1)), hash(cell + vec3(1, 0, 1)), f.x), mix(hash(cell + vec3(0, 1, 1)), hash(cell + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

// 0 below zero, 1 above, one pixel soft.
float over(float value) {
	float soft = fwidth(value) + 0.005;
	return smoothstep(-soft, soft, value);
}

// A darker rim cuts the ball out of a pale floor.
vec3 add_rim(vec3 colour, float facing) {
	float rim = 1.0 - clamp(facing, 0.0, 1.0);
	return colour * (1.0 - 0.55 * rim * rim * rim);
}
