// The grass that is sown. No light and no shadow to work out: it reads those of its foot in the picture baked for the ground.
// All the movement is here, for each point, from its place and the time.
// COLOR.r: 0 at the foot, 1 at the tip. COLOR.g: chance of the blade. COLOR.b: 1 for a petal, 0.5 for the heart of the flower.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;

#include "vent.gdshaderinc"

uniform sampler2D baked_ground : filter_linear, repeat_disable;
uniform vec4 zone;
uniform vec3 sun;
uniform vec3 sky;
uniform vec3 back;
uniform vec3 foot;
uniform vec3 fresh;
uniform vec3 dry;
uniform float seen_m = 48.0;

varying vec3 colour;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float chance = fract(sin(dot(root.xz, vec2(12.9898, 78.233))) * 43758.5453);
	// It sinks into the lawn far away, never all at once.
	float away = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	float grown = 1.0 - smoothstep(seen_m - 14.0, seen_m, away + chance * 6.0);
	VERTEX = root + (VERTEX - root) * grown;
	float up = COLOR.r;
	float high = max(VERTEX.y - root.y, 0.0);
	float gust = get_gust(root.xz, TIME);
	float shiver = sin(TIME * (3.6 + chance * 1.8) + chance * 40.0 + COLOR.g * 5.0) * (0.05 + 0.09 * gust);
	float bend = up * high * (0.08 + 0.42 * gust);
	VERTEX.xz += WIND * bend + vec2(-WIND.y, WIND.x) * shiver * high * up;
	VERTEX.y -= bend * 0.38;

	vec2 spot = (root.xz - zone.xy) / zone.zw;
	vec3 baked = spot == clamp(spot, 0.0, 1.0) ? textureLod(baked_ground, spot, 0.0).rgb : vec3(1.0, 1.0, 0.0);
	baked *= baked;
	baked.g = mix(0.4, 1.0, baked.g);  // never black under the trees
	baked.r = mix(baked.r, 1.0, 0.2 * up);  // the tips reach out of the shade
	float patch_ = 0.5 + 0.5 * sin(root.x * 0.31 + 2.0 * sin(root.z * 0.17)) * sin(root.z * 0.27 + 1.3);
	vec3 tip = mix(to_light(fresh), to_light(dry), clamp(patch_ * 0.55 + (chance - 0.5) * 0.35, 0.0, 1.0));
	tip = mix(tip, to_light(dry), gust * 0.35);  // the pale back of the leaves shows when it bends
	vec3 body = mix(to_light(foot), tip, pow(up, 0.8) * (0.82 + 0.18 * COLOR.g));
	if (COLOR.b > 0.75) {
		body = chance < 0.45 ? vec3(0.95, 0.92, 0.86) : (chance < 0.8 ? vec3(0.52, 0.30, 0.78) : vec3(0.93, 0.68, 0.12));
	} else if (COLOR.b > 0.25) {
		body = chance < 0.8 ? vec3(0.9, 0.58, 0.06) : vec3(0.75, 0.36, 0.03);
	}
	float deep = mix(0.72, 1.0, up);  // less sky at the foot
	colour = to_screen(body * (sky * baked.g * deep + back * baked.b)) + to_screen(body * sun * baked.r * mix(0.72, 0.95, up));
}

void fragment() {
	ALBEDO = min(colour, 1.0);
}
