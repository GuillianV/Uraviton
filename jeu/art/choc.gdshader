// A hit: a cream burst that opens behind the ball and empties from its middle. A dark edge keeps it readable on white quartz.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float progress = 1.0;  // 0 to 1; at 1 nothing is left
uniform float force = 0.0;
uniform float turn = 0.0;
uniform vec3 paper : source_color = vec3(0.97, 0.93, 0.84);
uniform vec3 ink : source_color = vec3(0.05, 0.12, 0.22);

const float SPIKES = 11.0;
const float EDGE = 0.05;
const float NEARER_M = 0.35;  // in front of the wall, still behind the ball

void vertex() {
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 nearer = PROJECTION_MATRIX * (seen + vec4(0.0, 0.0, NEARER_M, 0.0));
	POSITION = PROJECTION_MATRIX * seen;
	POSITION.z = nearer.z / nearer.w * POSITION.w;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float opened = 1.0 - pow(1.0 - progress, 3.0);

	float angle = (atan(p.y, p.x) / TAU + 0.5) * SPIKES;
	float spike = 1.0 - abs(fract(angle) - 0.5) * 2.0;
	float longer = 0.55 + 0.45 * fract(sin((floor(angle) + floor(turn * 50.0)) * 12.99) * 437.5);
	float reach = mix(0.45, 1.0, opened) * (0.55 + mix(0.08, 0.4, force) * spike * longer);
	float hole = mix(0.1, 0.92, progress * progress * (3.0 - 2.0 * progress));

	float shape = max(far - reach, hole - far);
	float soft = fwidth(far) + 0.004;
	ALBEDO = mix(ink, paper, smoothstep(-soft, soft, -shape - EDGE * (1.0 - progress)));
	ALPHA = smoothstep(-soft, soft, -shape) * (1.0 - smoothstep(0.45, 0.85, progress));
}
