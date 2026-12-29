// An agate: a cut stone, its layers bent by a noise, and one wide cream layer off the middle.
shader_type spatial;
render_mode specular_schlick_ggx;

#include "res://art/boules/boule.gdshaderinc"

uniform vec3 orange : source_color = vec3(0.90, 0.48, 0.28);
uniform vec3 plum : source_color = vec3(0.42, 0.14, 0.24);
uniform vec3 cream : source_color = vec3(0.98, 0.90, 0.76);

void fragment() {
	vec3 p = normalize(at);
	float layer = p.y + 0.75 * (noise(p * 1.7 + 3.0) - 0.5);
	vec3 colour = mix(plum, orange, over(sin(layer * 10.0) + 0.1));
	colour = mix(cream, colour, over(abs(layer - 0.18) - 0.15));
	colour = mix(cream, colour, over(abs(layer + 0.52) - 0.03));
	ALBEDO = add_rim(colour, dot(NORMAL, VIEW));
	ROUGHNESS = 0.14;
	SPECULAR = 0.6;
}
