// Pieces of paper thrown up all around the foot of the pole, all moved here from one number: progress, 0 to 1.
// At rest they have no size, but they are drawn: the shader is ready before the first arrival, which would freeze the game.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform float progress = 1.0;
uniform float duration_s = 1.6;
const float GRAVITY = 14.0;

float random(int which, float salt) {
	return fract(sin(float(which) * 12.9898 + salt * 78.233) * 43758.5453);
}

void vertex() {
	float late_s = random(INSTANCE_ID, 1.0) * 0.12;
	float age_s = max(progress * duration_s - late_s, 0.0);
	float way = random(INSTANCE_ID, 2.0) * TAU;
	vec2 out_way = vec2(cos(way), sin(way));
	float speed = mix(1.0, 4.2, random(INSTANCE_ID, 4.0));
	vec3 throw = vec3(out_way.x * speed, mix(6.0, 11.5, random(INSTANCE_ID, 3.0)), out_way.y * speed);
	vec3 place = vec3(out_way.x * 0.4, 0.6, out_way.y * 0.4) + throw * age_s;
	place.y -= 0.5 * GRAVITY * age_s * age_s;
	float turn = age_s * mix(4.0, 11.0, random(INSTANCE_ID, 5.0)) + random(INSTANCE_ID, 6.0) * TAU;
	float lean = age_s * mix(3.0, 9.0, random(INSTANCE_ID, 7.0));
	float size = smoothstep(0.0, 0.05, age_s) * (1.0 - smoothstep(0.7, 0.95, progress));
	vec2 flat_place = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * size;
	VERTEX = place + vec3(flat_place.x, flat_place.y * cos(lean), flat_place.y * sin(lean));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.3, 0.0)).xyz);  // the same light on every piece, whatever its side
}
