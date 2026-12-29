// A pebble from the river: grey stone in two tones, crossed by one white vein that goes all around it.
shader_type spatial;
render_mode specular_schlick_ggx;

#include "res://art/boules/boule.gdshaderinc"

uniform vec3 stone : source_color = vec3(0.47, 0.53, 0.57);
uniform vec3 stone_dark : source_color = vec3(0.27, 0.32, 0.37);
uniform vec3 vein : source_color = vec3(0.97, 0.95, 0.90);

void fragment() {
	vec3 p = normalize(at);
	vec3 colour = mix(stone, stone_dark, over(noise(p * 2.6 + 5.0) - 0.56));
	float bend = noise(p * 2.0) - 0.5;
	float across = dot(p, vec3(0.48, 0.80, 0.36)) - 0.22 + 0.35 * bend;
	colour = mix(vein, colour, over(abs(across) - 0.10 - 0.08 * bend));
	ALBEDO = add_rim(colour, dot(NORMAL, VIEW));
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
}
