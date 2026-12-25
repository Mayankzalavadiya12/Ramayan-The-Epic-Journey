shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Eyebrows and eyelashes, blended softly over the skin.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap;

void fragment() {
	vec4 hair = texture(albedo_map, UV);
	ALBEDO = hair.rgb * COLOR.rgb;
	ALPHA = hair.a;
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
}
