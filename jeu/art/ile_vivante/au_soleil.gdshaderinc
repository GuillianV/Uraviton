// Added to what keeps a light of its own (ball, pole, flag, paper): the sun without its shadow map gives the same picture as with it.
// The usual light of Godot, written out, because its sum changes when the sun has no shadow.
#include "res://art/ile_vivante/lumiere.gdshaderinc"

uniform bool is_standard = false;  // a material of Godot spreads the sun in another way than a shader

varying float mirror;
varying vec3 glow;
varying float sunny;

float get_grazing(float cosine) {
	float rest = 1.0 - cosine;
	return rest * rest * rest * rest * rest;
}

void light() {
	vec3 middle = normalize(VIEW + LIGHT);
	float to_sun = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float to_eye = max(dot(NORMAL, VIEW), 1e-4);
	float to_middle = clamp(dot(NORMAL, middle), 0.0, 1.0);
	float open = clamp(dot(LIGHT, middle), 0.0, 1.0);
	float bend = is_standard ? 2.0 * open * open * ROUGHNESS - 0.5 : 0.0;
	float matt = (1.0 + bend * get_grazing(to_eye)) * (1.0 + bend * get_grazing(to_sun)) * to_sun / PI;
	float rough = ROUGHNESS * ROUGHNESS;
	float a = to_middle * rough;
	float k = rough / (1.0 - to_middle * to_middle + a * a);
	float seen = 0.5 / mix(2.0 * to_sun * to_eye, to_sun + to_eye, rough);
	float shine = to_sun * k * k / PI * seen * mix(mirror, clamp(50.0 * mirror, 0.0, 1.0), get_grazing(open));
	vec3 calm = ALBEDO * sky + glow;
	vec3 both = add_sun(SPECULAR_LIGHT + calm, (ALBEDO * matt + shine) * LIGHT_COLOR * sunny);
	SPECULAR_LIGHT = pow((both + 0.055) / 1.055, vec3(2.4)) - calm;  // exactly what to_screen undoes: to_light is not, in the dark
}
