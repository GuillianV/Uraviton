// Smooths the edges of the finished picture: finds the steps of a slanted edge, how long each one is, and mixes the pixel with its neighbour by as much as the edge covers it.
// The idea is that of FXAA (Timothy Lottes, 2009), written again here. Colours are read as the screen shows them.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear;

const float SMALLEST_CONTRAST = 0.05; // under this, no eye sees the step
const float SMALLEST_PART = 0.125; // of the clearest neighbour
const float SMALL_THINGS = 0.35; // 0 to 1: how much a detail thinner than a pixel is softened too. It also softens the painted grass
const int FAR_STEPS = 10; // how far the end of a step is looked for, on each side

float brightness(vec2 uv) {
	return dot(textureLod(picture, uv, 0.0).rgb, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 pixel = SCREEN_PIXEL_SIZE;
	vec2 uv = SCREEN_UV;
	vec3 color = textureLod(picture, uv, 0.0).rgb;
	float middle = dot(color, vec3(0.299, 0.587, 0.114));
	float up = brightness(uv + vec2(0.0, -pixel.y));
	float down = brightness(uv + vec2(0.0, pixel.y));
	float left = brightness(uv + vec2(-pixel.x, 0.0));
	float right = brightness(uv + vec2(pixel.x, 0.0));
	float highest = max(middle, max(max(up, down), max(left, right)));
	float contrast = highest - min(middle, min(min(up, down), min(left, right)));
	if (contrast > max(SMALLEST_CONTRAST, highest * SMALLEST_PART)) {
		float up_left = brightness(uv - pixel);
		float down_right = brightness(uv + pixel);
		float up_right = brightness(uv + vec2(pixel.x, -pixel.y));
		float down_left = brightness(uv + vec2(-pixel.x, pixel.y));
		float lying = abs(up_left + down_left - 2.0 * left) + 2.0 * abs(up + down - 2.0 * middle) + abs(up_right + down_right - 2.0 * right);
		float standing = abs(up_left + up_right - 2.0 * up) + 2.0 * abs(left + right - 2.0 * middle) + abs(down_left + down_right - 2.0 * down);
		bool is_lying = lying >= standing;

		// The side of the pixel where the edge is.
		float before = is_lying ? up : left;
		float after = is_lying ? down : right;
		bool is_before = abs(before - middle) >= abs(after - middle);
		vec2 across = is_lying ? vec2(0.0, pixel.y) : vec2(pixel.x, 0.0);
		vec2 along = is_lying ? vec2(pixel.x, 0.0) : vec2(0.0, pixel.y);
		if (is_before) {
			across = -across;
		}
		float beside = is_before ? before : after;
		float edge = 0.5 * (middle + beside); // read between the two rows, by the filter of the texture
		float enough = 0.25 * abs(beside - middle);

		// Along the edge, on both sides, until its light changes: the step ends there.
		vec2 line = uv + 0.5 * across;
		float far_a = 0.0;
		float far_b = 0.0;
		float end_a = 0.0;
		float end_b = 0.0;
		bool is_done_a = false;
		bool is_done_b = false;
		for (int i = 0; i < FAR_STEPS; i++) {
			float stride = i < 4 ? 1.0 : (i < 8 ? 2.0 : 4.0);
			if (!is_done_a) {
				far_a += stride;
				end_a = brightness(line - along * far_a) - edge;
				is_done_a = abs(end_a) >= enough;
			}
			if (!is_done_b) {
				far_b += stride;
				end_b = brightness(line + along * far_b) - edge;
				is_done_b = abs(end_b) >= enough;
			}
			if (is_done_a && is_done_b) {
				break;
			}
		}
		float near_end = far_a < far_b ? end_a : end_b;
		bool is_covered = (near_end < 0.0) != (middle - edge < 0.0);
		float shift = is_covered ? 0.5 - min(far_a, far_b) / (far_a + far_b) : 0.0;

		float around = (2.0 * (up + down + left + right) + up_left + up_right + down_left + down_right) / 12.0;
		float alone = smoothstep(0.0, 1.0, clamp(abs(around - middle) / contrast, 0.0, 1.0));
		shift = max(shift, alone * alone * SMALL_THINGS);
		color = textureLod(picture, uv + shift * across, 0.0).rgb;
	}
	COLOR = vec4(color, 1.0);
}
