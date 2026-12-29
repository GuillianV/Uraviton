// The ground of the island: dark lawn on top, wavy layers of earth on the steep sides, and lower the void.
// UV.x: metres under the lip of the ravine. The earth fades into the very colour the sky has in that direction, so a ravine is as dark as the open sky.
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
uniform vec3 tint : source_color = vec3(0.62, 0.84, 0.86);
uniform float picture_m = 6.0;
uniform vec3 earth_light : source_color = vec3(0.70, 0.47, 0.30);
uniform vec3 earth_dark : source_color = vec3(0.58, 0.36, 0.23);
uniform float layer_m = 0.44;
uniform float void_from_m = 0.7;
uniform float void_to_m = 3.4;
// The same two colours as in ciel.gdshader.
uniform vec3 void_far : source_color = vec3(0.10, 0.38, 0.62);
uniform vec3 void_near : source_color = vec3(0.03, 0.12, 0.30);

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 colour;
	if (facing.y > 0.6 * max(abs(facing.x), abs(facing.z))) {
		colour = texture(picture, place.xz / picture_m).rgb * tint;
	} else {
		float along = place.x + place.z;
		float height = place.y + 0.07 * sin(along * 1.9) + 0.04 * sin(along * 4.3 + 1.0);
		float soft = fwidth(height) * PI / layer_m + 0.02;
		colour = mix(earth_dark, earth_light, smoothstep(-soft, soft, sin(height * PI / layer_m)));
	}
	float lost = smoothstep(void_from_m, void_to_m, UV.x);
	vec3 way = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	float down = -asin(clamp(way.y, -1.0, 1.0));
	ALBEDO = colour * (1.0 - lost);
	EMISSION = mix(void_far, void_near, smoothstep(0.0, 0.35, down)) * lost;
	ROUGHNESS = 1.0;
}
