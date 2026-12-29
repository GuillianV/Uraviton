// Every still surface. The picture is laid by world position (metres), so a block of any size shows the same drawing.
// One picture read per pixel. Not for things that move: the drawing would slide on them.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform float picture_m = 4.0;
uniform float gloss : hint_range(0.0, 1.0) = 0.0;
/// Light and dark stripes, as on a mown lawn: they show speed. 0 = none.
uniform float stripe_m = 0.0;
uniform float stripe_strength : hint_range(0.0, 1.0) = 0.1;
/// Thin dark lines of a grid, as between tiles. 0 = none.
uniform float joint_m = 0.0;
uniform float joint_strength : hint_range(0.0, 1.0) = 0.3;
/// The steep sides, and what looks down, are earth in wavy layers of two colours, instead of the picture.
uniform bool has_earth = false;
uniform vec3 earth_light : source_color = vec3(0.70, 0.47, 0.30);
uniform vec3 earth_dark : source_color = vec3(0.58, 0.36, 0.23);
uniform float layer_m = 0.44;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 side = abs(facing);
	bool is_top = side.y > 0.6 * max(side.x, side.z);
	vec2 at = is_top ? place.xz : (side.x > side.z ? place.zy : place.xy);
	vec2 step_m = fwidth(at) + 1e-4;
	vec3 colour = texture(picture, at / picture_m).rgb * tint;
	if (stripe_m > 0.0) {
		float wave = sin(at.y * PI / stripe_m);
		float soft = step_m.y * PI / stripe_m + 0.05;
		colour *= 1.0 + stripe_strength * smoothstep(-soft, soft, wave) - stripe_strength * 0.5;
	}
	if (joint_m > 0.0) {
		vec2 gap = abs(fract(at / joint_m + 0.5) - 0.5) * joint_m;
		vec2 line = 1.0 - smoothstep(vec2(0.02), vec2(0.02) + step_m, gap);
		// Fades far away, where a line is thinner than a pixel.
		colour *= 1.0 - joint_strength * max(line.x, line.y) * clamp(0.06 / max(step_m.x, step_m.y), 0.0, 1.0);
	}
	if (has_earth && facing.y < 0.6 * max(side.x, side.z)) {
		float along = place.x + place.z;
		float height = place.y + 0.07 * sin(along * 1.9) + 0.04 * sin(along * 4.3 + 1.0);
		float layer = sin(height * PI / layer_m);
		float soft = fwidth(height) * PI / layer_m + 0.02;
		colour = mix(earth_dark, earth_light, smoothstep(-soft, soft, layer));
	}
	ALBEDO = colour;
	ROUGHNESS = mix(1.0, 0.25, gloss);
	SPECULAR = 0.5 * gloss;
}
