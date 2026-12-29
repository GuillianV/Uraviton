// The ball: enamel, one cream ribbon that winds like the seam of a tennis ball, bright red on one side, dark red on the other.
// Whatever the axis it rolls on, a large light shape crosses it: the turn and its direction can be seen.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 body : source_color = vec3(0.80, 0.10, 0.07);
uniform vec3 ribbon : source_color = vec3(0.97, 0.93, 0.83);
uniform vec3 body_dark : source_color = vec3(0.42, 0.04, 0.09);
uniform float ribbon_width = 0.26;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 p = normalize(at);
	float seam = p.y - 0.9 * (p.x * p.x - p.z * p.z);
	float soft = fwidth(seam) + 0.01;
	vec3 colour = mix(body_dark, body, smoothstep(-soft, soft, seam));
	colour = mix(ribbon, colour, smoothstep(ribbon_width, ribbon_width + soft, abs(seam)));
	// A darker rim cuts the ball out of a pale floor.
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = colour * (1.0 - 0.55 * rim * rim * rim);
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
