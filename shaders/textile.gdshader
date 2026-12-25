shader_type spatial;
render_mode cull_disabled;
// Silk, cotton, zari borders, carved gold, leather and hair knots.
// Texture: red = light and dark threads, green = gold thread.
// The cloth colour comes from the model's painted vertices.
uniform sampler2D pattern_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 gold_color : source_color = vec3(0.93, 0.70, 0.30);
uniform float all_gold : hint_range(0, 1) = 0.0;
uniform float depth = 1.0;
uniform float roughness : hint_range(0, 1) = 0.6;
uniform float gold_roughness : hint_range(0, 1) = 0.34;
uniform float sheen : hint_range(0, 1) = 0.25;
instance uniform float flash : hint_range(0, 1) = 0.0;

void fragment() {
	vec2 pattern = texture(pattern_map, UV).rg;
	float gold = pattern.g * (1.0 - all_gold);
	vec3 cloth = COLOR.rgb * pattern.r;
	vec3 color = mix(cloth, gold_color * (0.35 + 0.65 * COLOR.a), gold);
	ALBEDO = mix(color, vec3(1.0, 0.35, 0.25), flash * 0.3);
	METALLIC = max(gold, all_gold) * 0.85;
	ROUGHNESS = mix(roughness, gold_roughness, max(gold, all_gold));
	SPECULAR = 0.4;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = depth;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = color * edge * sheen + vec3(0.8, 0.15, 0.05) * flash * 0.18;
}
