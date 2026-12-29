// The checked line on the ground, laid in metres: its squares keep their size whatever the width of the path.
shader_type spatial;

uniform vec3 light : source_color = vec3(0.97, 0.93, 0.84);
uniform vec3 dark : source_color = vec3(0.05, 0.12, 0.22);
uniform float square_m = 1.0;
varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	vec2 cell = floor(at / square_m);
	ALBEDO = mod(cell.x + cell.y, 2.0) < 0.5 ? light : dark;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
