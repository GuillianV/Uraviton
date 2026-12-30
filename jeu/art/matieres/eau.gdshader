// The lake and the sea: flat turquoise, a pale line along the shore, a few slow strokes near the eye; out at sea, larger ones and wide paler
// patches, or a wide screen shows nothing but one blue on its sides (M084). Nobody falls there.
// UV.x: metres from the shore. The sea reads them in a picture instead, one pixel for each metre.
shader_type spatial;
render_mode specular_disabled;

uniform vec3 deep : source_color = vec3(0.17, 0.58, 0.68);
uniform vec3 shallow : source_color = vec3(0.36, 0.74, 0.77);
uniform vec3 open_sea : source_color = vec3(0.17, 0.58, 0.68);  // far from the shore
uniform vec3 pale : source_color = vec3(0.60, 0.86, 0.85);
uniform sampler2D shore_map : filter_linear, repeat_disable;
uniform vec4 shore_zone = vec4(0.0);  // x, z, width, length in metres; no width: no picture

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// One flat lens in some of the cells, drifting slowly, as around the home island (accueil/mer.gdshader).
// Each kind fades before it gets thinner than a pixel: no twinkling far away.
float get_stroke(vec2 at, vec2 cell, float blur) {
	at.x += TIME * 0.06;
	float row = floor(at.y / cell.y);
	at.x += cell.x * fract(row * 0.37);
	vec2 cell_id = vec2(floor(at.x / cell.x), row);
	float dice = fract(sin(dot(cell_id, vec2(12.99, 78.23))) * 437.58);
	vec2 near = at - (cell_id + 0.5) * cell - vec2((fract(dice * 7.0) - 0.5) * cell.x * 0.4, (fract(dice * 13.0) - 0.5) * cell.y * 0.5);
	float half_m = mix(0.12, 0.27, fract(dice * 29.0)) * cell.x;
	float inside = 0.075 * cell.y * (1.0 - near.x * near.x / (half_m * half_m)) - abs(near.y);
	float soft = blur * 0.7 + 0.004;
	return step(dice, 0.45) * smoothstep(-soft, soft, inside) * smoothstep(0.24 * cell.y, 0.08 * cell.y, soft);
}

float get_strokes(vec2 at, float blur, float metres) {
	float near = get_stroke(at, vec2(3.4, 1.5), blur) * smoothstep(1.2, 1.6, metres);
	return max(near, max(get_stroke(at + 40.0, vec2(11.0, 4.5), blur), get_stroke(at + 90.0, vec2(34.0, 15.0), blur)) * smoothstep(9.0, 16.0, metres));
}

void fragment() {
	float wave = 0.14 * sin(place.x * 1.1 + TIME * 0.8) + 0.10 * sin(place.y * 1.7 - TIME * 0.6);
	float metres = shore_zone.z > 0.0 ? texture(shore_map, (place - shore_zone.xy) / shore_zone.zw).r : UV.x;
	float shore = metres + wave;
	vec3 colour = mix(shallow, deep, smoothstep(0.75, 0.95, shore));
	colour = mix(pale, colour, smoothstep(0.22, 0.32, shore));
	colour = mix(colour, open_sea, smoothstep(3.0, 14.0, metres));
	float out_there = smoothstep(9.0, 16.0, metres);
	// Wide patches with a drawn edge, as on a painted map.
	vec2 bent = place + 9.0 * vec2(sin(place.y * 0.043 + 1.0), sin(place.x * 0.051 + TIME * 0.05));
	float hill = sin(bent.x * 0.061 + 0.6 * sin(bent.y * 0.023)) * sin(bent.y * 0.047 + 2.0) + 0.35 * sin(bent.x * 0.13 - bent.y * 0.09);
	float edge = max(fwidth(hill), 0.03);
	float patch_ = smoothstep(0.32 - edge, 0.32 + edge, hill) * smoothstep(1.2, 0.4, fwidth(hill));
	colour = mix(colour, deep, patch_ * out_there * 0.55);
	// Two sets, one along x, one along z: only the one that lies flat before the eye is drawn. Seen by the end, a stroke is a white speck.
	vec2 look = abs(normalize(place - CAMERA_POSITION_WORLD.xz));
	vec2 blur = fwidth(place);
	float stroke = max(get_strokes(place, blur.y, metres) * smoothstep(0.60, 0.80, look.y), get_strokes(place.yx, blur.x, metres) * smoothstep(0.60, 0.80, look.x));
	ALBEDO = mix(colour, pale, stroke * 0.7);
	ROUGHNESS = 1.0;
}
