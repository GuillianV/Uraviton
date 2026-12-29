// A beach ball: six panels, blue, white and one yellow, so that no two sides look the same.
shader_type spatial;
render_mode specular_schlick_ggx;

#include "res://art/boules/boule.gdshaderinc"

uniform vec3 white : source_color = vec3(0.97, 0.93, 0.84);
uniform vec3 blue : source_color = vec3(0.10, 0.42, 0.74);
uniform vec3 yellow : source_color = vec3(0.95, 0.68, 0.10);

void fragment() {
	vec3 p = normalize(at);
	float is_panel = over(sin(atan(p.z, p.x) * 3.0));
	// The yellow panel is the coloured one around +Z.
	vec3 panel = mix(blue, yellow, step(0.5, p.x));
	vec3 colour = mix(white, panel, is_panel);
	colour = mix(colour, yellow, over(p.y - 0.88));
	colour = mix(colour, blue, over(-p.y - 0.88));
	ALBEDO = add_rim(colour, dot(NORMAL, VIEW));
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
}
