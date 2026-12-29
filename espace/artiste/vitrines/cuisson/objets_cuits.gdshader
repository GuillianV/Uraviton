// M060, trial: the still things with their light baked in Blender (espace/artiste/cuisson/cuire.py). No light, no shadow to work out here.
// The light of each point of each thing is one pixel of "lights": red the sun, green the sky, blue what comes back from around, as square roots.
// Low plants have no pixels of their own: they take the light of the place where they stand, from the picture "feet".
shader_type spatial;
render_mode unshaded;

uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform sampler2D lights : filter_nearest, repeat_disable;
uniform sampler2D feet : filter_linear, repeat_disable;
uniform vec4 zone;  // x, z, width, length of the ground picture, in metres
uniform vec3 sun_way;  // towards the sun
uniform vec3 sun;
uniform vec3 sky;
uniform vec3 back;
uniform vec3 warmth;  // the emission of objets.tres
uniform bool is_low = false;

varying vec3 sun_here;
varying vec3 calm_here;  // all but the sun

// The two conversions of the Compatibility renderer. It hands textures and takes ALBEDO as they are on the screen.
vec3 to_screen(vec3 colour) {
	return max(1.055 * pow(colour, vec3(0.416666667)) - 0.055, vec3(0.0));
}

vec3 to_light(vec3 colour) {
	return colour * (colour * (colour * 0.305306011 + 0.682171111) + 0.012522878);
}

void vertex() {
	vec3 baked;
	if (is_low) {
		baked = textureLod(feet, (MODEL_MATRIX[3].xz - zone.xy) / zone.zw, 0.0).rgb;
		baked *= baked;
		baked.r *= max(dot(normalize(MODEL_NORMAL_MATRIX * NORMAL), sun_way), 0.0);
	} else {
		int at = int(INSTANCE_CUSTOM.y + 0.5) * 1024 + int(INSTANCE_CUSTOM.x + 0.5) + VERTEX_ID;
		baked = texelFetch(lights, ivec2(at % 1024, at / 1024), 0).rgb;
		baked *= baked;
	}
	sun_here = sun * baked.r;
	calm_here = sky * baked.g + back * baked.b + warmth * mix(0.5, 1.0, baked.g);
}

void fragment() {
	vec3 colour = to_light(texture(picture, UV).rgb);
	// A sun with shadows is drawn in a second pass, added on the screen: brighter than a sum of lights. Same sum here.
	ALBEDO = min(to_screen(colour * calm_here) + to_screen(colour * sun_here), 1.0);
}
