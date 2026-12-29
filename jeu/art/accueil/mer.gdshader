// The sea of the home island: wide white foam, two pale bands, then blue, lighter far away, with short pale strokes. Slow.
// The distance to the shore is that to two ellipses, the island and the islet, worked out here: nothing to redraw when the island grows.
shader_type spatial;
render_mode specular_disabled;

/// Middle x and z, then half width and half length, in metres.
uniform vec4 land = vec4(0.0, -1.7, 5.0, 6.6);
uniform vec4 islet = vec4(-1.4, -12.4, 2.2, 1.8);
uniform vec3 foam : source_color = vec3(0.88, 0.84, 0.80);
uniform vec3 near_band : source_color = vec3(0.38, 0.67, 0.73);
uniform vec3 far_band : source_color = vec3(0.24, 0.56, 0.71);
uniform vec3 deep : source_color = vec3(0.15, 0.39, 0.62);
uniform vec3 far_sea : source_color = vec3(0.28, 0.53, 0.71);
uniform vec3 stroke : source_color = vec3(0.29, 0.58, 0.74);

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float shore_m(vec2 at, vec4 ellipse) {
	vec2 near = (at - ellipse.xy) / ellipse.zw;
	float share = length(near);
	return share * (share - 1.0) / max(length(near / ellipse.zw), 0.001);
}

/// One flat lens in some of the cells, drifting slowly.
float get_stroke(vec2 at, vec2 cell) {
	at.x += TIME * 0.06;
	float row = floor(at.y / cell.y);
	at.x += cell.x * fract(row * 0.37);
	vec2 cell_id = vec2(floor(at.x / cell.x), row);
	float dice = fract(sin(dot(cell_id, vec2(12.99, 78.23))) * 437.58);
	vec2 near = at - (cell_id + 0.5) * cell - vec2((fract(dice * 7.0) - 0.5) * cell.x * 0.4, (fract(dice * 13.0) - 0.5) * cell.y * 0.5);
	float half_m = mix(0.12, 0.27, fract(dice * 29.0)) * cell.x;
	float inside = 0.075 * cell.y * (1.0 - near.x * near.x / (half_m * half_m)) - abs(near.y);
	float soft = fwidth(at.y) * 0.7 + 0.004;
	return step(dice, 0.45) * smoothstep(-soft, soft, inside) * smoothstep(0.6, 0.15, soft);
}

void fragment() {
	float a = shore_m(place, land);
	float b = shore_m(place, islet);
	float melt = clamp(0.5 + 0.5 * (b - a) / 1.4, 0.0, 1.0);
	float metres = mix(b, a, melt) - 1.4 * melt * (1.0 - melt);
	float wave = 0.16 * sin(place.x * 0.9 + 1.3 * sin(place.y * 0.5)) + 0.16 * sin(place.y * 0.8 + 2.0) + 0.09 * sin(place.x * 2.3 + place.y * 1.7);
	float tide = 0.05 * sin(TIME * 0.9);
	vec3 water = mix(deep, far_sea, smoothstep(8.0, 48.0, -place.y));
	water = mix(water, stroke, max(get_stroke(place, vec2(3.4, 1.5)), get_stroke(place + 40.0, vec2(6.1, 2.3))));
	float edge = max(fwidth(metres), 0.01);
	vec3 colour = mix(far_band, water, smoothstep(-edge, edge, metres - 3.05 - 1.7 * wave));
	colour = mix(near_band, colour, smoothstep(-edge, edge, metres - 2.25 - 1.2 * wave - tide));
	colour = mix(foam, colour, smoothstep(-edge, edge, metres - 1.65 - 0.9 * wave - tide));
	ALBEDO = colour;
	ROUGHNESS = 1.0;
}
