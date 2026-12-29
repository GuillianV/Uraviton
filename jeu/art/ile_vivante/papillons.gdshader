// A few butterflies over the lawn: one drawing for all. Each turns round its place, INSTANCE_CUSTOM: chance, height, reach.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;

varying vec3 colour;

vec3 find_place(vec3 home, vec4 own, float now) {
	float t = now * (0.35 + own.x * 0.2) + own.x * 40.0;
	return home + vec3(sin(t) + 0.4 * sin(t * 2.3), 0.0, cos(t * 0.8) + 0.4 * sin(t * 1.9)) * own.z + vec3(0.0, own.y + 0.35 * sin(t * 2.7) + 0.08 * sin(now * 9.0 + own.x * 9.0), 0.0);
}

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	vec3 at = find_place(home, INSTANCE_CUSTOM, TIME);
	vec3 way = normalize((find_place(home, INSTANCE_CUSTOM, TIME + 0.1) - at) * vec3(1.0, 0.0, 1.0) + vec3(1e-4));
	vec3 own = VERTEX - home;
	float flap = 0.35 + 0.95 * sin(TIME * 17.0 + INSTANCE_CUSTOM.x * 30.0);
	vec3 side = vec3(-way.z, 0.0, way.x);
	VERTEX = at + way * own.z + side * own.x * cos(flap) + vec3(0.0, abs(own.x) * sin(flap), 0.0);
	vec3 wing = INSTANCE_CUSTOM.x < 0.4 ? vec3(1.0, 0.97, 0.88) : (INSTANCE_CUSTOM.x < 0.7 ? vec3(1.0, 0.86, 0.3) : vec3(0.55, 0.72, 1.0));
	colour = mix(wing * 0.8, wing, COLOR.r);
}

void fragment() {
	ALBEDO = colour;
}
