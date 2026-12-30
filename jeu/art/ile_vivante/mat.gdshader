// The pole of the finish, as Godot draws it from its model. au_soleil.gdshaderinc is added to it.
shader_type spatial;
render_mode cull_disabled;

#define ON_MAST

uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap;

void fragment() {
	ALBEDO = texture(picture, UV).rgb;
	ROUGHNESS = 0.5;
}
