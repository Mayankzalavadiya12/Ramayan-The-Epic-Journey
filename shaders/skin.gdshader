shader_type spatial;
render_mode diffuse_lambert_wrap;
// Real skin: photo texture, fine pores, and soft light at the edges.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform float detail = 0.5;
uniform float roughness : hint_range(0, 1) = 0.52;
uniform float rim : hint_range(0, 1) = 0.18;
uniform float brightness = 1.0;
instance uniform float flash : hint_range(0, 1) = 0.0;

void fragment() {
	vec3 skin = texture(albedo_map, UV).rgb * COLOR.rgb * brightness;
	ALBEDO = mix(skin, vec3(1.0, 0.35, 0.25), flash * 0.3);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = detail;
	ROUGHNESS = roughness;
	SPECULAR = 0.4;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = skin * edge * rim + vec3(0.8, 0.15, 0.05) * flash * 0.18;
}
