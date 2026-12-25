shader_type spatial;
// Scanned rocks, roots and stumps with their own photo texture.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);

void fragment() {
	ALBEDO = texture(albedo_map, UV).rgb * COLOR.rgb * tint * 1.25;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
