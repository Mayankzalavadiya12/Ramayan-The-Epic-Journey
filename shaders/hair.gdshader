shader_type spatial;
render_mode cull_disabled;
// Long hair: cut-out strands with a soft band of light.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap;
uniform float cut = 0.38;
uniform float brightness = 1.0;
instance uniform float flash : hint_range(0, 1) = 0.0;

void fragment() {
	vec4 hair = texture(albedo_map, UV);
	if (hair.a < cut) {
		discard;
	}
	ALBEDO = hair.rgb * COLOR.rgb * brightness;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = hair.rgb * edge * 0.12 + vec3(0.8, 0.15, 0.05) * flash * 0.18;
}
