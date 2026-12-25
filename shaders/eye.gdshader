shader_type spatial;
// Wet, shiny eyes.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap;

void fragment() {
	ALBEDO = texture(albedo_map, UV).rgb * mix(vec3(1.0), COLOR.rgb, 0.9);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
