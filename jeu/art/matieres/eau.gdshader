// The lake and the sea: flat turquoise, a pale line along the shore, a few slow strokes near the eye. Nobody falls there.
// UV.x: metres from the shore.
shader_type spatial;
render_mode specular_disabled;

uniform vec3 deep : source_color = vec3(0.17, 0.58, 0.68);
uniform vec3 shallow : source_color = vec3(0.36, 0.74, 0.77);
uniform vec3 open_sea : source_color = vec3(0.17, 0.58, 0.68);  // far from the shore
uniform vec3 pale : source_color = vec3(0.60, 0.86, 0.85);

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float wave = 0.14 * sin(place.x * 1.1 + TIME * 0.8) + 0.10 * sin(place.y * 1.7 - TIME * 0.6);
	float shore = UV.x + wave;
	vec3 colour = mix(shallow, deep, smoothstep(0.75, 0.95, shore));
	colour = mix(pale, colour, smoothstep(0.22, 0.32, shore));
	colour = mix(colour, open_sea, smoothstep(3.0, 14.0, UV.x));
	// Short strokes: a thin line of a slow wave, cut by a wider one.
	float line = abs(sin(place.y * 1.5 + 0.7 * sin(place.x * 0.8 + TIME * 0.3)));
	float cut = sin(place.x * 0.9 + floor(place.y * 1.5 / PI) * 2.3 + TIME * 0.25);
	float stroke = smoothstep(0.10, 0.04, line) * smoothstep(0.55, 0.70, cut) * smoothstep(1.2, 1.6, UV.x) * smoothstep(90.0, 40.0, length(VERTEX));
	ALBEDO = mix(colour, pale, stroke * 0.7);
	ROUGHNESS = 1.0;
}
