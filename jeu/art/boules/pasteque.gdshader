// A watermelon: dark wavy stripes from end to end, and the pale patch where it lay on the ground, on one side only: it shows each turn.
shader_type spatial;
render_mode specular_schlick_ggx;

#include "res://art/boules/boule.gdshaderinc"

uniform vec3 pale : source_color = vec3(0.50, 0.80, 0.30);
uniform vec3 dark : source_color = vec3(0.07, 0.36, 0.17);
uniform vec3 patch_colour : source_color = vec3(0.97, 0.90, 0.62);

void fragment() {
	vec3 p = normalize(at);
	float angle = atan(p.z, p.x) + 0.10 * sin(p.y * 11.0);
	vec3 colour = mix(pale, dark, over(sin(angle * 7.0) + 0.1));
	float patch_edge = p.x - 0.80 + 0.10 * noise(p * 4.0);
	colour = mix(colour, patch_colour, over(patch_edge));
	ALBEDO = add_rim(colour, dot(NORMAL, VIEW));
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
}
